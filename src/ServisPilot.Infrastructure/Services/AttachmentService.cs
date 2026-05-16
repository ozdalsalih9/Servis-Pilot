using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using ServisPilot.Application.Audit;
using ServisPilot.Application.Files;
using ServisPilot.Domain.Entities;
using ServisPilot.Domain.Enums;
using ServisPilot.Infrastructure.Persistence;
using ServisPilot.Infrastructure.Storage;

namespace ServisPilot.Infrastructure.Services;

internal sealed class AttachmentService : IAttachmentService
{
    private readonly ApplicationDbContext _dbContext;
    private readonly IFileStorageService _fileStorageService;
    private readonly IAuditService _auditService;
    private readonly FileStorageOptions _options;

    public AttachmentService(
        ApplicationDbContext dbContext,
        IFileStorageService fileStorageService,
        IAuditService auditService,
        IOptions<FileStorageOptions> options)
    {
        _dbContext = dbContext;
        _fileStorageService = fileStorageService;
        _auditService = auditService;
        _options = options.Value;
    }

    public async Task<AttachmentDto> UploadAsync(
        Guid workOrderId,
        Stream stream,
        string originalFileName,
        string contentType,
        long sizeBytes,
        Guid actorUserId,
        CancellationToken cancellationToken = default)
    {
        if (sizeBytes <= 0)
        {
            throw new InvalidOperationException("Attachment cannot be empty.");
        }

        if (sizeBytes > _options.MaxFileSizeBytes)
        {
            throw new InvalidOperationException("Attachment exceeds max file size.");
        }

        if (!_options.AllowedMimeTypes.Contains(contentType, StringComparer.OrdinalIgnoreCase))
        {
            throw new InvalidOperationException("Attachment MIME type is not allowed.");
        }

        var workOrder = await _dbContext.WorkOrders.SingleOrDefaultAsync(x => x.Id == workOrderId, cancellationToken)
            ?? throw new KeyNotFoundException("Work order not found.");

        var safeOriginalFileName = Path.GetFileName(originalFileName);
        if (string.IsNullOrWhiteSpace(safeOriginalFileName))
        {
            throw new InvalidOperationException("Attachment file name is invalid.");
        }

        var saveResult = await _fileStorageService.SaveAsync(stream, safeOriginalFileName, cancellationToken);
        var mediaFile = new MediaFile
        {
            WorkOrderId = workOrder.Id,
            FileType = ResolveFileType(contentType),
            StoragePath = saveResult.RelativePath,
            StoredFileName = saveResult.StoredFileName,
            OriginalName = safeOriginalFileName,
            ContentType = contentType,
            SizeBytes = sizeBytes,
            UploadedByUserId = actorUserId
        };

        await _dbContext.MediaFiles.AddAsync(mediaFile, cancellationToken);
        await _dbContext.WorkOrderEvents.AddAsync(new WorkOrderEvent
        {
            WorkOrderId = workOrder.Id,
            EventType = WorkOrderEventType.AttachmentAdded,
            ActorUserId = actorUserId,
            Note = $"{safeOriginalFileName} eklendi."
        }, cancellationToken);

        await _dbContext.SaveChangesAsync(cancellationToken);

        await _auditService.WriteAsync(
            actorUserId,
            "workorder.attachment.added",
            nameof(WorkOrder),
            workOrder.Id.ToString(),
            safeOriginalFileName,
            null,
            cancellationToken);

        return new AttachmentDto(
            mediaFile.Id,
            mediaFile.WorkOrderId,
            ToApiString(mediaFile.FileType),
            mediaFile.OriginalName,
            mediaFile.ContentType,
            mediaFile.SizeBytes,
            mediaFile.UploadedByUserId,
            mediaFile.CreatedAt);
    }

    public async Task<AttachmentContentDto?> GetContentAsync(Guid attachmentId, CancellationToken cancellationToken = default)
    {
        var mediaFile = await _dbContext.MediaFiles.AsNoTracking()
            .SingleOrDefaultAsync(x => x.Id == attachmentId, cancellationToken);

        if (mediaFile is null)
        {
            return null;
        }

        var file = await _fileStorageService.OpenReadAsync(mediaFile.StoragePath, cancellationToken);
        return new AttachmentContentDto(
            mediaFile.Id,
            mediaFile.OriginalName,
            mediaFile.ContentType,
            file.Stream,
            mediaFile.SizeBytes);
    }

    private static MediaFileType ResolveFileType(string contentType)
    {
        if (contentType.StartsWith("image/", StringComparison.OrdinalIgnoreCase))
        {
            return MediaFileType.Image;
        }

        if (contentType.StartsWith("audio/", StringComparison.OrdinalIgnoreCase))
        {
            return MediaFileType.Audio;
        }

        return MediaFileType.Pdf;
    }

    private static string ToApiString(MediaFileType fileType) => fileType switch
    {
        MediaFileType.Image => "image",
        MediaFileType.Audio => "audio",
        MediaFileType.Pdf => "pdf",
        _ => throw new ArgumentOutOfRangeException(nameof(fileType), fileType, null)
    };
}
