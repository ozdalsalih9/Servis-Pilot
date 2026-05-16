using ServisPilot.Domain.Common;
using ServisPilot.Domain.Enums;

namespace ServisPilot.Domain.Entities;

public sealed class WorkOrder : AuditableEntity
{
    public string Code { get; set; } = string.Empty;
    public Guid CustomerId { get; set; }
    public Guid LocationId { get; set; }
    public Guid? AssetId { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public string CustomerName { get; set; } = string.Empty;
    public string? CustomerPhone { get; set; }
    public string LocationText { get; set; } = string.Empty;
    public string? AssetName { get; set; }
    public string? SerialNumber { get; set; }
    public WorkOrderStatus Status { get; set; } = WorkOrderStatus.Open;
    public WorkOrderPriority Priority { get; set; } = WorkOrderPriority.Medium;
    public WorkOrderSource Source { get; set; } = WorkOrderSource.Mobile;
    public Guid? AssignedUserId { get; set; }
    public Guid OpenedByUserId { get; set; }
    public Guid CreatedByUserId { get; set; }
    public string? AiSummary { get; set; }
    public string? AiExtractedJson { get; set; }
    public DateTimeOffset OpenedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset? DueAt { get; set; }
    public DateTimeOffset? ClosedAt { get; set; }
}
