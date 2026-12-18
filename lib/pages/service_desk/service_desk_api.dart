import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fl_mhis_hr/injector/dio_interceptor.dart';
import 'package:fl_mhis_hr/service/api.dart';

const serviceDeskMaxAttachmentBytes = 5 * 1024 * 1024;
const serviceDeskAllowedExtensions = [
  'pdf',
  'jpg',
  'jpeg',
  'png',
  'webp',
  'gif',
];
const serviceDeskImageExtensions = ['jpg', 'jpeg', 'png', 'webp', 'gif'];

class ServiceDeskAttachment {
  const ServiceDeskAttachment({required this.name, required this.bytes});
  final String name;
  final Uint8List bytes;

  String get extension =>
      name.contains('.') ? name.split('.').last.toLowerCase() : '';
  bool get isImage => serviceDeskImageExtensions.contains(extension);
}

/// Returns the accepted files and a list of human readable rejections.
({List<ServiceDeskAttachment> accepted, List<String> errors})
    validateServiceDeskAttachments(Iterable<ServiceDeskAttachment> files) {
  final accepted = <ServiceDeskAttachment>[];
  final errors = <String>[];
  for (final file in files) {
    if (!serviceDeskAllowedExtensions.contains(file.extension)) {
      errors.add('${file.name}: only PDF, JPG, JPEG, PNG, WEBP or GIF.');
    } else if (file.bytes.lengthInBytes > serviceDeskMaxAttachmentBytes) {
      errors.add('${file.name}: exceeds the 5 MB limit.');
    } else {
      accepted.add(file);
    }
  }
  return (accepted: accepted, errors: errors);
}

class ServiceDeskPage {
  const ServiceDeskPage({
    required this.items,
    required this.page,
    required this.lastPage,
  });
  final List<Map<String, dynamic>> items;
  final int page;
  final int lastPage;
}

class ServiceDeskFormOptions {
  const ServiceDeskFormOptions({
    required this.categories,
    required this.branches,
    required this.defaultBranchId,
    required this.canAccessInbox,
  });

  factory ServiceDeskFormOptions.fromJson(Map<String, dynamic> json) =>
      ServiceDeskFormOptions(
        categories: ServiceDeskApi.objects(json['categories']),
        branches: ServiceDeskApi.objects(json['branches']),
        defaultBranchId: json['default_branch_id'] as int?,
        canAccessInbox: json['can_access_inbox'] == true,
      );

  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> branches;
  final int? defaultBranchId;
  final bool canAccessInbox;

  /// The default branch is only preselected when it is an active branch.
  int? get initialBranchId =>
      branches.any((branch) => branch['id'] == defaultBranchId)
          ? defaultBranchId
          : null;
}

class ServiceDeskApi {
  ServiceDeskApi({Future<Dio> Function()? client})
      : _client = client ??
            (() => Api.dioClient(
                  extra: {DioInterceptors.handleErrorsLocally: true},
                ));

  final Future<Dio> Function() _client;
  static const _base = '${Api.baseUrl}service-desk';

  Future<ServiceDeskFormOptions> formOptions() async {
    final response = await (await _client()).get<Map<String, dynamic>>(
      '$_base/form-options',
    );
    return ServiceDeskFormOptions.fromJson(
      Map<String, dynamic>.from(response.data!['data'] as Map),
    );
  }

  Future<ServiceDeskPage> requests(int page) => _page('requests', page);

  Future<ServiceDeskPage> inbox(int page) => _page('inbox', page);

  Future<ServiceDeskPage> _page(String path, int page) async {
    final response = await (await _client()).get<Map<String, dynamic>>(
      '$_base/$path',
      queryParameters: {'page': page},
    );
    final data = response.data!;
    return ServiceDeskPage(
      items: objects(data['data']),
      page: data['current_page'] as int,
      lastPage: data['last_page'] as int,
    );
  }

  Future<Map<String, dynamic>> detail(int id) async {
    final response = await (await _client()).get<Map<String, dynamic>>(
      '$_base/requests/$id',
    );
    return Map<String, dynamic>.from(response.data!['data'] as Map);
  }

  /// Creates a request and returns its id.
  Future<int> create(
    Map<String, dynamic> fields,
    List<ServiceDeskAttachment> attachments,
  ) async {
    final dio = await _client();
    final dynamic data;
    if (attachments.isEmpty) {
      data = fields;
    } else {
      final form = FormData.fromMap(fields);
      for (final attachment in attachments) {
        form.files.add(MapEntry(
          'attachments[]',
          MultipartFile.fromBytes(attachment.bytes, filename: attachment.name),
        ));
      }
      data = form;
    }
    final response = await dio.post<Map<String, dynamic>>(
      '$_base/requests',
      data: data,
    );
    return (response.data!['data'] as Map)['id'] as int;
  }

  Future<Uint8List> attachment(int requestId, int attachmentId) async {
    final response = await (await _client()).get<List<int>>(
      '$_base/requests/$requestId/attachments/$attachmentId',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data!);
  }

  Future<List<Map<String, dynamic>>> departments() async {
    final response = await (await _client()).get<Map<String, dynamic>>(
      '$_base/departments',
    );
    return objects(response.data!['data']);
  }

  Future<List<Map<String, dynamic>>> members(int departmentId) async {
    final response = await (await _client()).get<Map<String, dynamic>>(
      '$_base/departments/$departmentId/members',
    );
    return objects(response.data!['data']);
  }

  /// An empty [assignedUserIds] clears every assignee.
  Future<void> transfer(
    int requestId, {
    required int departmentId,
    required List<int> assignedUserIds,
    String? reason,
  }) async {
    await (await _client()).post(
      '$_base/requests/$requestId/transfer',
      data: {
        'service_department_id': departmentId,
        'assigned_user_ids': assignedUserIds,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
  }

  static List<Map<String, dynamic>> objects(dynamic value) =>
      ((value as List?) ?? const [])
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
}

String serviceDeskError(Object error) {
  if (error is! DioException) return error.toString();
  final status = error.response?.statusCode;
  final data = error.response?.data;
  final messages = <String>[];
  if (data is Map) {
    if (data['message'] is String) messages.add(data['message'] as String);
    final errors = data['errors'];
    if (errors is Map) {
      for (final value in errors.values) {
        for (final item in value is List ? value : [value]) {
          if (!messages.contains('$item')) messages.add('$item');
        }
      }
    }
  }
  final detail = messages.join('\n');
  switch (status) {
    case 403:
      return 'Your session may have expired or you do not have access to this '
          'feature.${detail.isEmpty ? '' : '\n$detail'}';
    case 404:
      return 'The requested item was not found.'
          '${detail.isEmpty ? '' : '\n$detail'}';
    case 422:
      return detail.isEmpty ? 'The submitted data is invalid.' : detail;
  }
  if (detail.isNotEmpty) return detail;
  return error.message ?? 'Unable to connect to the server.';
}
