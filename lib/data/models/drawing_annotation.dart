import 'dart:ui';

/// A single freehand markup stroke on a drawing page, persisted server-side so
/// it is shared across users and devices.
///
/// [points] are normalised to 0..1 relative to the rendered page box, so a
/// stroke drawn on one device lines up on another regardless of screen size.
class DrawingAnnotation {
  DrawingAnnotation({
    required this.id,
    required this.drawingId,
    required this.page,
    required this.color,
    required this.width,
    required this.points,
    this.authorName,
    this.createdById,
  });

  final int id;
  final int drawingId;
  final int page;
  final String color; // '#RRGGBB'
  final double width;
  final List<Offset> points; // normalised 0..1
  final String? authorName;
  final int? createdById;

  factory DrawingAnnotation.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final rawPoints = (data['points'] as List?) ?? const [];
    final pts = <Offset>[];
    for (final p in rawPoints) {
      if (p is List && p.length >= 2) {
        pts.add(Offset(
          (p[0] as num).toDouble(),
          (p[1] as num).toDouble(),
        ));
      }
    }
    return DrawingAnnotation(
      id: (json['id'] as num).toInt(),
      drawingId: (json['drawingId'] as num?)?.toInt() ?? 0,
      page: (json['page'] as num?)?.toInt() ?? 0,
      color: (data['color'] as String?) ?? '#D62828',
      width: (data['width'] as num?)?.toDouble() ?? 3.0,
      points: pts,
      authorName: json['createdByName'] as String?,
      createdById: (json['createdById'] as num?)?.toInt(),
    );
  }
}
