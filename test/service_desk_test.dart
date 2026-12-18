import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fl_mhis_hr/pages/service_desk/service_desk_api.dart';
import 'package:fl_mhis_hr/pages/service_desk/service_desk_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

DioException _error(RequestOptions options, int status, Object body) =>
    DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: options,
        statusCode: status,
        data: body,
      ),
    );

class FakeApi extends ServiceDeskApi {
  FakeApi({this.canInbox = false, this.defaultBranch});

  final bool canInbox;
  final int? defaultBranch;
  final List<int> pagesRequested = [];
  int inboxCalls = 0;
  bool failTransfer = false;
  Map<String, dynamic>? created;
  List<ServiceDeskAttachment>? createdFiles;
  Map<String, dynamic>? transferred;
  final DioException transferError = _error(
    RequestOptions(path: '/transfer'),
    422,
    {
      'message': 'Routing is not configured.',
      'errors': {
        'reason': ['The reason field is required.']
      },
    },
  );

  @override
  Future<ServiceDeskFormOptions> formOptions() async =>
      ServiceDeskFormOptions.fromJson({
        'categories': [
          {
            'id': 11,
            'name': 'IT Support',
            'subcategories': [
              {'id': 21, 'name': 'Portal'},
            ],
          },
          {
            'id': 12,
            'name': 'Facilities',
            'subcategories': [
              {'id': 22, 'name': 'AC'},
            ],
          },
        ],
        'branches': [
          {'id': 31, 'name': 'Main'},
          {'id': 32, 'name': 'North'},
        ],
        'default_branch_id': defaultBranch,
        'can_access_inbox': canInbox,
      });

  @override
  Future<ServiceDeskPage> requests(int page) async {
    pagesRequested.add(page);
    return ServiceDeskPage(
      page: page,
      lastPage: 2,
      items: [
        {
          'id': page,
          'subject': 'Mine $page',
          'ticket_number': 'SD-$page',
          'status': 'open',
          'category': {'name': 'IT Support'},
          'created_at': '2026-01-02T03:04:00Z',
        },
      ],
    );
  }

  @override
  Future<ServiceDeskPage> inbox(int page) async {
    inboxCalls++;
    return ServiceDeskPage(page: 1, lastPage: 1, items: [
      {
        'id': 90,
        'subject': 'Incoming one',
        'ticket_number': 'SD-90',
        'status': 'reopened',
      },
    ]);
  }

  @override
  Future<Map<String, dynamic>> detail(int id) async => {
        'id': id,
        'subject': id == 90 ? 'Incoming one' : 'Created request',
        'ticket_number': 'SD-$id',
        'status': 'open',
        'description': 'Details here',
        'service_department_id': 1,
        'assigned_users': [
          {'id': 5, 'name': 'Ana'},
        ],
        'attachments': id == 90
            ? [
                {
                  'id': 1,
                  'original_name': 'a.pdf',
                  'mime_type': 'application/pdf'
                },
                {
                  'id': 2,
                  'original_name': 'b.pdf',
                  'mime_type': 'application/pdf'
                },
              ]
            : [],
        'histories': id == 90
            ? [
                {
                  'event': 'reply_added',
                  'created_at': '2026-01-03T11:00:00Z',
                },
                {
                  'event': 'status_changed',
                  'from_value': 'in progress',
                  'to_value': 'on hold',
                  'note': 'Waiting for CSD approval',
                  'created_at': '2026-01-03T10:00:00Z',
                },
                {
                  'event': 'status_changed',
                  'from_value': 'open',
                  'to_value': 'in progress',
                  'note': 'In progress ya miss',
                  'created_at': '2026-01-02T10:00:00Z',
                },
                {
                  'event': 'created',
                  'to': 'open',
                  'created_at': '2026-01-01T10:00:00Z',
                },
              ]
            : [],
      };

  @override
  Future<int> create(Map<String, dynamic> fields,
      List<ServiceDeskAttachment> attachments) async {
    created = fields;
    createdFiles = attachments;
    return 77;
  }

