class ComplaintModel {
  ComplaintModel({
    required this.id,
    required this.complaintNumber,
    required this.title,
    required this.description,
    required this.priority,
    required this.status,
    required this.locationId,
    required this.locationName,
    required this.installationTypeId,
    required this.installationTypeName,
    required this.raisedById,
    required this.raisedByName,
    this.installationId,
    this.installationName,
    this.safetyConcern = false,
    this.safetyDescription,
    this.estimatedDowntime,
    this.assignedToId,
    this.assignedToName,
    required this.slaDeadline,
    this.isSlaBreached = false,
    this.attachments = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String complaintNumber;
  final String title;
  final String description;
  final String priority;
  final String status;
  final int locationId;
  final String locationName;
  final int installationTypeId;
  final String installationTypeName;
  final int? installationId;
  final String? installationName;
  final bool safetyConcern;
  final String? safetyDescription;
  final String? estimatedDowntime;
  final int raisedById;
  final String raisedByName;
  final int? assignedToId;
  final String? assignedToName;
  final DateTime slaDeadline;
  final bool isSlaBreached;
  final List<AttachmentModel> attachments;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Serialise back to JSON so it can be stored in LocalCache.
  Map<String, dynamic> toJson() => {
    'id': id,
    'complaintNumber': complaintNumber,
    'title': title,
    'description': description,
    'priority': priority,
    'status': status,
    'locationId': locationId,
    'location': {'name': locationName},
    'installationTypeId': installationTypeId,
    'installationType': {'name': installationTypeName},
    'installationId': installationId,
    'installation': installationName != null ? {'name': installationName} : null,
    'safetyConcern': safetyConcern,
    'safetyDescription': safetyDescription,
    'estimatedDowntime': estimatedDowntime,
    'raisedById': raisedById,
    'raisedBy': {'name': raisedByName},
    'assignedToId': assignedToId,
    'assignedTo': assignedToName != null ? {'name': assignedToName} : null,
    'slaDeadline': slaDeadline.toIso8601String(),
    'isSlaBreached': isSlaBreached,
    'attachments': attachments.map((a) => a.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory ComplaintModel.fromJson(Map<String, dynamic> j) {
    Map<String, dynamic>? loc = j['location'] as Map<String, dynamic>?;
    Map<String, dynamic>? type = j['installationType'] as Map<String, dynamic>?;
    Map<String, dynamic>? inst = j['installation'] as Map<String, dynamic>?;
    Map<String, dynamic>? raised = j['raisedBy'] as Map<String, dynamic>?;
    Map<String, dynamic>? assigned = j['assignedTo'] as Map<String, dynamic>?;
    final attachments = (j['attachments'] as List?)
            ?.map((e) => AttachmentModel.fromJson(e as Map<String, dynamic>))
            .toList() ??
        const <AttachmentModel>[];
    return ComplaintModel(
      id: (j['id'] as num).toInt(),
      complaintNumber: j['complaintNumber'] as String? ?? '',
      title: j['title'] as String? ?? '',
      description: j['description'] as String? ?? '',
      priority: j['priority'] as String? ?? 'MEDIUM',
      status: j['status'] as String? ?? 'OPEN',
      locationId: (j['locationId'] as num?)?.toInt() ?? 0,
      locationName: loc?['name'] as String? ?? '',
      installationTypeId: (j['installationTypeId'] as num?)?.toInt() ?? 0,
      installationTypeName: type?['name'] as String? ?? '',
      installationId: (j['installationId'] as num?)?.toInt(),
      installationName: inst?['name'] as String?,
      safetyConcern: j['safetyConcern'] as bool? ?? false,
      safetyDescription: j['safetyDescription'] as String?,
      estimatedDowntime: j['estimatedDowntime'] as String?,
      raisedById: (j['raisedById'] as num?)?.toInt() ?? 0,
      raisedByName: raised?['name'] as String? ?? '',
      assignedToId: (j['assignedToId'] as num?)?.toInt(),
      assignedToName: assigned?['name'] as String?,
      slaDeadline:
          DateTime.tryParse(j['slaDeadline'] as String? ?? '') ?? DateTime.now(),
      isSlaBreached: j['isSlaBreached'] as bool? ?? false,
      attachments: attachments,
      createdAt:
          DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
      updatedAt:
          DateTime.tryParse(j['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

class AttachmentModel {
  AttachmentModel({
    required this.id,
    required this.fileUrl,
    required this.fileName,
    required this.fileType,
    required this.fileSize,
  });
  final int id;
  final String fileUrl;
  final String fileName;
  final String fileType;
  final int fileSize;

  Map<String, dynamic> toJson() => {
    'id': id, 'fileUrl': fileUrl, 'fileName': fileName,
    'fileType': fileType, 'fileSize': fileSize,
  };

  factory AttachmentModel.fromJson(Map<String, dynamic> j) => AttachmentModel(
        id: (j['id'] as num).toInt(),
        fileUrl: j['fileUrl'] as String? ?? '',
        fileName: j['fileName'] as String? ?? '',
        fileType: j['fileType'] as String? ?? '',
        fileSize: (j['fileSize'] as num?)?.toInt() ?? 0,
      );
}
