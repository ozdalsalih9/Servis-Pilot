class AiSummary {
  const AiSummary({
    required this.issueType,
    required this.priority,
    required this.assetText,
    required this.summaryText,
    required this.requiredParts,
    required this.followUpActions,
  });

  final String issueType;
  final String priority;
  final String assetText;
  final String summaryText;
  final String requiredParts;
  final String followUpActions;

  factory AiSummary.fromJson(Map<String, dynamic> json) {
    return AiSummary(
      issueType: json['issueType'] as String? ?? '',
      priority: json['priority'] as String? ?? '',
      assetText: json['assetText'] as String? ?? '',
      summaryText: json['summaryText'] as String? ?? '',
      requiredParts: json['requiredParts'] as String? ?? '',
      followUpActions: json['followUpActions'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'issueType': issueType,
      'priority': priority,
      'assetText': assetText,
      'summaryText': summaryText,
      'requiredParts': requiredParts,
      'followUpActions': followUpActions,
    };
  }
}
