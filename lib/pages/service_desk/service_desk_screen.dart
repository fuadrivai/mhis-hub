import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:fl_mhis_hr/library/constant.dart';
import 'package:fl_mhis_hr/pages/service_desk/service_desk_api.dart';
import 'package:fl_mhis_hr/widget/gradient_button_background.dart';
import 'package:fl_mhis_hr/widget/themed_page.dart';
import 'package:material_ui/material_ui.dart';

typedef ServiceDeskPicker = Future<List<ServiceDeskAttachment>> Function();
typedef ServiceDeskSaver = Future<void> Function(String name, Uint8List bytes);

Future<List<ServiceDeskAttachment>> _pickAttachments() async {
  final files = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: serviceDeskAllowedExtensions,
  );
  return [
    for (final file in files)
      ServiceDeskAttachment(name: file.name, bytes: await file.readAsBytes()),
  ];
}

Future<void> _saveAttachment(String name, Uint8List bytes) async {
  await FilePicker.saveFile(fileName: name, bytes: bytes);
}

String _label(dynamic value) => (value?.toString() ?? '-').replaceAll('_', ' ');

String _statusLabel(dynamic value) {
  final normalized = (value?.toString() ?? '-')
      .trim()
      .toLowerCase()
      .replaceAll('-', ' ')
      .replaceAll(RegExp(r'\s+'), '_');
  const labels = {
    'open': 'Open',
    'in_progress': 'In Progress',
    'on_hold': 'On Hold',
    'hold': 'On Hold',
    'resolved': 'Resolved / Complete',
    'complete': 'Complete',
    'completed': 'Complete',
    'closed': 'Closed',
    'cancelled': 'Cancelled',
    'canceled': 'Cancelled',
    'reopened': 'Reopened',
  };
  if (labels.containsKey(normalized)) return labels[normalized]!;
  final words = normalized.replaceAll('_', ' ').split(' ');
  return words
      .where((word) => word.isNotEmpty)
      .map(
          (word) => '${word.substring(0, 1).toUpperCase()}${word.substring(1)}')
      .join(' ');
}

String _date(dynamic value) {
  final parsed = DateTime.tryParse('${value ?? ''}')?.toLocal();
  if (parsed == null) return '-';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${parsed.year}-${two(parsed.month)}-${two(parsed.day)} '
      '${two(parsed.hour)}:${two(parsed.minute)}';
}

String _historyDateTime(dynamic value) {
  final parsed = DateTime.tryParse('${value ?? ''}')?.toLocal();
  if (parsed == null) return '-';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  String two(int n) => n.toString().padLeft(2, '0');
  return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}, '
      '${two(parsed.hour)}:${two(parsed.minute)}';
}

List<Map<String, dynamic>> _historyItems(dynamic value) {
  Iterable<dynamic>? rows;
  if (value is List) {
    rows = value;
  } else if (value is Map) {
    final map = Map<String, dynamic>.from(value);
    final nested = map['data'] ?? map['items'] ?? map['results'];
    if (nested is List) rows = nested;
  }
  return [
    for (final row in rows ?? const [])
      if (row is Map) Map<String, dynamic>.from(row),
  ];
}

String _name(dynamic value) => value is Map ? '${value['name'] ?? '-'}' : '-';

class _SdCard extends StatelessWidget {
  const _SdCard({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.grayshade),
          boxShadow: [
            BoxShadow(
              color: AppColors.dark.withValues(alpha: 0.04),
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(padding: const EdgeInsets.all(16), child: child),
          ),
        ),
      );
}

class _SdIntro extends StatelessWidget {
  const _SdIntro({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.1)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.headset_mic_outlined,
                  color: AppColors.danger, size: 25),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: AppColors.dark,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(body,
                      style:
                          const TextStyle(color: Colors.black54, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      );
}

class _SdSectionTitle extends StatelessWidget {
  const _SdSectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.dark)),
      );
}

