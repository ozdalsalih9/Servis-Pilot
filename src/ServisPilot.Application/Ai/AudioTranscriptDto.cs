namespace ServisPilot.Application.Ai;

public sealed record AudioTranscriptDto(
    Guid Id,
    Guid WorkOrderId,
    Guid MediaFileId,
    string TranscriptText,
    string Language,
    string Status,
    string? ErrorMessage,
    decimal? Confidence,
    Guid CreatedByUserId,
    DateTimeOffset CreatedAt);
