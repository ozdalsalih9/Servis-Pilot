namespace ServisPilot.Application.Ai;

public interface ITranscriptWorkflowService
{
    Task<AudioTranscriptDto> CreateAsync(
        Guid workOrderId,
        CreateAudioTranscriptRequest request,
        Guid actorUserId,
        CancellationToken cancellationToken = default);
}
