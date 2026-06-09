import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';
import '../../core/storage/local_cache.dart';
import '../../data/models/drawing_annotation.dart';
import '../../providers/auth_provider.dart';
import '../../providers/drawing_provider.dart';

// Palette offered in markup mode.
const List<Color> _kPenColors = [
  Color(0xFFD62828), // red
  Color(0xFF1D72E8), // blue
  Color(0xFF2D9D5F), // green
  Color(0xFFF4A12B), // amber
  Color(0xFF111111), // near-black
];
const double _kPenWidth = 3.0;

class DrawingViewerScreen extends StatefulWidget {
  const DrawingViewerScreen({
    super.key,
    required this.drawingId,
    this.drawingNumber = '',
    this.fileType = 'pdf',
  });
  final int drawingId;
  final String drawingNumber;
  final String fileType;

  @override
  State<DrawingViewerScreen> createState() => _DrawingViewerScreenState();
}

class _DrawingViewerScreenState extends State<DrawingViewerScreen> {
  String? _localPath;
  String? _downloadUrl; // used for DWG open-with
  bool _loading = true;
  String? _error;
  int _page = 0;
  int _totalPages = 0;
  PDFViewController? _controller;

  // FIX #7: persisted bookmark
  bool _bookmarked = false;

  // FIX #8: annotation note
  String _note = '';
  final _noteCtrl = TextEditingController();

  // On-PDF freehand markup (shared via backend).
  bool _markupMode = false;
  Color _penColor = _kPenColors.first;
  final List<_DraftStroke> _drafts = [];
  _DraftStroke? _current;
  bool _savingMarkup = false;

  bool get _isDwg {
    final t = widget.fileType.toLowerCase();
    return t == 'dwg' || t == 'dxf';
  }

