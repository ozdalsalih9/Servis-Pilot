import 'package:servispilot_mobile/features/work_orders/models/ai_summary.dart';
import 'package:servispilot_mobile/features/work_orders/models/service_report.dart';
import 'package:servispilot_mobile/features/work_orders/models/work_order_attachment.dart';
import 'package:servispilot_mobile/features/work_orders/models/work_order_event.dart';

class WorkOrderDetail {
  const WorkOrderDetail({
    required this.id,
    required this.customerId,
    required this.locationId,
    required this.assetId,
    required this.title,
    required this.description,
    required this.customerName,
    required this.locationName,
    required this.status,
    required this.priority,
    required this.source,
    required this.assignedUserId,
    required this.assignedTechnicianName,
    required this.openedByUserId,
    required this.openedAt,
    required this.dueAt,
    required this.closedAt,
    required this.aiSummary,
    required this.latestReport,
    required this.events,
    required this.attachments,
  });

  final String id;
  final String customerId;
  final String locationId;
  final String? assetId;
  final String title;
  final String description;
  final String customerName;
  final String locationName;
  final String status;
  final String priority;
  final String source;
  final String? assignedUserId;
  final String? assignedTechnicianName;
  final String openedByUserId;
  final DateTime openedAt;
  final DateTime? dueAt;
  final DateTime? closedAt;
  final AiSummary? aiSummary;
  final ServiceReport? latestReport;
  final List<WorkOrderEvent> events;
  final List<WorkOrderAttachment> attachments;

  factory WorkOrderDetail.fromJson(Map<String, dynamic> json) {
    final rawEvents = json['events'] as List<dynamic>? ?? const [];
    final rawAttachments = json['attachments'] as List<dynamic>? ?? const [];

    return WorkOrderDetail(
      id: json['id'] as String,
      customerId: json['customerId'] as String? ?? '',
      locationId: json['locationId'] as String? ?? '',
      assetId: json['assetId'] as String?,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      customerName: json['customerName'] as String? ?? '',
      locationName: json['locationName'] as String? ?? '',
      status: json['status'] as String? ?? '',
      priority: json['priority'] as String? ?? '',
      source: json['source'] as String? ?? '',
      assignedUserId: json['assignedUserId'] as String?,
      assignedTechnicianName: json['assignedTechnicianName'] as String?,
      openedByUserId: json['openedByUserId'] as String? ?? '',
      openedAt: DateTime.parse(json['openedAt'] as String),
      dueAt: json['dueAt'] == null
          ? null
          : DateTime.parse(json['dueAt'] as String),
      closedAt: json['closedAt'] == null
          ? null
          : DateTime.parse(json['closedAt'] as String),
      aiSummary: json['aiSummary'] == null
          ? null
          : AiSummary.fromJson(json['aiSummary'] as Map<String, dynamic>),
      latestReport: json['latestReport'] == null
          ? null
          : ServiceReport.fromJson(
              json['latestReport'] as Map<String, dynamic>,
            ),
      events: rawEvents
          .map(
              (event) => WorkOrderEvent.fromJson(event as Map<String, dynamic>))
          .toList(),
      attachments: rawAttachments
          .map(
            (attachment) => WorkOrderAttachment.fromJson(
              attachment as Map<String, dynamic>,
            ),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customerId': customerId,
      'locationId': locationId,
      'assetId': assetId,
      'title': title,
      'description': description,
      'customerName': customerName,
      'locationName': locationName,
      'status': status,
      'priority': priority,
      'source': source,
      'assignedUserId': assignedUserId,
      'assignedTechnicianName': assignedTechnicianName,
      'openedByUserId': openedByUserId,
      'openedAt': openedAt.toIso8601String(),
      'dueAt': dueAt?.toIso8601String(),
      'closedAt': closedAt?.toIso8601String(),
      'aiSummary': aiSummary?.toJson(),
      'latestReport': latestReport?.toJson(),
      'events': events.map((event) => event.toJson()).toList(),
      'attachments':
          attachments.map((attachment) => attachment.toJson()).toList(),
    };
  }
}
