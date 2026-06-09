class DrawingModel {
  DrawingModel({
    required this.id,
    required this.title,
    required this.drawingNumber,
    required this.type,
    required this.locationId,
    required this.locationName,
    this.installationId,
    this.installationName,
    required this.fileSize,
    this.pageCount = 1,
    required this.version,
    required this.updatedAt,
  });

  final int id;
  final String title;
  final String drawingNumber;
  final String type;
  final int locationId;
  final String locationName;
  final int? installationId;
  final String? installationName;
  final int fileSize;
  final int pageCount;
  final String version;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'drawingNumber': drawingNumber,
    'type': type,
    'locationId': locationId,
    'location': {'name': locationName},
    'installationId': installationId,
    'installation': installationName != null ? {'name': installationName} : null,
    'fileSize': fileSize,
    'pageCount': pageCount,
    'currentVersion': version,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory DrawingModel.fromJson(Map<String, dynamic> j) {
    final loc = j['location'] as Map<String, dynamic>?;
    final inst = j['installation'] as Map<String, dynamic>?;
    return DrawingModel(
      id: (j['id'] as num).toInt(),
      title: j['title'] as String? ?? '',
      drawingNumber: j['drawingNumber'] as String? ?? '',
      type: j['type'] as String? ?? '',
      locationId: (j['locationId'] as num?)?.toInt() ?? 0,
      locationName: loc?['name'] as String? ?? '',
      installationId: (j['installationId'] as num?)?.toInt(),
      installationName: inst?['name'] as String?,
      fileSize: (j['fileSize'] as num?)?.toInt() ?? 0,
      pageCount: (j['pageCount'] as num?)?.toInt() ?? 1,
      version: j['currentVersion'] as String? ?? j['version'] as String? ?? 'v1.0',
      updatedAt:
          DateTime.tryParse(j['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
