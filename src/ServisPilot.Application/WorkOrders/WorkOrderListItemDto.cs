namespace ServisPilot.Application.WorkOrders;

public sealed record WorkOrderListItemDto(
    Guid Id,
    string Title,
    string CustomerName,
    string LocationName,
    string Status,
    string Priority,
    string? AssignedTechnicianName,
    DateTimeOffset OpenedAt,
    DateTimeOffset? DueAt);