class _SdLabel extends StatelessWidget {
  const _SdLabel(this.text, {this.required = false});
  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: Row(
          children: [
            Flexible(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.dark)),
            ),
            if (required)
              const Padding(
                padding: EdgeInsets.only(left: 4),
                child: Text('*',
                    style: TextStyle(
                        color: AppColors.danger, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
      );
}

class _SdStatusChip extends StatelessWidget {
  const _SdStatusChip(this.status);
  final dynamic status;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(_label(status),
            style: const TextStyle(
                color: AppColors.danger,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
      );
}

class _SdSubmit extends StatelessWidget {
  const _SdSubmit({
    required this.label,
    required this.busyLabel,
    required this.busy,
    required this.onPressed,
    this.icon = Icons.send_rounded,
  });
  final String label;
  final String busyLabel;
  final bool busy;
  final VoidCallback? onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 52,
        child: GradientButtonBackground(
          enabled: onPressed != null || busy,
          child: ElevatedButton.icon(
            onPressed: busy ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              foregroundColor: AppColors.white,
              disabledBackgroundColor: Colors.transparent,
              disabledForegroundColor: AppColors.white,
              shadowColor: Colors.transparent,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            icon: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppColors.white),
                    ),
                  )
                : Icon(icon),
            label: Text(busy ? busyLabel : label,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ),
        ),
      );
}

class ServiceDeskScreen extends StatefulWidget {
  const ServiceDeskScreen({
    super.key,
    this.api,
    this.pickAttachments = _pickAttachments,
    this.saveAttachment = _saveAttachment,
  });

  final ServiceDeskApi? api;
  final ServiceDeskPicker pickAttachments;
  final ServiceDeskSaver saveAttachment;

  @override
  State<ServiceDeskScreen> createState() => _ServiceDeskScreenState();
}

