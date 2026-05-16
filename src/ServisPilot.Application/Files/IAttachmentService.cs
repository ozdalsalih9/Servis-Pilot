namespace ServisPilot.Application.Files;

public interface IAttachmentService
{
    Task<AttachmentDto> UploadAsync(
        Guid workOrderId,
        Stream stream,
        string originalFileName,
        string contentType,
        long sizeBytes,
        Guid actorUserId,
        CancellationToken cancellationToken = default);

    Task<AttachmentContentDto?> GetContentAsync(Guid attachmentId, CancellationToken cancellationToken = default);
}
