class MaintenanceModel {
  MaintenanceModel({
    required this.id,
    required this.title,
    required this.type,
    required this.status,
    required this.locationId,
    required this.locationName,
    required this.installationId,
    required this.installationName,
    required this.dueDate,
    this.completedDate,
    this.completedByName,
    this.checklist = const [],
    this.notes,
    this.photoUrls = const [],
  });

  final int id;
  final String title;
  final String type;
  final String status; // UPCOMING / DUE / OVERDUE / COMPLETED
  final int locationId;
  final String locationName;
  final int installationId;
  final String installationName;
  final DateTime dueDate;
  final DateTime? completedDate;
  final String? completedByName;
  final List<String> checklist;
  final String? notes;
  final List<String> photoUrls;

  int get daysOverdue {
    final now = DateTime.now();
    if (status == 'COMPLETED') return 0;
    final diff = now.difference(dueDate).inDays;
    return diff > 0 ? diff : 0;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'type': type,
    'status': status,
    'locationId': locationId,
    'location': {'name': locationName},
    'installationId': installationId,
    'installation': {'name': installationName},
    'dueDate': dueDate.toIso8601String(),
    'completedDate': completedDate?.toIso8601String(),
    'completedBy': completedByName != null ? {'name': completedByName} : null,
    'checklist': checklist,
    'notes': notes,
    'photoUrls': photoUrls,
  };

  factory MaintenanceModel.fromJson(Map<String, dynamic> j) {
    final loc = j['location'] as Map<String, dynamic>?;
    final inst = j['installation'] as Map<String, dynamic>?;
    final completedBy = j['completedBy'] as Map<String, dynamic>?;
    return MaintenanceModel(
      id: (j['id'] as num).toInt(),
      title: j['title'] as String? ?? '',
      type: j['type'] as String? ?? 'MONTHLY',
      status: j['status'] as String? ?? 'UPCOMING',
      locationId: (j['locationId'] as num?)?.toInt() ?? 0,
      locationName: loc?['name'] as String? ?? '',
      installationId: (j['installationId'] as num?)?.toInt() ?? 0,
      installationName: inst?['name'] as String? ?? '',
      dueDate:
          DateTime.tryParse(j['dueDate'] as String? ?? '') ?? DateTime.now(),
      completedDate: j['completedDate'] != null
          ? DateTime.tryParse(j['completedDate'] as String)
          : null,
      completedByName: completedBy?['name'] as String?,
      checklist:
          (j['checklist'] as List?)?.map((e) => e.toString()).toList() ??
              const [],
      notes: j['notes'] as String?,
      photoUrls:
          (j['photoUrls'] as List?)?.map((e) => e.toString()).toList() ??
              const [],
    );
  }
}
