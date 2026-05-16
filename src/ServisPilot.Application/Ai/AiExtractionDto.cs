namespace ServisPilot.Application.Ai;

public sealed record AiExtractionDto(
    Guid Id,
    Guid WorkOrderId,
    Guid? SourceTranscriptId,
    string IssueType,
    string Priority,
    string LocationText,
    string AssetText,
    string? SerialNumber,
    string RequiredParts,
    string FollowUpActions,
    string SummaryText,
    string RawJson,
    DateTimeOffset CreatedAt);
