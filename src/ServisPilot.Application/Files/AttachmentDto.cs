namespace ServisPilot.Application.Files;

public sealed record AttachmentDto(
    Guid Id,
    Guid WorkOrderId,
    string FileType,
    string OriginalName,
    string ContentType,
    long SizeBytes,
    Guid UploadedByUserId,
    DateTimeOffset CreatedAt);
