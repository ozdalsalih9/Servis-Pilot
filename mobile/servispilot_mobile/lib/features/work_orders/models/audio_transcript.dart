class AudioTranscript {
  const AudioTranscript({
    required this.id,
    required this.workOrderId,
    required this.mediaFileId,
    required this.transcriptText,
    required this.language,
    required this.status,
    required this.errorMessage,
    required this.confidence,
    required this.createdByUserId,
    required this.createdAt,
  });

  final String id;
  final String workOrderId;
  final String mediaFileId;
  final String transcriptText;
  final String language;
  final String status;
  final String? errorMessage;
  final double? confidence;
  final String createdByUserId;
  final DateTime createdAt;

  factory AudioTranscript.fromJson(Map<String, dynamic> json) {
    final rawConfidence = json['confidence'];
    return AudioTranscript(
      id: json['id'] as String,
      workOrderId: json['workOrderId'] as String? ?? '',
      mediaFileId: json['mediaFileId'] as String? ?? '',
      transcriptText: json['transcriptText'] as String? ?? '',
      language: json['language'] as String? ?? 'tr',
      status: json['status'] as String? ?? 'provider_unavailable',
      errorMessage: json['errorMessage'] as String?,
      confidence: rawConfidence is num ? rawConfidence.toDouble() : null,
      createdByUserId: json['createdByUserId'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
