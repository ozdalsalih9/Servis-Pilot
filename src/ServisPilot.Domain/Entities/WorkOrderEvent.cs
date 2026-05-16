using ServisPilot.Domain.Common;
using ServisPilot.Domain.Enums;

namespace ServisPilot.Domain.Entities;

public sealed class WorkOrderEvent : AuditableEntity
{
    public Guid WorkOrderId { get; set; }
    public WorkOrderEventType EventType { get; set; }
    public Guid? ActorUserId { get; set; }
    public string Note { get; set; } = string.Empty;
}
