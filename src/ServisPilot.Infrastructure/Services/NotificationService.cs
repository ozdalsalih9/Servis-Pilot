using Microsoft.EntityFrameworkCore;
using ServisPilot.Application.Notifications;
using ServisPilot.Domain.Entities;
using ServisPilot.Infrastructure.Persistence;

namespace ServisPilot.Infrastructure.Services;

internal sealed class NotificationService : INotificationService
{
    private readonly ApplicationDbContext _dbContext;

    public NotificationService(ApplicationDbContext dbContext)
    {
        _dbContext = dbContext;
    }

    public async Task<IReadOnlyCollection<AppNotificationDto>> GetForUserAsync(
        Guid userId,
        bool unreadOnly = false,
        CancellationToken cancellationToken = default)
    {
        var query = _dbContext.AppNotifications.AsNoTracking()
            .Where(x => x.UserId == userId);

        if (unreadOnly)
        {
            query = query.Where(x => x.ReadAt == null);
        }

        return await query
            .OrderByDescending(x => x.CreatedAt)
            .Take(50)
            .Select(x => new AppNotificationDto(
                x.Id,
                x.UserId,
                x.WorkOrderId,
                x.Type,
                x.Title,
                x.Body,
                x.ReadAt != null,
                x.CreatedAt,
                x.ReadAt))
            .ToArrayAsync(cancellationToken);
    }

    public Task<int> CountUnreadAsync(Guid userId, CancellationToken cancellationToken = default)
    {
        return _dbContext.AppNotifications
            .CountAsync(x => x.UserId == userId && x.ReadAt == null, cancellationToken);
    }

    public async Task MarkReadAsync(Guid userId, Guid notificationId, CancellationToken cancellationToken = default)
    {
        var notification = await _dbContext.AppNotifications.SingleOrDefaultAsync(
            x => x.Id == notificationId && x.UserId == userId,
            cancellationToken)
            ?? throw new KeyNotFoundException("Notification not found.");

        notification.ReadAt ??= DateTimeOffset.UtcNow;
        await _dbContext.SaveChangesAsync(cancellationToken);
    }

    public async Task MarkAllReadAsync(Guid userId, CancellationToken cancellationToken = default)
    {
        var notifications = await _dbContext.AppNotifications
            .Where(x => x.UserId == userId && x.ReadAt == null)
            .ToArrayAsync(cancellationToken);

        var now = DateTimeOffset.UtcNow;
        foreach (var notification in notifications)
        {
            notification.ReadAt = now;
        }

        await _dbContext.SaveChangesAsync(cancellationToken);
    }

    public async Task NotifyWorkOrderAssignedAsync(
        Guid assignedUserId,
        Guid workOrderId,
        string workOrderCode,
        string workOrderTitle,
        string customerName,
        string locationText,
        string priority,
        CancellationToken cancellationToken = default)
    {
        var notification = new AppNotification
        {
            UserId = assignedUserId,
            WorkOrderId = workOrderId,
            Type = "work_order_assigned",
            Title = "Yeni is emri atandi",
            Body = $"{workOrderCode} - {workOrderTitle} | {customerName}, {locationText} | Oncelik: {priority}"
        };

        await _dbContext.AppNotifications.AddAsync(notification, cancellationToken);
    }
}
