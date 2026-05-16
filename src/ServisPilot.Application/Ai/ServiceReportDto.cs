namespace ServisPilot.Application.Ai;

public sealed record ServiceReportDto(
    Guid Id,
    Guid WorkOrderId,
    Guid? SourceExtractionId,
    string ReportText,
    string Status,
    Guid GeneratedByUserId,
    Guid? ApprovedByUserId,
    DateTimeOffset? ApprovedAt,
    DateTimeOffset CreatedAt,
    DateTimeOffset UpdatedAt);
