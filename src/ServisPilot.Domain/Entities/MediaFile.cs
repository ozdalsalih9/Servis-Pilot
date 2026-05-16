using ServisPilot.Domain.Common;
using ServisPilot.Domain.Enums;

namespace ServisPilot.Domain.Entities;

public sealed class MediaFile : AuditableEntity
{
    public Guid WorkOrderId { get; set; }
    public MediaFileType FileType { get; set; }
    public string StoragePath { get; set; } = string.Empty;
    public string StoredFileName { get; set; } = string.Empty;
    public string OriginalName { get; set; } = string.Empty;
    public string ContentType { get; set; } = string.Empty;
    public long SizeBytes { get; set; }
    public Guid UploadedByUserId { get; set; }
}
