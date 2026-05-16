using ServisPilot.Domain.Common;

namespace ServisPilot.Domain.Entities;

public sealed class AppNotification : AuditableEntity
{
    public Guid UserId { get; set; }
    public Guid? WorkOrderId { get; set; }
    public string Type { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string Body { get; set; } = string.Empty;
    public DateTimeOffset? ReadAt { get; set; }
}
