class WorkOrder {
  final int id;
  final String workOrderNumber;
  final String title;
  final String description;
  final String status;
  final String priority;
  final Map<String, dynamic>? location;
  final Map<String, dynamic>? assignedTo;
  final Map<String, dynamic>? createdBy;
  final DateTime? dueDate;
  final DateTime? completedDate;
  final String? notes;
  final DateTime createdAt;

  WorkOrder({
    required this.id,
    required this.workOrderNumber,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    this.location,
    this.assignedTo,
    this.createdBy,
    this.dueDate,
    this.completedDate,
    this.notes,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'workOrderNumber': workOrderNumber,
        'title': title,
        'description': description,
        'status': status,
        'priority': priority,
        'location': location,
        'assignedTo': assignedTo,
        'createdBy': createdBy,
        'dueDate': dueDate?.toIso8601String(),
        'completedDate': completedDate?.toIso8601String(),
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
      };

  factory WorkOrder.fromJson(Map<String, dynamic> json) => WorkOrder(
        id: json['id'] as int,
        workOrderNumber: json['workOrderNumber'] as String? ?? '',
        title: json['title'] as String? ?? '',
        description: json['description'] as String? ?? '',
        status: json['status'] as String? ?? 'OPEN',
        priority: json['priority'] as String? ?? 'MEDIUM',
        location: json['location'] as Map<String, dynamic>?,
        assignedTo: json['assignedTo'] as Map<String, dynamic>?,
        createdBy: json['createdBy'] as Map<String, dynamic>?,
        dueDate: json['dueDate'] != null ? DateTime.parse(json['dueDate'] as String) : null,
        completedDate: json['completedDate'] != null ? DateTime.parse(json['completedDate'] as String) : null,
        notes: json['notes'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