class _ServiceDeskScreenState extends State<ServiceDeskScreen> {
  late final ServiceDeskApi api = widget.api ?? ServiceDeskApi();
  final myKey = GlobalKey<_RequestListState>();
  final inboxKey = GlobalKey<_RequestListState>();
  ServiceDeskFormOptions? options;
  String? optionsError;
  bool loadingOptions = true;
  bool showInbox = false;

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    setState(() {
      loadingOptions = true;
      optionsError = null;
    });
    try {
      final result = await api.formOptions();
      if (mounted) setState(() => options = result);
    } catch (e) {
      if (mounted) setState(() => optionsError = serviceDeskError(e));
    } finally {
      if (mounted) setState(() => loadingOptions = false);
    }
  }

  Future<void> _create() async {
    final id = await Navigator.of(context).push<int>(MaterialPageRoute(
      builder: (_) => _ServiceDeskForm(
        api: api,
        options: options!,
        pickAttachments: widget.pickAttachments,
      ),
    ));
    if (id == null || !mounted) return;
    myKey.currentState?.reload();
    await _open(id, canTransfer: false);
  }

  Future<void> _open(int id, {required bool canTransfer}) async {
    final transferred = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _ServiceDeskDetail(
          api: api,
          id: id,
          canTransfer: canTransfer,
          saveAttachment: widget.saveAttachment,
        ),
      ),
    );
    if (transferred == true) inboxKey.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    final canInbox = options?.canAccessInbox == true;
    return ThemedPage(
      title: 'Service Desk',
      subtitle:
          showInbox && canInbox ? 'Incoming requests' : 'Your service requests',
      floatingActionButton: FloatingActionButton.extended(
        tooltip: 'New request',
        onPressed: options == null ? null : _create,
        backgroundColor: AppColors.danger,
        icon: const Icon(Icons.add, color: AppColors.white),
        label: const Text(
          'Create Request',
          style: TextStyle(
            color: AppColors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      child: Column(
        children: [
          if (loadingOptions && options == null)
            const LinearProgressIndicator()
          else if (optionsError != null && options == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: ThemedMessageCard(
                message: 'Unable to load Service Desk options.',
                details: optionsError,
                onRetry: _loadOptions,
              ),
            ),
          if (canInbox)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: _ServiceDeskTabs(
                showInbox: showInbox,
                onChanged: (value) => setState(() => showInbox = value),
              ),
            ),
          Expanded(
            child: IndexedStack(
              index: showInbox && canInbox ? 1 : 0,
              children: [
                _RequestList(
                  key: myKey,
                  loader: api.requests,
                  emptyTitle: 'No service requests yet',
                  emptyBody: 'Create a request to get help.',
                  introTitle: 'Need help?',
                  introBody: 'Create a request and track its progress here.',
                  sectionTitle: 'My Requests',
                  onOpen: (id) => _open(id, canTransfer: false),
                ),
                if (canInbox)
                  _RequestList(
                    key: inboxKey,
                    loader: api.inbox,
                    emptyTitle: 'No incoming requests',
                    emptyBody: 'Active requests for your department appear '
                        'here.',
                    introTitle: 'Department inbox',
                    introBody: 'Review, transfer or assign active requests.',
                    sectionTitle: 'Department Queue',
                    onOpen: (id) => _open(id, canTransfer: true),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestList extends StatefulWidget {
  const _RequestList({
    super.key,
    required this.loader,
    required this.emptyTitle,
    required this.emptyBody,
    required this.introTitle,
    required this.introBody,
    required this.sectionTitle,
    required this.onOpen,
  });

  final Future<ServiceDeskPage> Function(int page) loader;
  final String emptyTitle;
  final String emptyBody;
  final String introTitle;
  final String introBody;
  final String sectionTitle;
  final void Function(int id) onOpen;

  @override
  State<_RequestList> createState() => _RequestListState();
}

class _RequestListState extends State<_RequestList> {
  final List<Map<String, dynamic>> items = [];
  int page = 0;
  int lastPage = 1;
  bool loading = false;
  bool failedReset = true;
  String? error;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() => _load(reset: true);

  Future<void> _load({bool reset = false}) async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await widget.loader(reset ? 1 : page + 1);
      if (!mounted) return;
      setState(() {
        if (reset) items.clear();
        items.addAll(result.items);
        page = result.page;
        lastPage = result.lastPage;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = serviceDeskError(e);
          failedReset = reset;
        });
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            _SdIntro(title: widget.introTitle, body: widget.introBody),
            _SdSectionTitle(widget.sectionTitle),
            if (items.isEmpty && loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 44),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (items.isEmpty && error == null)
              _SdCard(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withValues(alpha: 0.07),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.inbox_outlined,
                        color: AppColors.danger,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.emptyTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      widget.emptyBody,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.black54,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            for (final item in items)
              _SdCard(
                onTap: () => widget.onOpen(item['id'] as int),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.danger.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.confirmation_number_outlined,
                        color: AppColors.danger,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${item['ticket_number'] ?? ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black54,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              _SdStatusChip(item['status']),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${item['subject'] ?? ''}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.25,
                              fontWeight: FontWeight.w700,
                              color: AppColors.dark,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Icon(
                                Icons.folder_open_outlined,
                                size: 14,
                                color: Colors.black45,
                              ),
                              Text(
                                _name(item['category']),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
                              ),
                              const Text(
                                '·',
                                style: TextStyle(color: Colors.black38),
                              ),
                              const Icon(
                                Icons.schedule_outlined,
                                size: 14,
                                color: Colors.black45,
                              ),
                              Text(
                                _date(item['created_at']),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right, color: Colors.black38),
                  ],
                ),
              ),
            if (error != null)
              ThemedMessageCard(
                message: 'Unable to load requests.',
                details: error,
                buttonText: 'Retry',
                onRetry: () => _load(reset: failedReset),
              ),
            if (items.isNotEmpty && error == null) ...[
              const SizedBox(height: 2),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.grayshade),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Page $page of $lastPage',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (page < lastPage)
                      TextButton.icon(
                        onPressed: loading ? null : () => _load(),
                        icon: loading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.expand_more, size: 18),
                        label: Text(loading ? 'Loading...' : 'Load more'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.danger,
                        ),
                      )
                    else
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Icon(
                          Icons.check_circle_outline,
                          size: 18,
                          color: Colors.black38,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
}

class _ServiceDeskTabs extends StatelessWidget {
  const _ServiceDeskTabs({
    required this.showInbox,
    required this.onChanged,
  });

  final bool showInbox;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.34)),
        ),
        child: Row(
          children: [
            _tab(
              label: 'My Requests',
              icon: Icons.person_outline,
              selected: !showInbox,
              onTap: () => onChanged(false),
            ),
            _tab(
              label: 'Incoming Requests',
              icon: Icons.inbox_outlined,
              selected: showInbox,
              onTap: () => onChanged(true),
            ),
          ],
        ),
      );

  Widget _tab({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) =>
      Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label: label,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Material(
              color: selected ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        icon,
                        size: 17,
                        color: selected ? AppColors.danger : Colors.white,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selected ? AppColors.dark : Colors.white,
                            fontSize: 12,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _ServiceDeskForm extends StatefulWidget {
  const _ServiceDeskForm({
    required this.api,
    required this.options,
    required this.pickAttachments,
  });
  final ServiceDeskApi api;
  final ServiceDeskFormOptions options;
  final ServiceDeskPicker pickAttachments;

  @override
  State<_ServiceDeskForm> createState() => _ServiceDeskFormState();
}

class _ServiceDeskFormState extends State<_ServiceDeskForm> {
  final form = GlobalKey<FormState>();
  final subject = TextEditingController();
  final description = TextEditingController();
  final location = TextEditingController();
  final List<ServiceDeskAttachment> attachments = [];
  int? category;
  int? subcategory;
  late int? branch = widget.options.initialBranchId;
  String? error;
  bool saving = false;
  bool picking = false;

  @override
  void dispose() {
    subject.dispose();
    description.dispose();
    location.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get subcategories {
    for (final item in widget.options.categories) {
      if (item['id'] == category) {
        return ServiceDeskApi.objects(item['subcategories']);
      }
    }
    return const [];
  }

  Future<void> _pick() async {
    setState(() => picking = true);
    try {
      final result =
          validateServiceDeskAttachments(await widget.pickAttachments());
      if (!mounted) return;
      setState(() {
        attachments.addAll(result.accepted);
        error = result.errors.isEmpty ? null : result.errors.join('\n');
      });
    } catch (e) {
      if (mounted) setState(() => error = 'Unable to add files: $e');
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> _submit() async {
    if (!form.currentState!.validate() || saving || picking) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final id = await widget.api.create({
        'service_category_id': category,
        'service_subcategory_id': subcategory,
        'branch_id': branch,
        'subject': subject.text.trim(),
        'description': description.text.trim(),
        'requested_priority': 'medium',
        if (location.text.trim().isNotEmpty)
          'location_label': location.text.trim(),
      }, attachments);
      if (mounted) Navigator.of(context).pop(id);
    } catch (e) {
      if (mounted) setState(() => error = serviceDeskError(e));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required.' : null;

  Widget _attachmentTile(int index) {
    final file = attachments[index];
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: file.isImage
          ? Image.memory(
              file.bytes,
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
            )
          : const Icon(Icons.picture_as_pdf, size: 40),
      title: Text(file.name),
      subtitle: Text('${(file.bytes.lengthInBytes / 1024).ceil()} KB'),
      trailing: IconButton(
        tooltip: 'Remove ${file.name}',
        onPressed:
            saving ? null : () => setState(() => attachments.removeAt(index)),
        icon: const Icon(Icons.close),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final options = widget.options;
    return PopScope(
      canPop: !saving,
      child: ThemedPage(
        title: 'New request',
        subtitle: 'Tell us how we can help',
        onBack: () {
          if (!saving) Navigator.of(context).pop();
        },
        child: Form(
          key: form,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              _SdCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (options.categories.isEmpty)
                      const Text('No categories are currently available.'),
                    const _SdLabel('Category', required: true),
                    DropdownButtonFormField<int>(
                      initialValue: category,
                      isExpanded: true,
                      decoration:
                          TextFormDecoration.box(hintText: 'Select category'),
                      items: [
                        for (final item in options.categories)
                          DropdownMenuItem<int>(
                            value: item['id'] as int,
                            child: Text('${item['name']}'),
                          ),
                      ],
                      onChanged: saving
                          ? null
                          : (value) => setState(() {
                                category = value;
                                subcategory = null;
                              }),
                      validator: (value) =>
                          value == null ? 'Select a category.' : null,
                    ),
                    const SizedBox(height: 16),
                    const _SdLabel('Subcategory', required: true),
                    DropdownButtonFormField<int>(
                      key: ValueKey('subcategory-$category'),
                      initialValue: subcategory,
                      isExpanded: true,
                      decoration: TextFormDecoration.box(
                          hintText: 'Select subcategory'),
                      items: [
                        for (final item in subcategories)
                          DropdownMenuItem<int>(
                            value: item['id'] as int,
                            child: Text('${item['name']}'),
                          ),
                      ],
                      onChanged: saving || category == null
                          ? null
                          : (value) => setState(() => subcategory = value),
                      validator: (value) =>
                          value == null ? 'Select a subcategory.' : null,
                    ),
                    const SizedBox(height: 16),
                    const _SdLabel('Destination branch', required: true),
                    DropdownButtonFormField<int>(
                      initialValue: branch,
                      isExpanded: true,
                      decoration:
                          TextFormDecoration.box(hintText: 'Select branch'),
                      items: [
                        for (final item in options.branches)
                          DropdownMenuItem<int>(
                            value: item['id'] as int,
                            child: Text('${item['name']}'),
                          ),
                      ],
                      onChanged: saving
                          ? null
                          : (value) => setState(() => branch = value),
                      validator: (value) =>
                          value == null ? 'Select a branch.' : null,
                    ),
                    const SizedBox(height: 16),
                    const _SdLabel('Subject', required: true),
                    TextFormField(
                      controller: subject,
                      maxLength: 180,
                      decoration: TextFormDecoration.box(hintText: 'Subject'),
                      validator: _required,
                    ),
                    const SizedBox(height: 8),
                    const _SdLabel('Description', required: true),
                    TextFormField(
                      controller: description,
                      maxLength: 10000,
                      minLines: 3,
                      maxLines: 6,
                      decoration:
                          TextFormDecoration.box(hintText: 'Description'),
                      validator: _required,
                    ),
                    const SizedBox(height: 8),
                    const _SdLabel('Location (optional)'),
                    TextFormField(
                      controller: location,
                      maxLength: 180,
                      decoration:
                          TextFormDecoration.box(hintText: 'e.g. Main office'),
                    ),
                  ],
                ),
              ),
              _SdCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SdLabel('Attachments'),
                    OutlinedButton.icon(
                      onPressed: saving || picking ? null : _pick,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: BorderSide(
                            color: AppColors.danger.withValues(alpha: 0.4)),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.attach_file),
                      label: Text(picking
                          ? 'Adding files...'
                          : 'Add attachments (PDF/image, max 5 MB each)'),
                    ),
                    for (var i = 0; i < attachments.length; i++)
                      _attachmentTile(i),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(error!,
                            style: const TextStyle(color: AppColors.danger)),
                      ),
                  ],
                ),
              ),
              _SdSubmit(
                label: 'Submit Request',
                busyLabel: 'Submitting...',
                busy: saving,
                onPressed:
                    picking || options.categories.isEmpty ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceDeskDetail extends StatefulWidget {
  const _ServiceDeskDetail({
    required this.api,
    required this.id,
    required this.canTransfer,
    required this.saveAttachment,
  });
  final ServiceDeskApi api;
  final int id;
  final bool canTransfer;
  final ServiceDeskSaver saveAttachment;

  @override
  State<_ServiceDeskDetail> createState() => _ServiceDeskDetailState();
}

class _ServiceDeskDetailState extends State<_ServiceDeskDetail> {
  late Future<Map<String, dynamic>> detail = widget.api.detail(widget.id);

  Future<void> _transfer(Map<String, dynamic> item) async {
    final done = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => _TransferScreen(api: widget.api, request: item),
    ));
    if (done == true && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => ThemedPage(
        title: 'Request detail',
        subtitle: 'Service Desk',
        onBack: () => Navigator.of(context).pop(),
        child: FutureBuilder<Map<String, dynamic>>(
          future: detail,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: ThemedMessageCard(
                  message: 'Unable to load request.',
                  details: serviceDeskError(snapshot.error!),
                  buttonText: 'Retry',
                  onRetry: () =>
                      setState(() => detail = widget.api.detail(widget.id)),
                ),
              );
            }
            final item = snapshot.data!;
            final comments = (item['comments'] as List?) ?? [];
            final attachments = (item['attachments'] as List?) ?? [];
            dynamic historyData;
            for (final key in [
              'status_histories',
              'status_history',
              'status_changes',
              'status_logs',
              'histories',
              'history',
              'timeline',
            ]) {
              if (item[key] != null) {
                historyData = item[key];
                break;
              }
            }
            final histories = _historyItems(historyData);
            final assigned = ((item['assigned_users'] as List?) ?? [])
                .map((user) => _name(user))
                .join(', ');
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                _SdCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text('${item['ticket_number'] ?? ''}',
                                style: const TextStyle(
                                    fontSize: 12, color: AppColors.grey)),
                          ),
                          _SdStatusChip(item['status']),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('${item['subject'] ?? ''}',
                          style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.dark)),
                      const SizedBox(height: 12),
                      Container(height: 1, color: AppColors.grayshade),
                      const SizedBox(height: 12),
                      _row('Category', _name(item['category'])),
                      _row('Subcategory', _name(item['subcategory'])),
                      _row('Department', _name(item['department'])),
                      if (assigned.isNotEmpty) _row('PIC', assigned),
                      if (item['location_label'] != null)
                        _row('Location', '${item['location_label']}'),
                      _row('Created', _date(item['created_at'])),
                      const SizedBox(height: 8),
                      Text('${item['description'] ?? ''}'),
                    ],
                  ),
                ),
                if (widget.canTransfer)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _SdSubmit(
                      label: 'Transfer / assign PIC',
                      busyLabel: '',
                      busy: false,
                      icon: Icons.swap_horiz,
                      onPressed: () => _transfer(item),
                    ),
                  ),
                if (attachments.isNotEmpty) ...[
                  const _SdSectionTitle('Attachments'),
                  GridView.count(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 12),
                    children: [
                      for (final attachment in attachments)
                        _AttachmentThumb(
                          api: widget.api,
                          requestId: widget.id,
                          attachment: Map<String, dynamic>.from(attachment),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => _AttachmentScreen(
                                api: widget.api,
                                requestId: widget.id,
                                attachmentId: attachment['id'] as int,
                                name:
                                    '${attachment['original_name'] ?? 'File'}',
                                isPdf: '${attachment['mime_type']}' ==
                                    'application/pdf',
                                save: widget.saveAttachment,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                if (histories.isNotEmpty) ...[
                  const _SdSectionTitle('History'),
                  _SdCard(child: _HistoryTimeline(histories: histories)),
                ],
                if (comments.isNotEmpty) ...[
                  const _SdSectionTitle('Comments'),
                  for (final comment in comments)
                    _SdCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '${comment['body'] ?? comment['message'] ?? ''}'),
                          const SizedBox(height: 4),
                          Text(_date(comment['created_at']),
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.grey)),
                        ],
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      );

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 110,
              child: Text(label,
                  style: const TextStyle(fontSize: 12, color: AppColors.grey)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.dark)),
            ),
          ],
        ),
      );
}

class _AttachmentThumb extends StatefulWidget {
  const _AttachmentThumb({
    required this.api,
    required this.requestId,
    required this.attachment,
    required this.onTap,
  });
  final ServiceDeskApi api;
  final int requestId;
  final Map<String, dynamic> attachment;
  final VoidCallback onTap;

  @override
  State<_AttachmentThumb> createState() => _AttachmentThumbState();
}

class _AttachmentThumbState extends State<_AttachmentThumb> {
  Future<Uint8List>? bytes;

  bool get _isImage => '${widget.attachment['mime_type']}'.startsWith('image/');

  @override
  void initState() {
    super.initState();
    if (_isImage) {
      bytes = widget.api
          .attachment(widget.requestId, widget.attachment['id'] as int);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = '${widget.attachment['original_name'] ?? 'File'}';
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.grayshade),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        child: Column(
          children: [
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: bytes == null
                    ? _placeholder(Icons.picture_as_pdf)
                    : FutureBuilder<Uint8List>(
                        future: bytes,
                        builder: (context, snapshot) {
                          if (snapshot.hasData) {
                            return Image.memory(
                              snapshot.data!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  _placeholder(Icons.broken_image_outlined),
                            );
                          }
                          if (snapshot.hasError) {
                            return _placeholder(Icons.broken_image_outlined);
                          }
                          return const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          );
                        },
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: AppColors.dark),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder(IconData icon) => ColoredBox(
        color: AppColors.danger.withValues(alpha: 0.06),
        child: Icon(icon, color: AppColors.danger, size: 32),
      );
}

class _HistoryTimeline extends StatelessWidget {
  const _HistoryTimeline({required this.histories});
  final List<Map<String, dynamic>> histories;

  static String? _text(Map<String, dynamic> h, List<String> keys) {
    for (final key in keys) {
      final value = h[key];
      if (value is Map) {
        for (final nestedKey in [
          'name',
          'label',
          'title',
          'value',
          'slug',
          'key',
          'code',
          'status',
        ]) {
          final nested = value[nestedKey];
          if (nested != null && '$nested'.isNotEmpty) return '$nested';
        }
      } else if (value != null && '$value'.isNotEmpty) {
        return '$value';
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    String timestamp(Map<String, dynamic> h) =>
        _text(h, [
          'created_at',
          'changed_at',
          'updated_at',
          'timestamp',
        ]) ??
        '';
    final sorted = [...histories]
      ..sort((a, b) => timestamp(b).compareTo(timestamp(a)));
    return Column(
      children: [
        for (var i = 0; i < sorted.length; i++)
          _entry(
            sorted[i],
            newest: i == 0,
            first: i == 0,
            last: i == sorted.length - 1,
          ),
      ],
    );
  }

  Widget _entry(Map<String, dynamic> h,
      {required bool newest, required bool first, required bool last}) {
    final from = _text(h, [
      'from',
      'from_value',
      'status_from',
      'old_status_name',
      'from_status',
      'old_status',
      'previous_status',
      'old_value',
    ]);
    final to = _text(h, [
      'to',
      'to_value',
      'status_to',
      'new_status_name',
      'to_status',
      'new_status',
      'current_status',
      'status',
      'new_value',
    ]);
    final event = _text(h, ['event', 'action', 'type']);
    final eventLabel = event == null
        ? ''
        : event
            .toLowerCase()
            .replaceAll('_', ' ')
            .replaceAll('-', ' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
    final isReply = eventLabel.contains('reply');
    final isCreated = eventLabel.contains('created') ||
        eventLabel.contains('request created') ||
        eventLabel == 'create';
    final isStatusChange = !isReply &&
        !isCreated &&
        (eventLabel.contains('status') || from != null || to != null);
    final title = isReply
        ? 'Reply added'
        : isCreated
            ? 'Request created'
            : isStatusChange
                ? 'Status changed'
                : event != null
                    ? _label(event)
                    : 'Status updated';
    final note = _text(h, [
      'note',
      'reason',
      'reason_text',
      'history_note',
      'status_note',
      'content',
      'text',
      'body',
      'message',
      'comment',
    ]);
    final timestamp = _text(h, [
          'created_at',
          'changed_at',
          'updated_at',
          'timestamp',
        ]) ??
        '';
    final color = newest ? AppColors.danger : AppColors.primary;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 2,
                  height: 4,
                  color: first ? Colors.transparent : AppColors.grayshade,
                ),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: newest ? color : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: color,
                      width: 2,
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: last ? Colors.transparent : AppColors.grayshade,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark,
                    ),
                  ),
                  if (timestamp.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(
                        _historyDateTime(timestamp),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  if (isStatusChange && (from != null || to != null))
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        '${from != null ? _statusLabel(from) : '-'}'
                        '${from != null && to != null ? '  →  ' : ''}'
                        '${to != null ? _statusLabel(to) : ''}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  if (note != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        note,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachmentScreen extends StatefulWidget {
  const _AttachmentScreen({
    required this.api,
    required this.requestId,
    required this.attachmentId,
    required this.name,
    required this.isPdf,
    required this.save,
  });
  final ServiceDeskApi api;
  final int requestId;
  final int attachmentId;
  final String name;
  final bool isPdf;
  final ServiceDeskSaver save;

  @override
  State<_AttachmentScreen> createState() => _AttachmentScreenState();
}

class _AttachmentScreenState extends State<_AttachmentScreen> {
  late Future<Uint8List> file = _fetch();

  Future<Uint8List> _fetch() =>
      widget.api.attachment(widget.requestId, widget.attachmentId);

  Future<void> _save(Uint8List bytes) async {
    try {
      await widget.save(widget.name, bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Unable to save file: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => ThemedPage(
        title: 'Attachment',
        subtitle: widget.name,
        onBack: () => Navigator.of(context).pop(),
        child: FutureBuilder<Uint8List>(
          future: file,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: ThemedMessageCard(
                  message: 'Unable to load attachment.',
                  details: serviceDeskError(snapshot.error!),
                  buttonText: 'Retry',
                  onRetry: () => setState(() => file = _fetch()),
                ),
              );
            }
            final bytes = snapshot.data!;
            if (widget.isPdf) {
              return Center(
                child: ElevatedButton.icon(
                  onPressed: () => _save(bytes),
                  icon: const Icon(Icons.download),
                  label: const Text('Download PDF'),
                ),
              );
            }
            return InteractiveViewer(
              child: Center(
                child: Image.memory(
                  bytes,
                  errorBuilder: (context, error, stackTrace) =>
                      const Text('Unable to display image.'),
                ),
              ),
            );
          },
        ),
      );
}

class _TransferScreen extends StatefulWidget {
  const _TransferScreen({required this.api, required this.request});
  final ServiceDeskApi api;
  final Map<String, dynamic> request;

  @override
  State<_TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<_TransferScreen> {
  final reason = TextEditingController();
  List<Map<String, dynamic>>? departments;
  List<Map<String, dynamic>> members = [];
  final Set<int> selected = {};
  late final int? currentDepartment =
      widget.request['service_department_id'] as int?;
  int? department;
  String? loadError;
  String? membersError;
  String? submitError;
  bool loadingMembers = false;
  bool saving = false;

  bool get changed => department != currentDepartment;

  @override
  void initState() {
    super.initState();
    _loadDepartments();
  }

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Future<void> _loadDepartments() async {
    setState(() => loadError = null);
    try {
      final result = await widget.api.departments();
      if (!mounted) return;
      setState(() => departments = result);
      if (result.any((item) => item['id'] == currentDepartment)) {
        await _selectDepartment(currentDepartment);
      }
    } catch (e) {
      if (mounted) setState(() => loadError = serviceDeskError(e));
    }
  }

  Future<void> _selectDepartment(int? id) async {
    setState(() {
      department = id;
      members = [];
      selected.clear();
      membersError = null;
      submitError = null;
      loadingMembers = id != null;
    });
    if (id == null) return;
    try {
      final result = await widget.api.members(id);
      if (!mounted || department != id) return;
      final ids = result.map((member) => member['user_id']).toSet();
      setState(() {
        members = result;
        if (id == currentDepartment) {
          for (final user
              in (widget.request['assigned_users'] as List?) ?? const []) {
            if (user is Map && ids.contains(user['id'])) {
              selected.add(user['id'] as int);
            }
          }
        }
      });
    } catch (e) {
      if (mounted && department == id) {
        setState(() => membersError = serviceDeskError(e));
      }
    } finally {
      if (mounted && department == id) setState(() => loadingMembers = false);
    }
  }

  Future<void> _submit() async {
    if (department == null ||
        saving ||
        loadingMembers ||
        membersError != null) {
      return;
    }
    if (changed && reason.text.trim().isEmpty) {
      setState(
          () => submitError = 'A reason is required to change department.');
      return;
    }
    setState(() {
      saving = true;
      submitError = null;
    });
    try {
      await widget.api.transfer(
        widget.request['id'] as int,
        departmentId: department!,
        assignedUserIds: selected.toList(),
        reason: reason.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => submitError = serviceDeskError(e));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !saving,
        child: ThemedPage(
          title: 'Transfer request',
          subtitle: '${widget.request['ticket_number'] ?? ''}',
          onBack: () {
            if (!saving) Navigator.of(context).pop();
          },
          child: departments == null
              ? Center(
                  child: loadError == null
                      ? const CircularProgressIndicator()
                      : ThemedMessageCard(
                          message: 'Unable to load departments.',
                          details: loadError,
                          buttonText: 'Retry',
                          onRetry: _loadDepartments,
                        ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    _SdCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SdLabel('Destination department',
                              required: true),
                          DropdownButtonFormField<int>(
                            initialValue: department,
                            isExpanded: true,
                            decoration: TextFormDecoration.box(
                                hintText: 'Select department'),
                            items: [
                              for (final item in departments!)
                                DropdownMenuItem<int>(
                                  value: item['id'] as int,
                                  child: Text('${item['name']}'),
                                ),
                            ],
                            onChanged: saving ? null : _selectDepartment,
                          ),
                          const SizedBox(height: 16),
                          _SdLabel(changed ? 'Reason' : 'Reason (optional)',
                              required: changed),
                          TextField(
                            controller: reason,
                            maxLength: 2000,
                            minLines: 2,
                            maxLines: 4,
                            decoration: TextFormDecoration.box(
                                hintText: 'Why is it being transferred?'),
                          ),
                        ],
                      ),
                    ),
                    _SdCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SdLabel(
                              'PIC (optional; none selected clears all)'),
                          if (loadingMembers)
                            const Center(child: CircularProgressIndicator())
                          else if (membersError != null)
                            ThemedMessageCard(
                              message: 'Unable to load members.',
                              details: membersError,
                              buttonText: 'Retry',
                              onRetry: () => _selectDepartment(department),
                            )
                          else if (department != null && members.isEmpty)
                            const Text(
                                'This department has no active members.'),
                          for (final member in members)
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              activeColor: AppColors.danger,
                              value: selected.contains(member['user_id']),
                              title: Text('${member['name'] ?? '-'}'),
                              onChanged: saving
                                  ? null
                                  : (value) => setState(() {
                                        final id = member['user_id'] as int;
                                        value == true
                                            ? selected.add(id)
                                            : selected.remove(id);
                                      }),
                            ),
                          if (submitError != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(submitError!,
                                  style:
                                      const TextStyle(color: AppColors.danger)),
                            ),
                        ],
                      ),
                    ),
                    _SdSubmit(
                      label: 'Save',
                      busyLabel: 'Saving...',
                      busy: saving,
                      icon: Icons.swap_horiz,
                      onPressed: department == null ||
                              loadingMembers ||
                              membersError != null
                          ? null
                          : _submit,
                    ),
                  ],
                ),
        ),
      );
}
