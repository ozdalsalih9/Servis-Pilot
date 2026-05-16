using Microsoft.EntityFrameworkCore;
using ServisPilot.Application.Ai;
using ServisPilot.Application.Audit;
using ServisPilot.Domain.Entities;
using ServisPilot.Domain.Enums;
using ServisPilot.Infrastructure.Persistence;

namespace ServisPilot.Infrastructure.Services;

internal sealed class TranscriptWorkflowService : ITranscriptWorkflowService
{
    private readonly ApplicationDbContext _dbContext;
    private readonly IAudioTranscriptionService _transcriptionService;
    private readonly IAuditService _auditService;

    public TranscriptWorkflowService(
        ApplicationDbContext dbContext,
        IAudioTranscriptionService transcriptionService,
        IAuditService auditService)
    {
        _dbContext = dbContext;
        _transcriptionService = transcriptionService;
        _auditService = auditService;
    }

    public async Task<AudioTranscriptDto> CreateAsync(
        Guid workOrderId,
        CreateAudioTranscriptRequest request,
        Guid actorUserId,
        CancellationToken cancellationToken = default)
    {
        var workOrder = await _dbContext.WorkOrders.SingleOrDefaultAsync(x => x.Id == workOrderId, cancellationToken)
            ?? throw new KeyNotFoundException("Work order not found.");

        var mediaFile = await _dbContext.MediaFiles.SingleOrDefaultAsync(
            x => x.Id == request.MediaFileId && x.WorkOrderId == workOrderId,
            cancellationToken)
            ?? throw new KeyNotFoundException("Audio attachment not found.");

        if (mediaFile.FileType != MediaFileType.Audio)
        {
            throw new InvalidOperationException("Selected attachment is not an audio file.");
        }

        AudioTranscriptionProviderResult providerResult;
        try
        {
            providerResult = await _transcriptionService.TranscribeAsync(mediaFile.Id, cancellationToken);
        }
        catch (Exception ex)
        {
            providerResult = AudioTranscriptionProviderResult.Failed(ex.Message);
        }

        var status = providerResult.IsAvailable
            ? "completed"
            : providerResult.FailureStatus ?? "failed";
        var transcript = new AudioTranscript
        {
            WorkOrderId = workOrder.Id,
            MediaFileId = mediaFile.Id,
            TranscriptText = providerResult.TranscriptText?.Trim() ?? string.Empty,
            Language = "tr",
            Status = status,
            ErrorMessage = providerResult.IsAvailable ? null : providerResult.ErrorMessage,
            Confidence = providerResult.Confidence,
            CreatedByUserId = actorUserId
        };

        await _dbContext.AudioTranscripts.AddAsync(transcript, cancellationToken);
        await _dbContext.WorkOrderEvents.AddAsync(new WorkOrderEvent
        {
            WorkOrderId = workOrder.Id,
            EventType = WorkOrderEventType.AudioTranscribed,
            ActorUserId = actorUserId,
            Note = status == "completed"
                ? $"{mediaFile.OriginalName} icin transkript olusturuldu."
                : $"{mediaFile.OriginalName} icin transkript olusturulamadi: {providerResult.ErrorMessage}"
        }, cancellationToken);
        await _dbContext.SaveChangesAsync(cancellationToken);

        await _auditService.WriteAsync(
            actorUserId,
            "workorder.audio.transcript.created",
            nameof(AudioTranscript),
            transcript.Id.ToString(),
            status,
            null,
            cancellationToken);

        return Map(transcript);
    }

    private static AudioTranscriptDto Map(AudioTranscript transcript)
    {
        return new AudioTranscriptDto(
            transcript.Id,
            transcript.WorkOrderId,
            transcript.MediaFileId,
            transcript.TranscriptText,
            transcript.Language,
            transcript.Status,
            transcript.ErrorMessage,
            transcript.Confidence,
            transcript.CreatedByUserId,
            transcript.CreatedAt);
    }
}
