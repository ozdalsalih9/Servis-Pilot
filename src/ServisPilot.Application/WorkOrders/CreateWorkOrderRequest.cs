namespace ServisPilot.Application.WorkOrders;

public sealed record CreateWorkOrderRequest(
    Guid CustomerId,
    Guid LocationId,
    Guid? AssetId,
    string Title,
    string Description,
    string Priority,
    DateTimeOffset? DueAt);
