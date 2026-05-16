using ServisPilot.Application.Ai;

namespace ServisPilot.Infrastructure.Services;

internal sealed class NullAudioTranscriptionService : IAudioTranscriptionService
{
    public Task<AudioTranscriptionProviderResult> TranscribeAsync(
        Guid mediaFileId,
        CancellationToken cancellationToken = default)
    {
        return Task.FromResult(
            AudioTranscriptionProviderResult.ProviderUnavailable(
                "Audio transcription provider is not configured."));
    }
}

internal sealed class NullAiExtractionService : IAiExtractionService
{
    public Task<string> ExtractAsync(Guid workOrderId, CancellationToken cancellationToken = default)
    {
        return Task.FromResult("AI extraction service is not implemented yet.");
    }
}

internal sealed class NullServiceReportDraftService : IServiceReportDraftService
{
    public Task<string> GenerateDraftAsync(Guid workOrderId, CancellationToken cancellationToken = default)
    {
        return Task.FromResult("Service report draft service is not implemented yet.");
    }
}
