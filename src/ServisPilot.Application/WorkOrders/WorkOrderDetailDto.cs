using ServisPilot.Application.Ai;

namespace ServisPilot.Application.WorkOrders;

public sealed record WorkOrderDetailDto(
    Guid Id,
    Guid CustomerId,
    Guid LocationId,
    Guid? AssetId,
    string Title,
    string Description,
    string CustomerName,
    string LocationName,
    string Status,
    string Priority,
    string Source,
    Guid? AssignedUserId,
    string? AssignedTechnicianName,
    Guid OpenedByUserId,
    DateTimeOffset OpenedAt,
    DateTimeOffset? DueAt,
    DateTimeOffset? ClosedAt,
    AiSummaryDto? AiSummary,
    ServiceReportDto? LatestReport,
    IReadOnlyCollection<WorkOrderEventDto> Events,
    IReadOnlyCollection<ServisPilot.Application.Files.AttachmentDto> Attachments);
