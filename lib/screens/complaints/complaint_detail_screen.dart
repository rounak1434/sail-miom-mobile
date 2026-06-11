import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_routes.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/photo_picker.dart';
import '../../data/models/complaint.dart';
import '../../providers/auth_provider.dart';
import '../../providers/complaint_provider.dart';
import '../../widgets/sail_widgets.dart';

class ComplaintDetailScreen extends StatefulWidget {
  const ComplaintDetailScreen({super.key, required this.complaintId});
  final int complaintId;

  @override
  State<ComplaintDetailScreen> createState() => _ComplaintDetailScreenState();
}

class _ComplaintDetailScreenState extends State<ComplaintDetailScreen>
    with SingleTickerProviderStateMixin {
  ComplaintModel? _complaint;
  bool _loading = true;
  bool _uploadingPhotos = false;
  String? _error;
  late final TabController _tabs;
  final List<_Comment> _comments = [];
  final _commentCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final provider = context.read<ComplaintProvider>();
    final c = await provider.getDetail(widget.complaintId);
    if (!mounted) return;
    setState(() {
      _complaint = c;
      _loading = false;
      // Surface the real reason (e.g. "Cannot reach server" on a DNS/network
      // failure) instead of always claiming the complaint doesn't exist.
      _error = c == null ? (provider.error ?? 'Complaint not found') : null;
    });
  }

  Future<void> _updateStatus(String status) async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => const _NoteDialog(),
    );
    if (!mounted) return;
    final ok = await context
        .read<ComplaintProvider>()
        .updateStatus(widget.complaintId, status, note: note);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status → ${AppStrings.prettyEnum(status)}'),
          backgroundColor: AppColors.green,
        ),
      );
      _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Update failed'),
          backgroundColor: AppColors.red,
        ),
      );
    }
  }

  Future<void> _pickAndUploadPhotos() async {
    final files = await pickPhotos(context);
    if (files.isEmpty || !mounted) return;
    setState(() => _uploadingPhotos = true);
    final result = await context
        .read<ComplaintProvider>()
        .uploadAttachments(widget.complaintId, files);
    if (!mounted) return;
    setState(() => _uploadingPhotos = false);
    switch (result.status) {
      case AttachmentUploadStatus.uploaded:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${result.attachments.length} photo(s) uploaded'),
            backgroundColor: AppColors.green,
          ),
        );
        _load(); // refresh so the new attachments (with signed URLs) appear
        break;
      case AttachmentUploadStatus.queued:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${files.length} photo(s) queued — will upload when back online'),
            backgroundColor: AppColors.amber,
          ),
        );
        break;
      case AttachmentUploadStatus.failed:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.read<ComplaintProvider>().error ?? 'Upload failed'),
            backgroundColor: AppColors.red,
          ),
        );
        break;
    }
  }

  Future<void> _deletePhoto(int attachmentId) async {
    final ok = await context
        .read<ComplaintProvider>()
        .deleteAttachment(widget.complaintId, attachmentId);
    if (!mounted) return;
    if (ok) {
      _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete photo'), backgroundColor: AppColors.red),
      );
    }
  }

  // Back works regardless of how we got here: pop if there's something to pop
  // (pushed from the list / a notification), otherwise fall back to the
  // complaints list (we were reached via context.go after creating a complaint,
  // which replaces the stack — so there's nothing to pop).
  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.complaints);
    }
  }

  void _addComment() {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _comments.add(_Comment(
        user: context.read<AuthProvider>().user?.name ?? 'You',
        text: text,
        time: 'Just now',
      ));
      _commentCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.orange)),
      );
    }
    if (_error != null || _complaint == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Complaint'),
          leading: IconButton(
            icon: const Icon(Icons.chevron_left, size: 28),
            onPressed: _goBack,
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(_error ?? 'Not found',
                style: const TextStyle(color: AppColors.red)),
          ),
        ),
      );
    }
    final c = _complaint!;
    final priorityColor = AppColors.priorityFor(c.priority);
    final role =
        context.read<AuthProvider>().user?.role.toUpperCase() ?? '';
    final canUpdate =
        role == 'CONTRACTOR' || role == 'ADMIN' || role == 'SUPERADMIN';

    return Scaffold(
      backgroundColor: AppColors.bg1,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppColors.bg1,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, size: 28),
          onPressed: _goBack,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              c.complaintNumber,
              style: const TextStyle(
                color: AppColors.t1,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              c.locationName,
              style: const TextStyle(
                color: AppColors.t3,
                fontSize: 11,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(child: StatusBadge(status: c.status)),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [priorityColor.withValues(alpha: 0.08), Colors.transparent],
              ),
              border: const Border(
                bottom: BorderSide(color: AppColors.border),
              ),
            ),
            padding:
                const EdgeInsets.fromLTRB(16, 10, 16, 10).copyWith(left: 13),
            child: Container(
              padding: const EdgeInsets.only(left: 3),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: priorityColor, width: 3),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.only(left: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.title,
                      style: const TextStyle(
                        color: AppColors.t1,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        PriorityBadge(priority: c.priority),
                        if (c.safetyConcern)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              '⚠ SAFETY CONCERN',
                              style: TextStyle(
                                color: AppColors.red,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (c.isSlaBreached)
                          const Text(
                            'SLA BREACHED',
                            style: TextStyle(
                              color: AppColors.red,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            color: AppColors.bg2,
            child: TabBar(
              controller: _tabs,
              labelColor: AppColors.orange,
              unselectedLabelColor: AppColors.t3,
              indicatorColor: AppColors.orange,
              indicatorWeight: 2,
              labelStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle: const TextStyle(fontSize: 12),
              tabs: [
                const Tab(text: 'Details'),
                const Tab(text: 'Timeline'),
                Tab(text: 'Comments (${_comments.length})'),
                Tab(text: 'Photos (${c.attachments.length})'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _DetailsTab(complaint: c),
                _TimelineTab(complaint: c),
                _CommentsTab(
                  comments: _comments,
                  controller: _commentCtrl,
                  onSubmit: _addComment,
                ),
                _PhotosTab(
                  complaint: c,
                  uploading: _uploadingPhotos,
                  onUpload: _pickAndUploadPhotos,
                  onDelete: _deletePhoto,
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: !canUpdate
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: AppColors.bg2,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    if (c.status == 'OPEN')
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.statusInProgress,
                          ),
                          onPressed: () => _updateStatus('IN_PROGRESS'),
                          icon: const Icon(Icons.play_arrow, size: 18),
                          label: const Text('Start Work'),
                        ),
                      ),
                    if (c.status == 'IN_PROGRESS')
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.green,
                          ),
                          onPressed: () => _updateStatus('RESOLVED'),
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('Mark Resolved'),
                        ),
                      ),
                    if (c.status == 'RESOLVED')
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _updateStatus('CLOSED'),
                          icon: const Icon(Icons.lock_outline, size: 16),
                          label: const Text('Close'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _DetailsTab extends StatelessWidget {
  const _DetailsTab({required this.complaint});
  final ComplaintModel complaint;

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd MMM yyyy, HH:mm');
    final rows = <List<String>>[
      ['Location', complaint.locationName],
      ['Installation Type', complaint.installationTypeName],
      ['Installation', complaint.installationName ?? '—'],
      ['Raised By', complaint.raisedByName],
      ['Assigned To', complaint.assignedToName ?? 'Unassigned'],
      ['Raised', df.format(complaint.createdAt)],
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final r in rows)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(
              border:
                  Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    r[0],
                    style: const TextStyle(
                      color: AppColors.t3,
                      fontSize: 12,
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    r[1],
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: r[0] == 'Assigned To' &&
                              complaint.assignedToName == null
                          ? AppColors.amber
                          : AppColors.t1,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        const SectionLabel('Description'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.bg2,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            complaint.description,
            style: const TextStyle(
              color: AppColors.t1,
              fontSize: 13,
              height: 1.6,
            ),
          ),
        ),
        if (complaint.safetyConcern &&
            complaint.safetyDescription != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.red.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.red.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '⚠ Safety Note',
                  style: TextStyle(
                    color: AppColors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  complaint.safetyDescription!,
                  style: const TextStyle(
                    color: AppColors.t1,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}

class _TimelineTab extends StatelessWidget {
  const _TimelineTab({required this.complaint});
  final ComplaintModel complaint;
  @override
  Widget build(BuildContext context) {
    // Backend doesn't return timeline in the basic model; show stub events.
    final df = DateFormat('dd MMM, HH:mm');
    final events = <_Event>[
      _Event(
        title: 'Complaint Raised',
        user: complaint.raisedByName,
        time: df.format(complaint.createdAt),
        active: true,
      ),
      if (complaint.assignedToName != null)
        _Event(
          title: 'Assigned → ${complaint.assignedToName}',
          user: 'System',
          time: df.format(complaint.createdAt),
        ),
      if (complaint.status != 'OPEN')
        _Event(
          title: 'Status → ${AppStrings.prettyEnum(complaint.status)}',
          user: complaint.assignedToName ?? complaint.raisedByName,
          time: df.format(complaint.updatedAt),
        ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (var i = 0; i < events.length; i++) ...[
          _TimelineRow(event: events[i], isFirst: i == 0),
          if (i < events.length - 1) const SizedBox(height: 4),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}

class _Event {
  _Event({
    required this.title,
    required this.user,
    required this.time,
    this.active = false,
  });
  final String title;
  final String user;
  final String time;
  final bool active;
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.event, required this.isFirst});
  final _Event event;
  final bool isFirst;
  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: event.active ? AppColors.blue : AppColors.bg3,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: event.active ? AppColors.blue : AppColors.border,
                    width: 2,
                  ),
                ),
                child: Icon(
                  event.active ? Icons.add : Icons.check,
                  size: 14,
                  color: event.active ? Colors.white : AppColors.t3,
                ),
              ),
              Expanded(
                child: Container(
                  width: 2,
                  margin: const EdgeInsets.only(top: 2),
                  color: AppColors.border,
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          event.title,
                          style: const TextStyle(
                            color: AppColors.t1,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        event.time,
                        style: const TextStyle(
                          color: AppColors.t3,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    event.user,
                    style: const TextStyle(
                      color: AppColors.blue,
                      fontSize: 11,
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

class _Comment {
  _Comment({required this.user, required this.text, required this.time});
  final String user;
  final String text;
  final String time;
}

class _CommentsTab extends StatelessWidget {
  const _CommentsTab({
    required this.comments,
    required this.controller,
    required this.onSubmit,
  });
  final List<_Comment> comments;
  final TextEditingController controller;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: comments.isEmpty
              ? const Center(
                  child: Text(
                    'No comments yet',
                    style: TextStyle(color: AppColors.t3),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: comments.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final c = comments[i];
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InitialsAvatar(name: c.user, size: 32),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.bg3,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.zero,
                                topRight: Radius.circular(10),
                                bottomLeft: Radius.circular(10),
                                bottomRight: Radius.circular(10),
                              ),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        c.user,
                                        style: const TextStyle(
                                          color: AppColors.t1,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      c.time,
                                      style: const TextStyle(
                                        color: AppColors.t3,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  c.text,
                                  style: const TextStyle(
                                    color: AppColors.t1,
                                    fontSize: 13,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: AppColors.bg1,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  maxLines: 2,
                  minLines: 1,
                  style:
                      const TextStyle(color: AppColors.t1, fontSize: 13),
                  decoration: const InputDecoration(
                    hintText: 'Add a comment…',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.orange,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: IconButton(
                  icon: const Icon(Icons.send, color: Colors.white, size: 18),
                  onPressed: onSubmit,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PhotosTab extends StatelessWidget {
  const _PhotosTab({
    required this.complaint,
    required this.uploading,
    required this.onUpload,
    required this.onDelete,
  });
  final ComplaintModel complaint;
  final bool uploading;
  final VoidCallback onUpload;
  final void Function(int attachmentId) onDelete;

  @override
  Widget build(BuildContext context) {
    final photos = complaint.attachments;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: uploading ? null : onUpload,
              style: FilledButton.styleFrom(backgroundColor: AppColors.orange),
              icon: uploading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.add_a_photo_outlined, size: 18),
              label: Text(uploading ? 'Uploading…' : 'Add Photos'),
            ),
          ),
        ),
        Expanded(
          child: photos.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.camera_alt_outlined,
                            size: 48, color: AppColors.t3),
                        SizedBox(height: 12),
                        Text('No photos yet',
                            style:
                                TextStyle(color: AppColors.t3, fontSize: 13)),
                      ],
                    ),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 4 / 3,
                  ),
                  itemCount: photos.length,
                  itemBuilder: (_, i) {
                    final a = photos[i];
                    final isImage = a.fileType.startsWith('image/');
                    return GestureDetector(
                      onTap: isImage
                          ? () => _openViewer(context, a.fileUrl, a.fileName)
                          : null,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (isImage)
                              CachedNetworkImage(
                                imageUrl: a.fileUrl,
                                fit: BoxFit.cover,
                                placeholder: (_, _) => Container(
                                  color: AppColors.bg3,
                                  child: const Center(
                                    child: SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.t3),
                                    ),
                                  ),
                                ),
                                errorWidget: (_, _, _) => Container(
                                  color: AppColors.bg3,
                                  child: const Icon(Icons.broken_image_outlined,
                                      color: AppColors.t3),
                                ),
                              )
                            else
                              Container(
                                color: AppColors.bg3,
                                child: const Center(
                                  child: Icon(Icons.insert_drive_file_outlined,
                                      color: AppColors.t3, size: 30),
                                ),
                              ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => _confirmDelete(context, a.id),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.55),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close,
                                      color: Colors.white, size: 14),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _openViewer(BuildContext context, String url, String name) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Flexible(
              child: InteractiveViewer(
                child: CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.contain,
                  placeholder: (_, _) => const Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(color: AppColors.orange),
                  ),
                  errorWidget: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(40),
                    child: Icon(Icons.broken_image_outlined,
                        color: Colors.white),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(name,
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, int attachmentId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bg2,
        title: const Text('Delete photo?',
            style: TextStyle(color: AppColors.t1)),
        content: const Text('This cannot be undone.',
            style: TextStyle(color: AppColors.t2)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              onDelete(attachmentId);
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.red)),
          ),
        ],
      ),
    );
  }
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog();
  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _ctrl = TextEditingController();
  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.bg2,
      title: const Text('Add note (optional)'),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        maxLines: 3,
        decoration: const InputDecoration(hintText: 'Note…'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, null),
          child: const Text('Skip'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _ctrl.text.trim().isEmpty ? null : _ctrl.text.trim(),
          ),
          child: const Text('Submit'),
        ),
      ],
    );
  }
}
