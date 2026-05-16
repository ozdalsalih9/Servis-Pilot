namespace ServisPilot.Application.Ai;

public sealed record AudioTranscriptionProviderResult(
    bool IsAvailable,
    string? TranscriptText,
    decimal? Confidence,
    string? ErrorMessage,
    string? FailureStatus = null)
{
    public static AudioTranscriptionProviderResult ProviderUnavailable(string message) =>
        new(false, null, null, message, "provider_unavailable");

    public static AudioTranscriptionProviderResult Failed(string message) =>
        new(false, null, null, message, "failed");
}
