namespace ServisPilot.Application.WorkOrders;

public interface IWorkOrderService
{
    Task<IReadOnlyCollection<WorkOrderListItemDto>> GetListAsync(
        string? search,
        string? status,
        string? priority,
        Guid? assignedUserId,
        CancellationToken cancellationToken = default);

    Task<WorkOrderDetailDto?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);

    Task<WorkOrderDetailDto> CreateAsync(
        CreateWorkOrderRequest request,
        Guid openedByUserId,
        CancellationToken cancellationToken = default);

    Task<WorkOrderDetailDto> AssignAsync(
        Guid id,
        AssignWorkOrderRequest request,
        Guid actorUserId,
        CancellationToken cancellationToken = default);

    Task<WorkOrderDetailDto> UpdateStatusAsync(
        Guid id,
        UpdateWorkOrderStatusRequest request,
        Guid actorUserId,
        CancellationToken cancellationToken = default);

    Task<WorkOrderDetailDto> CloseAsync(
        Guid id,
        CloseWorkOrderRequest request,
        Guid actorUserId,
        CancellationToken cancellationToken = default);

    Task<WorkOrderEventDto> AddNoteAsync(
        Guid id,
        AddWorkOrderNoteRequest request,
        Guid actorUserId,
        CancellationToken cancellationToken = default);

    Task DeleteAsync(
        Guid id,
        Guid actorUserId,
        CancellationToken cancellationToken = default);

    Task<IReadOnlyCollection<WorkOrderEventDto>> GetTimelineAsync(
        Guid id,
        CancellationToken cancellationToken = default);
}
