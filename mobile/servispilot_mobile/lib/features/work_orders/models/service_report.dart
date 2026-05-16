class ServiceReport {
  const ServiceReport({
    required this.id,
    required this.workOrderId,
    required this.sourceExtractionId,
    required this.reportText,
    required this.status,
    required this.generatedByUserId,
    required this.approvedByUserId,
    required this.approvedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String workOrderId;
  final String? sourceExtractionId;
  final String reportText;
  final String status;
  final String generatedByUserId;
  final String? approvedByUserId;
  final DateTime? approvedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isApproved => status == 'approved';

  factory ServiceReport.fromJson(Map<String, dynamic> json) {
    return ServiceReport(
      id: json['id'] as String,
      workOrderId: json['workOrderId'] as String? ?? '',
      sourceExtractionId: json['sourceExtractionId'] as String?,
      reportText: json['reportText'] as String? ?? '',
      status: json['status'] as String? ?? 'draft',
      generatedByUserId: json['generatedByUserId'] as String? ?? '',
      approvedByUserId: json['approvedByUserId'] as String?,
      approvedAt: json['approvedAt'] == null
          ? null
          : DateTime.parse(json['approvedAt'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'workOrderId': workOrderId,
      'sourceExtractionId': sourceExtractionId,
      'reportText': reportText,
      'status': status,
      'generatedByUserId': generatedByUserId,
      'approvedByUserId': approvedByUserId,
      'approvedAt': approvedAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
