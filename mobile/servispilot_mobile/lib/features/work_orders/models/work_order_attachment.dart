class WorkOrderAttachment {
  const WorkOrderAttachment({
    required this.id,
    required this.workOrderId,
    required this.fileType,
    required this.originalName,
    required this.contentType,
    required this.sizeBytes,
    required this.uploadedByUserId,
    required this.createdAt,
  });

  final String id;
  final String workOrderId;
  final String fileType;
  final String originalName;
  final String contentType;
  final int sizeBytes;
  final String uploadedByUserId;
  final DateTime createdAt;

  factory WorkOrderAttachment.fromJson(Map<String, dynamic> json) {
    return WorkOrderAttachment(
      id: json['id'] as String,
      workOrderId: json['workOrderId'] as String? ?? '',
      fileType: json['fileType'] as String? ?? '',
      originalName: json['originalName'] as String? ?? '',
      contentType: json['contentType'] as String? ?? '',
      sizeBytes: json['sizeBytes'] as int? ?? 0,
      uploadedByUserId: json['uploadedByUserId'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'workOrderId': workOrderId,
      'fileType': fileType,
      'originalName': originalName,
      'contentType': contentType,
      'sizeBytes': sizeBytes,
      'uploadedByUserId': uploadedByUserId,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
