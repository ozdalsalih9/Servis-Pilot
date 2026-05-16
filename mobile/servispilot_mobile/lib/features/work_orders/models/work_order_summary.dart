class WorkOrderSummary {
  const WorkOrderSummary({
    required this.id,
    required this.title,
    required this.customerName,
    required this.locationName,
    required this.status,
    required this.priority,
    required this.assignedTechnicianName,
    required this.openedAt,
    required this.dueAt,
  });

  final String id;
  final String title;
  final String customerName;
  final String locationName;
  final String status;
  final String priority;
  final String? assignedTechnicianName;
  final DateTime openedAt;
  final DateTime? dueAt;

  factory WorkOrderSummary.fromJson(Map<String, dynamic> json) {
    return WorkOrderSummary(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      customerName: json['customerName'] as String? ?? '',
      locationName: json['locationName'] as String? ?? '',
      status: json['status'] as String? ?? '',
      priority: json['priority'] as String? ?? '',
      assignedTechnicianName: json['assignedTechnicianName'] as String?,
      openedAt: DateTime.parse(json['openedAt'] as String),
      dueAt: json['dueAt'] == null
          ? null
          : DateTime.parse(json['dueAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'customerName': customerName,
      'locationName': locationName,
      'status': status,
      'priority': priority,
      'assignedTechnicianName': assignedTechnicianName,
      'openedAt': openedAt.toIso8601String(),
      'dueAt': dueAt?.toIso8601String(),
    };
  }
}
