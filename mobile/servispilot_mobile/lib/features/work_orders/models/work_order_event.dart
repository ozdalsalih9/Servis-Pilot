class WorkOrderEvent {
  const WorkOrderEvent({
    required this.id,
    required this.eventType,
    required this.actorUserId,
    required this.actorName,
    required this.note,
    required this.createdAt,
  });

  final String id;
  final String eventType;
  final String? actorUserId;
  final String? actorName;
  final String note;
  final DateTime createdAt;

  factory WorkOrderEvent.fromJson(Map<String, dynamic> json) {
    return WorkOrderEvent(
      id: json['id'] as String,
      eventType: json['eventType'] as String? ?? '',
      actorUserId: json['actorUserId'] as String?,
      actorName: json['actorName'] as String?,
      note: json['note'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'eventType': eventType,
      'actorUserId': actorUserId,
      'actorName': actorName,
      'note': note,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
