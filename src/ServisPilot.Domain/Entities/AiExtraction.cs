using ServisPilot.Domain.Common;

namespace ServisPilot.Domain.Entities;

public sealed class AiExtraction : AuditableEntity
{
    public Guid WorkOrderId { get; set; }
    public Guid? SourceTranscriptId { get; set; }
    public string ExtractedIssueType { get; set; } = string.Empty;
    public string ExtractedPriority { get; set; } = string.Empty;
    public string ExtractedLocationText { get; set; } = string.Empty;
    public string ExtractedAssetText { get; set; } = string.Empty;
    public string? ExtractedSerialNumber { get; set; }
    public string ExtractedRequiredParts { get; set; } = string.Empty;
    public string ExtractedFollowUpActions { get; set; } = string.Empty;
    public string SummaryText { get; set; } = string.Empty;
    public string RawJson { get; set; } = "{}";
}