  @override
  Future<List<Map<String, dynamic>>> departments() async => [
        {'id': 1, 'name': 'IT'},
        {'id': 2, 'name': 'HR'},
      ];

  @override
  Future<List<Map<String, dynamic>>> members(int departmentId) async => [
        {'user_id': departmentId * 10 + 5, 'name': 'Member $departmentId'},
        {'user_id': 5, 'name': 'Ana'},
      ];

  @override
  Future<void> transfer(
    int requestId, {
    required int departmentId,
    required List<int> assignedUserIds,
    String? reason,
  }) async {
    if (failTransfer) throw transferError;
    transferred = {
      'id': requestId,
      'department': departmentId,
      'users': assignedUserIds,
      'reason': reason,
    };
  }
}

ServiceDeskAttachment _file(String name, [int size = 4]) =>
    ServiceDeskAttachment(name: name, bytes: Uint8List(size));

Future<void> _pumpScreen(
  WidgetTester tester,
  FakeApi api, {
  ServiceDeskPicker? picker,
}) async {
  await tester.pumpWidget(MaterialApp(
    home: ServiceDeskScreen(
      api: api,
      pickAttachments: picker ?? () async => [],
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, Finder field, String option) async {
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

void main() {
  group('API', () {
    late List<RequestOptions> calls;
    late ServiceDeskApi api;

    setUp(() {
      calls = [];
      final dio = Dio();
      dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        calls.add(options);
        final path = options.path;
        if (path.endsWith('/boom/403')) {
          return handler.reject(_error(options, 403, {'message': 'Forbidden'}));
        }
        dynamic data;
        if (options.method == 'POST' && path.endsWith('/requests')) {
          data = {
            'data': {'id': 3}
          };
        } else if (path.endsWith('/form-options')) {
          data = {
            'data': {
              'categories': [],
              'branches': [],
              'default_branch_id': null,
              'can_access_inbox': true,
            }
          };
        } else if (path.endsWith('/attachments/4')) {
          data = <int>[1, 2];
        } else {
          data = {
            'data': [
              {'id': 3}
            ],
            'current_page': 2,
            'last_page': 3,
          };
        }
        handler.resolve(
            Response(requestOptions: options, data: data, statusCode: 200));
      }));
      api = ServiceDeskApi(client: () async => dio);
    });

    test('paginates my requests and inbox with current_page/last_page',
        () async {
      final mine = await api.requests(2);
      expect((mine.page, mine.lastPage), (2, 3));
      expect(calls.last.path, endsWith('/service-desk/requests'));
      expect(calls.last.queryParameters['page'], 2);
      await api.inbox(1);
      expect(calls.last.path, endsWith('/service-desk/inbox'));
      expect(calls.last.queryParameters['page'], 1);
    });

    test('reads form options and attachment bytes', () async {
      expect((await api.formOptions()).canAccessInbox, isTrue);
      expect(await api.attachment(3, 4), [1, 2]);
      expect(calls.last.path, endsWith('/requests/3/attachments/4'));
    });

    test('creates JSON without files and returns the new id', () async {
      final fields = {'subject': 'Help', 'requested_priority': 'medium'};
      expect(await api.create(fields, []), 3);
      expect(calls.last.data, fields);
    });

    test('uploads multiple files as repeated attachments[] parts', () async {
      await api.create({'subject': 'Help'}, [_file('a.png'), _file('b.pdf')]);
      final form = calls.last.data as FormData;
      expect(form.files.map((f) => f.key), ['attachments[]', 'attachments[]']);
      expect(form.files.map((f) => f.value.filename), ['a.png', 'b.pdf']);
      expect(calls.last.headers['Content-Type'], startsWith('multipart/'));
    });

    test('transfer sends an empty assigned_user_ids list to clear PICs',
        () async {
      await api.transfer(8,
          departmentId: 2, assignedUserIds: [], reason: '  Wrong team ');
      expect(calls.last.path, endsWith('/requests/8/transfer'));
      expect(calls.last.data, {
        'service_department_id': 2,
        'assigned_user_ids': <int>[],
        'reason': 'Wrong team',
      });
    });
  });

  group('errors', () {
    final options = RequestOptions(path: '/x');

    test('422 shows message and field errors', () {
      final text = serviceDeskError(_error(options, 422, {
        'message': 'Routing is not configured.',
        'errors': {
          'x': ['Bad value']
        },
      }));
      expect(text, contains('Routing is not configured.'));
      expect(text, contains('Bad value'));
    });

    test('403 is a session or permission message and 404 is not found', () {
      expect(serviceDeskError(_error(options, 403, {'message': 'Forbidden'})),
          contains('session may have expired or you do not have access'));
      expect(serviceDeskError(_error(options, 404, {})), contains('not found'));
    });
  });

  group('attachment validation', () {
    test('accepts allowed types and rejects big or unsupported files', () {
      final result = validateServiceDeskAttachments([
        _file('a.PDF'),
        _file('b.webp'),
        _file('c.gif'),
        _file('big.png', serviceDeskMaxAttachmentBytes + 1),
        _file('x.exe'),
      ]);
      expect(result.accepted.map((f) => f.name), ['a.PDF', 'b.webp', 'c.gif']);
      expect(result.errors, hasLength(2));
    });
  });

  group('form options', () {
    test('default branch is selected only when it is an active branch', () {
      Map<String, dynamic> json(int? id) => {
            'categories': [],
            'branches': [
              {'id': 1, 'name': 'A'}
            ],
            'default_branch_id': id,
            'can_access_inbox': false,
          };
      expect(ServiceDeskFormOptions.fromJson(json(1)).initialBranchId, 1);
      expect(ServiceDeskFormOptions.fromJson(json(9)).initialBranchId, isNull);
      expect(
          ServiceDeskFormOptions.fromJson(json(null)).initialBranchId, isNull);
    });
  });

  group('screens', () {
    testWidgets('inbox tab is hidden without inbox access', (tester) async {
      final api = FakeApi(canInbox: false);
      await _pumpScreen(tester, api);
      expect(find.text('Mine 1'), findsOneWidget);
      expect(
        find.text('Need help?'),
        findsOneWidget,
      );
      expect(find.text('Create a request and track its progress here.'),
          findsOneWidget);
      expect(find.text('Incoming Requests'), findsNothing);
      expect(api.inboxCalls, 0);
    });

    testWidgets('staff sees the inbox and My Requests paginates',
        (tester) async {
      final api = FakeApi(canInbox: true);
      await _pumpScreen(tester, api);
      expect(find.text('Page 1 of 2'), findsOneWidget);
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(api.pagesRequested, [1, 2]);
      expect(find.text('Mine 2'), findsOneWidget);
      await tester.tap(find.text('Incoming Requests'));
      await tester.pumpAndSettle();
      expect(find.text('Incoming one'), findsOneWidget);
    });

    testWidgets('creates a request with medium priority and opens detail',
        (tester) async {
      final api = FakeApi(defaultBranch: 32);
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pumpScreen(
        tester,
        api,
        picker: () async => [_file('a.png'), _file('b.pdf')],
      );
      expect(find.byType(FloatingActionButton), findsOneWidget);
      await tester.tap(find.byTooltip('New request'));
      await tester.pumpAndSettle();
      expect(find.text('Urgency'), findsNothing);
      expect(find.text('Requested priority'), findsNothing);

      await _choose(tester, find.byType(DropdownButtonFormField<int>).at(0),
          'IT Support');
      await _choose(
          tester, find.byType(DropdownButtonFormField<int>).at(1), 'Portal');
      // Changing the category resets and re-filters the subcategory.
      await tester.drag(find.byType(ListView).last, const Offset(0, 800));
      await tester.pumpAndSettle();
      await _choose(tester, find.byType(DropdownButtonFormField<int>).first,
          'Facilities');
      expect(find.text('Portal'), findsNothing);
      await _choose(
          tester, find.byType(DropdownButtonFormField<int>).at(1), 'AC');

      await tester.enterText(
          find.widgetWithText(TextFormField, 'Subject'), 'Broken AC');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Description'), 'Too hot');
      await tester.ensureVisible(find.textContaining('Add attachments'));
      await tester.tap(find.textContaining('Add attachments'));
      await tester.pumpAndSettle();
      expect(find.text('a.png'), findsOneWidget);
      await tester.ensureVisible(find.byTooltip('Remove b.pdf'));
      await tester.tap(find.byTooltip('Remove b.pdf'));
      await tester.pumpAndSettle();
      expect(find.text('b.pdf'), findsNothing);

      await tester.ensureVisible(find.text('Submit Request'));
      await tester.tap(find.text('Submit Request'));
      await tester.pumpAndSettle();

      expect(api.created, {
        'service_category_id': 12,
        'service_subcategory_id': 22,
        'branch_id': 32,
        'subject': 'Broken AC',
        'description': 'Too hot',
        'requested_priority': 'medium',
      });
      expect(api.createdFiles!.map((f) => f.name), ['a.png']);
      expect(find.text('Created request'), findsOneWidget);
      expect(find.text('SD-77'), findsOneWidget);
    });

    testWidgets('branch must be chosen when the default is not active',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = FakeApi(defaultBranch: 999);
      await _pumpScreen(tester, api);
      await tester.tap(find.byTooltip('New request'));
      await tester.pumpAndSettle();
      await _choose(tester, find.byType(DropdownButtonFormField<int>).at(0),
          'IT Support');
      await _choose(
          tester, find.byType(DropdownButtonFormField<int>).at(1), 'Portal');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Subject'), 's');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Description'), 'd');
      await tester.ensureVisible(find.text('Submit Request'));
      await tester.tap(find.text('Submit Request'));
      await tester.pumpAndSettle();
      expect(find.text('Select a branch.'), findsOneWidget);
      expect(api.created, isNull);
    });

    testWidgets('detail shows attachments as a grid and a status timeline',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = FakeApi(canInbox: true);
      await _pumpScreen(tester, api);
      await tester.tap(find.text('Incoming Requests'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Incoming one'));
      await tester.pumpAndSettle();
      expect(find.byType(GridView), findsOneWidget);
      expect(find.text('a.pdf'), findsOneWidget);
      expect(find.text('b.pdf'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('Status changed'), findsWidgets);
      expect(find.text('In Progress  →  On Hold'), findsOneWidget);
      expect(find.text('Open  →  In Progress'), findsOneWidget);
      expect(find.text('Reply added'), findsOneWidget);
      expect(find.textContaining('Waiting for CSD approval'), findsOneWidget);
      expect(find.textContaining('In progress ya miss'), findsOneWidget);
    });

    testWidgets('transfer requires a reason and refreshes the inbox',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = FakeApi(canInbox: true);
      await _pumpScreen(tester, api);
      await tester.tap(find.text('Incoming Requests'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Incoming one'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transfer / assign PIC'));
      await tester.pumpAndSettle();

      await _choose(
          tester, find.byType(DropdownButtonFormField<int>).first, 'HR');
      await tester.tap(find.text('Member 2'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('A reason is required to change department.'),
          findsOneWidget);
      expect(api.transferred, isNull);

      await tester.enterText(find.byType(TextField), 'Not our area');
      api.failTransfer = true;
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Routing is not configured.'), findsOneWidget);

      api.failTransfer = false;
      final before = api.inboxCalls;
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(api.transferred, {
        'id': 90,
        'department': 2,
        'users': [25],
        'reason': 'Not our area',
      });
      expect(api.inboxCalls, before + 1);
      expect(find.text('Incoming one'), findsOneWidget);
    });
  });
}
