namespace ServisPilot.Application.Ai;

public interface IAudioTranscriptionService
{
    Task<AudioTranscriptionProviderResult> TranscribeAsync(
        Guid mediaFileId,
        CancellationToken cancellationToken = default);
}
