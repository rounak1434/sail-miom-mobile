import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_routes.dart';
import '../../data/models/drawing.dart';
import '../../providers/drawing_provider.dart';
import '../../widgets/sail_widgets.dart';

class DrawingsScreen extends StatefulWidget {
  const DrawingsScreen({super.key});
  @override
  State<DrawingsScreen> createState() => _DrawingsScreenState();
}

class _DrawingsScreenState extends State<DrawingsScreen> {
  final _searchCtrl = TextEditingController();

  static const _filterOptions = [
    ['ALL', 'All'],
    ['substation', 'SLD'],
    ['transformer', 'Transformer'],
    ['motor', 'Motor'],
    ['panel', 'Panel'],
    ['cable', 'Cable'],
    ['layout', 'Layout'],
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DrawingProvider>().load();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<DrawingProvider>();
    return Scaffold(
      backgroundColor: AppColors.bg1,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Electrical Drawings',
                    style: TextStyle(
                      color: AppColors.t1,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SailSearchField(
                    controller: _searchCtrl,
                    onChanged: (v) =>
                        context.read<DrawingProvider>().setQuery(v),
                    placeholder: 'Search drawing number, title, location…',
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in _filterOptions)
                          FilterChipPill(
                            label: f[1],
                            count: f[0] == 'ALL' ? p.items.length : null,
                            selected: p.typeFilter == f[0],
                            onTap: () => context
                                .read<DrawingProvider>()
                                .setTypeFilter(f[0]),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.orange,
                backgroundColor: AppColors.bg2,
                onRefresh: () =>
                    context.read<DrawingProvider>().load(force: true),
                child: _Body(provider: p),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.provider});
  final DrawingProvider provider;
  @override
  Widget build(BuildContext context) {
    if (provider.isLoading && provider.items.isEmpty) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.orange));
    }
    if (provider.error != null && provider.items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(40),
        children: [
          const SizedBox(height: 60),
          const Icon(Icons.cloud_off, size: 48, color: AppColors.t3),
          const SizedBox(height: 12),
          const Text(
            'Could not load drawings',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.t2,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            provider.error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.t3, fontSize: 12),
          ),
        ],
      );
    }
    if (provider.items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(40),
        children: const [
          SizedBox(height: 60),
          Icon(Icons.menu_book_outlined, size: 48, color: AppColors.t3),
          SizedBox(height: 12),
          Text(
            'No drawings yet',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.t2,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Drawings uploaded by admin will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.t3, fontSize: 12),
          ),
        ],
      );
    }
    final items = provider.items;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _DrawingCard(d: items[i]),
    );
  }
}

class _DrawingCard extends StatelessWidget {
  const _DrawingCard({required this.d});
  final DrawingModel d;

  static const _typeColors = <String, Color>{
    'substation': AppColors.blue,
    'transformer': AppColors.amber,
    'motor': AppColors.green,
    'layout': Color(0xFF8B5CF6),
    'cable': Color(0xFFEC4899),
    'panel': AppColors.orange,
  };

  static const _typeLabels = <String, String>{
    'substation': 'SLD',
    'transformer': 'XFMR',
    'motor': 'MOTOR',
    'layout': 'LAYOUT',
    'cable': 'CABLE',
    'panel': 'PANEL',
  };

  @override
  Widget build(BuildContext context) {
    final color = _typeColors[d.type] ?? AppColors.t3;
    final label = _typeLabels[d.type] ?? 'DOC';

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.push(
        AppRoutes.drawingViewer(d.id),
        extra: {'fileType': d.type, 'drawingNumber': d.drawingNumber},
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.bg2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(
                width: 72,
                decoration: BoxDecoration(
                  color: AppColors.bg3,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(11),
                    bottomLeft: Radius.circular(11),
                  ),
                  border: Border(
                    right: BorderSide(color: AppColors.border),
                  ),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 36,
                      height: 36,
                      child: CustomPaint(
                        painter: _ThumbPainter(type: d.type, color: color),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      style: TextStyle(
                        color: color,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${d.drawingNumber} · ${d.version}',
                        style: const TextStyle(
                          color: AppColors.t3,
                          fontSize: 9,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        d.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.t1,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        d.locationName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.t3,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${d.pageCount}p · ${_formatSize(d.fileSize)}',
                        style: const TextStyle(
                          color: AppColors.t3,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 10),
                child: Icon(Icons.chevron_right,
                    color: AppColors.t3, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return '—';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
  }
}

class _ThumbPainter extends CustomPainter {
  _ThumbPainter({required this.type, required this.color});
  final String type;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    final faint = Paint()
      ..color = color.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final fill = Paint()..color = color.withValues(alpha: 0.7);

    final s = size.width;
    // Outer frame
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(3, 3, s - 6, s - 6),
        const Radius.circular(3),
      ),
      faint,
    );

    void line(double x1, double y1, double x2, double y2, Paint p) =>
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), p);

    switch (type) {
      case 'substation':
        line(10, 18, 26, 18, stroke);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(13, 14, 10, 8),
            const Radius.circular(1),
          ),
          stroke,
        );
        canvas.drawCircle(const Offset(10, 18), 2, fill);
        canvas.drawCircle(const Offset(26, 18), 2, fill);
        break;
      case 'transformer':
        canvas.drawCircle(const Offset(15, 18), 5, stroke);
        canvas.drawCircle(const Offset(21, 18), 5, stroke);
        line(9, 18, 10, 18, stroke);
        line(26, 18, 27, 18, stroke);
        break;
      case 'motor':
        canvas.drawCircle(const Offset(18, 18), 8, stroke);
        line(10, 18, 7, 18, stroke);
        line(26, 18, 29, 18, stroke);
        // 'M' letter approximated by a v-shape
        line(15, 22, 18, 16, stroke);
        line(18, 16, 21, 22, stroke);
        break;
      case 'layout':
      case 'panel':
      case 'cable':
      default:
        for (final y in const [9.0, 15.0, 21.0, 27.0]) {
          line(6, y, 30, y, faint);
        }
        for (final x in const [9.0, 15.0, 21.0, 27.0]) {
          line(x, 6, x, 30, faint);
        }
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(11, 11, 14, 14),
            const Radius.circular(2),
          ),
          stroke,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _ThumbPainter old) =>
      old.type != type || old.color != color;
}
