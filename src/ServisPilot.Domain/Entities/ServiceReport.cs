using ServisPilot.Domain.Common;

namespace ServisPilot.Domain.Entities;

public sealed class ServiceReport : AuditableEntity
{
    public Guid WorkOrderId { get; set; }
    public Guid? SourceExtractionId { get; set; }
    public string ReportText { get; set; } = string.Empty;
    public string? PdfUrl { get; set; }
    public string Status { get; set; } = "draft";
    public Guid GeneratedByUserId { get; set; }
    public Guid? ApprovedByUserId { get; set; }
    public DateTimeOffset? ApprovedAt { get; set; }
}