  @override
  void initState() {
    super.initState();
    _open();
    _loadPersistedState();
    // Load shared markup from the backend once the first frame is up.
    if (!_isDwg) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<DrawingProvider>().loadAnnotations(widget.drawingId);
      });
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  // FIX #7 + #8: load bookmark and note from SharedPreferences
  Future<void> _loadPersistedState() async {
    final bookmarked = await LocalCache.isBookmarked(widget.drawingId);
    final note = await LocalCache.loadNote(widget.drawingId);
    if (mounted) {
      setState(() {
        _bookmarked = bookmarked;
        _note = note ?? '';
        _noteCtrl.text = _note;
      });
    }
  }

  Future<void> _open() async {
    final p = context.read<DrawingProvider>();

    // FIX #11: For DWG/DXF just get the download URL — no in-app rendering
    if (_isDwg) {
      final url = await p.getDownloadUrl(widget.drawingId);
      if (mounted) {
        setState(() {
          _loading = false;
          _downloadUrl = url;
          if (url == null) _error = 'Could not retrieve download URL for this CAD file.';
        });
      }
      return;
    }

    var path = await p.cachedPath(widget.drawingId);
    path ??= await p.downloadPdf(widget.drawingId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _localPath = path;
      _error = path == null ? (p.error ?? 'Could not download this drawing') : null;
    });
  }

  // Open the drawing in an external app / browser so the user can save or share it.
  Future<void> _saveExternally() async {
    final p = context.read<DrawingProvider>();
    final url = _downloadUrl ?? await p.getDownloadUrl(widget.drawingId);
    if (!mounted) return;
    if (url == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Download link unavailable'),
        backgroundColor: AppColors.red,
      ));
      return;
    }
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (mounted && !ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Could not open the file'),
        backgroundColor: AppColors.red,
      ));
    }
  }

  // FIX #7: toggle bookmark and persist
  Future<void> _toggleBookmark() async {
    await LocalCache.toggleBookmark(widget.drawingId);
    setState(() => _bookmarked = !_bookmarked);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_bookmarked ? 'Bookmarked' : 'Bookmark removed'),
        duration: const Duration(seconds: 1),
        backgroundColor: _bookmarked ? AppColors.amber : AppColors.t3,
      ));
    }
  }

  // FIX #8: show annotation bottom sheet
  void _showNoteSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bg2,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          left: 20, right: 20, top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.edit_note, color: AppColors.orange, size: 20),
                const SizedBox(width: 8),
                const Text('Annotation Note',
                    style: TextStyle(color: AppColors.t1, fontWeight: FontWeight.w700, fontSize: 15)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.t3, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteCtrl,
              maxLines: 5,
              style: const TextStyle(color: AppColors.t1, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Add your notes or annotations for this drawing…',
                hintStyle: const TextStyle(color: AppColors.t3, fontSize: 13),
                filled: true,
                fillColor: AppColors.bg3,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () async {
                final newNote = _noteCtrl.text;
                await LocalCache.saveNote(widget.drawingId, newNote);
                if (!mounted) return;
                setState(() => _note = newNote.trim());
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Note saved'),
                  duration: Duration(seconds: 1),
                  backgroundColor: AppColors.green,
                ));
              },
              icon: const Icon(Icons.save_outlined, size: 16),
              label: const Text('Save Note'),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Markup mode ──────────────────────────────────────────────────────────
  void _toggleMarkup() {
    setState(() {
      _markupMode = !_markupMode;
      _current = null;
      if (!_markupMode) _drafts.clear(); // leaving discards unsaved drafts
    });
    if (_markupMode) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Markup mode — drawing on page ${_page + 1}. Page is locked while you mark.'),
        duration: const Duration(seconds: 2),
        backgroundColor: AppColors.t3,
      ));
    }
  }

  void _undoDraft() {
    if (_drafts.isEmpty) return;
    setState(() => _drafts.removeLast());
  }

  void _clearDrafts() {
    if (_drafts.isEmpty) return;
    setState(() => _drafts.clear());
  }

  Future<void> _saveMarkup() async {
    if (_drafts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Nothing to save — draw something first'),
        duration: Duration(seconds: 1),
      ));
      return;
    }
    setState(() => _savingMarkup = true);
    final p = context.read<DrawingProvider>();
    var ok = true;
    // Copy so finalising a stroke mid-save can't mutate the list we iterate.
    for (final stroke in List<_DraftStroke>.from(_drafts)) {
      if (stroke.points.length < 2) continue;
      final saved = await p.addAnnotation(
        widget.drawingId,
        page: stroke.page,
        color: _hexFromColor(stroke.color),
        width: stroke.width,
        points: stroke.points,
      );
      if (!saved) ok = false;
    }
    if (!mounted) return;
    setState(() {
      _savingMarkup = false;
      if (ok) _drafts.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? 'Markup saved & shared' : 'Some markup could not be saved'),
      duration: const Duration(seconds: 2),
      backgroundColor: ok ? AppColors.green : AppColors.red,
    ));
  }

  Future<void> _clearMyMarkup() async {
    final myId = context.read<AuthProvider>().user?.id;
    final mine = context
        .read<DrawingProvider>()
        .annotationsFor(widget.drawingId)
        .where((a) => a.page == _page && (myId == null || a.createdById == myId))
        .toList();
    if (mine.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('No markup of yours on this page'),
        duration: Duration(seconds: 1),
      ));
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.bg2,
        title: const Text('Clear your markup?', style: TextStyle(color: AppColors.t1)),
        content: Text('Remove ${mine.length} of your stroke(s) on page ${_page + 1}? This cannot be undone.',
            style: const TextStyle(color: AppColors.t2)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear', style: TextStyle(color: AppColors.red)),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    final p = context.read<DrawingProvider>();
    for (final a in mine) {
      await p.deleteAnnotation(widget.drawingId, a.id);
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Your markup on this page was cleared'),
        duration: Duration(seconds: 1),
        backgroundColor: AppColors.t3,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress =
        context.watch<DrawingProvider>().downloadProgress[widget.drawingId];
    final savedStrokes = context
        .watch<DrawingProvider>()
        .annotationsFor(widget.drawingId)
        .where((a) => a.page == _page)
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFF040C18),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.bg2,
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left, size: 26),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          widget.drawingNumber.isEmpty ? 'Drawing Viewer' : widget.drawingNumber,
                          style: const TextStyle(
                            color: AppColors.t1, fontSize: 13, fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (_totalPages > 0)
                          Text('Page ${_page + 1} of $_totalPages',
                              style: const TextStyle(color: AppColors.t3, fontSize: 10)),
                      ],
                    ),
                  ),
                  // On-PDF markup toggle (PDF only)
                  if (!_isDwg && _localPath != null)
                    IconButton(
                      tooltip: _markupMode ? 'Exit markup' : 'Markup',
                      icon: Icon(_markupMode ? Icons.draw : Icons.draw_outlined, size: 22),
                      color: _markupMode ? AppColors.orange : AppColors.t3,
                      onPressed: _toggleMarkup,
                    ),
                  // FIX #8: annotation button (shows dot indicator if note exists)
                  Stack(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_note, size: 22),
                        color: _note.isNotEmpty ? AppColors.orange : AppColors.t3,
                        onPressed: _showNoteSheet,
                      ),
                      if (_note.isNotEmpty)
                        Positioned(
                          right: 8, top: 8,
                          child: Container(
                            width: 7, height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.orange, shape: BoxShape.circle),
                          ),
                        ),
                    ],
                  ),
                  // FIX #7: persisted bookmark button
                  IconButton(
                    icon: Icon(
                      _bookmarked ? Icons.bookmark : Icons.bookmark_outline,
                      color: _bookmarked ? AppColors.amber : AppColors.t3,
                    ),
                    onPressed: _toggleBookmark,
                  ),
                  IconButton(
                    tooltip: 'Open / save externally',
                    icon: Icon(
                      _localPath != null || _downloadUrl != null
                          ? Icons.ios_share
                          : Icons.download_outlined,
                      color: _localPath != null || _downloadUrl != null
                          ? AppColors.green
                          : AppColors.blue,
                    ),
                    onPressed: _saveExternally,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: _loading
          ? _ProgressBody(progress: progress)
          : _error != null
              ? _ErrorBody(error: _error!)
              : _isDwg
                  ? _DwgBody(downloadUrl: _downloadUrl)   // FIX #11
                  : Stack(
                      children: [
                        PDFView(
                          filePath: _localPath!,
                          enableSwipe: !_markupMode, // lock the page while marking
                          autoSpacing: true,
                          pageFling: !_markupMode,
                          nightMode: false,
                          defaultPage: _page,
                          onRender: (pages) => setState(() => _totalPages = pages ?? 0),
                          onViewCreated: (c) => _controller = c,
                          onPageChanged: (page, _) => setState(() => _page = page ?? 0),
                          onError: (e) => setState(() => _error = e.toString()),
                        ),
                        // Markup overlay — read-only when not in markup mode (lets
                        // the PDF below receive gestures), interactive otherwise.
                        Positioned.fill(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final size = constraints.biggest;
                              final painter = _MarkupPainter(
                                saved: savedStrokes,
                                drafts: _drafts,
                                current: _current,
                              );
                              if (!_markupMode) {
                                return IgnorePointer(
                                  child: CustomPaint(size: size, painter: painter),
                                );
                              }
                              return GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onPanStart: (d) {
                                  final n = _normalize(d.localPosition, size);
                                  setState(() {
                                    _current = _DraftStroke(
                                      page: _page,
                                      color: _penColor,
                                      width: _kPenWidth,
                                      points: [n],
                                    );
                                  });
                                },
                                onPanUpdate: (d) {
                                  if (_current == null) return;
                                  final n = _normalize(d.localPosition, size);
                                  setState(() => _current!.points.add(n));
                                },
                                onPanEnd: (_) {
                                  if (_current == null) return;
                                  setState(() {
                                    if (_current!.points.length >= 2) _drafts.add(_current!);
                                    _current = null;
                                  });
                                },
                                child: CustomPaint(size: size, painter: painter),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
      bottomNavigationBar: (!_isDwg && _localPath != null)
          ? (_markupMode
              ? _buildMarkupBar()
              : SafeArea(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: const BoxDecoration(
                  color: AppColors.bg2,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    _ToolButton(
                      icon: Icons.first_page,
                      onTap: _totalPages > 0 ? () => _controller?.setPage(0) : null,
                    ),
                    const SizedBox(width: 8),
                    Container(
                      alignment: Alignment.center,
                      width: 64,
                      child: Text(
                        _totalPages > 0 ? '${_page + 1} / $_totalPages' : '—',
                        style: const TextStyle(
                            color: AppColors.t2, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const Spacer(),
                    _ToolButton(
                      icon: Icons.chevron_left,
                      onTap: _page > 0 ? () => _controller?.setPage(_page - 1) : null,
                    ),
                    const SizedBox(width: 6),
                    _ToolButton(
                      icon: Icons.chevron_right,
                      onTap: _page < _totalPages - 1
                          ? () => _controller?.setPage(_page + 1)
                          : null,
                    ),
                  ],
                ),
              ),
            ))
          : null,
    );
  }

  // Markup toolbar shown in place of the page-nav bar while marking up.
  Widget _buildMarkupBar() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: const BoxDecoration(
          color: AppColors.bg2,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Colour palette
            Row(
              children: [
                for (final c in _kPenColors)
                  GestureDetector(
                    onTap: () => setState(() => _penColor = c),
                    child: Container(
                      margin: const EdgeInsets.only(right: 10),
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _penColor == c ? Colors.white : AppColors.border,
                          width: _penColor == c ? 2.5 : 1,
                        ),
                      ),
                    ),
                  ),
                const Spacer(),
                Text('Page ${_page + 1}',
                    style: const TextStyle(color: AppColors.t3, fontSize: 11)),
              ],
            ),
            const SizedBox(height: 8),
            // Actions
            Row(
              children: [
                _MarkupAction(icon: Icons.undo, label: 'Undo', onTap: _drafts.isEmpty ? null : _undoDraft),
                const SizedBox(width: 8),
                _MarkupAction(icon: Icons.clear, label: 'Clear', onTap: _drafts.isEmpty ? null : _clearDrafts),
                const SizedBox(width: 8),
                _MarkupAction(icon: Icons.delete_outline, label: 'Erase mine', onTap: _clearMyMarkup),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _savingMarkup ? null : _saveMarkup,
                  icon: _savingMarkup
                      ? const SizedBox(
                          width: 14, height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save_outlined, size: 16),
                  label: Text(_savingMarkup ? 'Saving…' : 'Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Markup helpers ──────────────────────────────────────────────────────────

Offset _normalize(Offset p, Size size) {
  final w = size.width <= 0 ? 1.0 : size.width;
  final h = size.height <= 0 ? 1.0 : size.height;
  return Offset((p.dx / w).clamp(0.0, 1.0), (p.dy / h).clamp(0.0, 1.0));
}

String _hexFromColor(Color c) {
  int ch(double v) => (v * 255).round().clamp(0, 255);
  String h(int v) => v.toRadixString(16).padLeft(2, '0');
  return '#${h(ch(c.r))}${h(ch(c.g))}${h(ch(c.b))}'.toUpperCase();
}

Color _colorFromHex(String s) {
  var h = s.replaceAll('#', '').trim();
  if (h.length == 6) h = 'FF$h';
  return Color(int.tryParse(h, radix: 16) ?? 0xFFD62828);
}

/// One unsaved freehand stroke captured in markup mode (normalised points).
class _DraftStroke {
  _DraftStroke({
    required this.page,
    required this.color,
    required this.width,
    required this.points,
  });
  final int page;
  final Color color;
  final double width;
  final List<Offset> points;
}

class _MarkupPainter extends CustomPainter {
  _MarkupPainter({required this.saved, required this.drafts, this.current});
  final List<DrawingAnnotation> saved;
  final List<_DraftStroke> drafts;
  final _DraftStroke? current;

  void _stroke(Canvas canvas, Size size, List<Offset> pts, Color color, double width) {
    if (pts.length < 2) {
      if (pts.length == 1) {
        canvas.drawCircle(
          Offset(pts.first.dx * size.width, pts.first.dy * size.height),
          width / 2,
          Paint()..color = color,
        );
      }
      return;
    }
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(pts.first.dx * size.width, pts.first.dy * size.height);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx * size.width, pts[i].dy * size.height);
    }
    canvas.drawPath(path, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final a in saved) {
      _stroke(canvas, size, a.points, _colorFromHex(a.color), a.width);
    }
    for (final d in drafts) {
      _stroke(canvas, size, d.points, d.color, d.width);
    }
    if (current != null) {
      _stroke(canvas, size, current!.points, current!.color, current!.width);
    }
  }

  @override
  bool shouldRepaint(covariant _MarkupPainter old) => true;
}

class _MarkupAction extends StatelessWidget {
  const _MarkupAction({required this.icon, required this.label, this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: enabled ? AppColors.bg3 : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: enabled ? AppColors.border : Colors.transparent),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: enabled ? AppColors.t1 : AppColors.t3),
            const SizedBox(width: 5),
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    color: enabled ? AppColors.t1 : AppColors.t3,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

// ─── FIX #11: DWG fallback body ───────────────────────────────────────────────
class _DwgBody extends StatelessWidget {
  const _DwgBody({this.downloadUrl});
  final String? downloadUrl;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                color: AppColors.bg3,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(Icons.architecture, color: AppColors.blue, size: 36),
            ),
            const SizedBox(height: 16),
            const Text('CAD Drawing File',
                style: TextStyle(color: AppColors.t1, fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
              'DWG/DXF files cannot be previewed in the app.\nOpen with AutoCAD, eDrawings, or another CAD application.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.t3, fontSize: 12, height: 1.5),
            ),
            if (downloadUrl != null) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () async {
                  final uri = Uri.parse(downloadUrl!);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.blue.withValues(alpha: 0.15),
                  foregroundColor: AppColors.blue,
                ),
                icon: const Icon(Icons.open_in_new, size: 16),
                label: const Text('Open / Download File'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: enabled ? AppColors.bg3 : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: enabled ? AppColors.border : Colors.transparent),
        ),
        child: Icon(icon, size: 18, color: enabled ? AppColors.t1 : AppColors.t3),
      ),
    );
  }
}

class _ProgressBody extends StatelessWidget {
  const _ProgressBody({this.progress});
  final double? progress;
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 56, height: 56,
            child: CircularProgressIndicator(
              value: progress, strokeWidth: 3, color: AppColors.orange),
          ),
          const SizedBox(height: 14),
          Text(
            progress == null
                ? 'Loading drawing…'
                : 'Downloading ${(progress! * 100).toStringAsFixed(0)}%',
            style: const TextStyle(color: AppColors.t2, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.error});
  final String error;
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning_amber, color: AppColors.amber, size: 48),
            const SizedBox(height: 12),
            const Text('Could not open drawing',
                style: TextStyle(color: AppColors.t1, fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(error,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.t3, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
