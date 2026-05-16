namespace ServisPilot.Application.Notifications;

public sealed record AppNotificationDto(
    Guid Id,
    Guid UserId,
    Guid? WorkOrderId,
    string Type,
    string Title,
    string Body,
    bool IsRead,
    DateTimeOffset CreatedAt,
    DateTimeOffset? ReadAt);
