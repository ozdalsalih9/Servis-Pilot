using ServisPilot.Domain.Common;

namespace ServisPilot.Domain.Entities;

public sealed class WorkOrderNote : AuditableEntity
{
    public Guid WorkOrderId { get; set; }
    public Guid CreatedByUserId { get; set; }
    public string Note { get; set; } = string.Empty;
}
