namespace ServisPilot.Application.Notifications;

public interface INotificationService
{
    Task<IReadOnlyCollection<AppNotificationDto>> GetForUserAsync(
        Guid userId,
        bool unreadOnly = false,
        CancellationToken cancellationToken = default);

    Task<int> CountUnreadAsync(Guid userId, CancellationToken cancellationToken = default);

    Task MarkReadAsync(Guid userId, Guid notificationId, CancellationToken cancellationToken = default);

    Task MarkAllReadAsync(Guid userId, CancellationToken cancellationToken = default);

    Task NotifyWorkOrderAssignedAsync(
        Guid assignedUserId,
        Guid workOrderId,
        string workOrderCode,
        string workOrderTitle,
        string customerName,
        string locationText,
        string priority,
        CancellationToken cancellationToken = default);
}
