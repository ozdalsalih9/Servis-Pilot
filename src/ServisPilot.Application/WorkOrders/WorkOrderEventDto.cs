namespace ServisPilot.Application.WorkOrders;

public sealed record WorkOrderEventDto(
    Guid Id,
    string EventType,
    Guid? ActorUserId,
    string? ActorName,
    string Note,
    DateTimeOffset CreatedAt);
