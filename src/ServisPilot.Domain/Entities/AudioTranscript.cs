using ServisPilot.Domain.Common;

namespace ServisPilot.Domain.Entities;

public sealed class AudioTranscript : AuditableEntity
{
    public Guid WorkOrderId { get; set; }
    public Guid MediaFileId { get; set; }
    public string TranscriptText { get; set; } = string.Empty;
    public string Language { get; set; } = "tr";
    public string Status { get; set; } = "provider_unavailable";
    public string? ErrorMessage { get; set; }
    public decimal? Confidence { get; set; }
    public Guid CreatedByUserId { get; set; }
}
