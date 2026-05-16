namespace ServisPilot.Infrastructure.Ai;

internal sealed class OpenAiTranscriptionOptions
{
    public const string SectionName = "Ai:Transcription";

    public string Provider { get; set; } = "none";
    public string BaseUrl { get; set; } = "https://api.openai.com/v1";
    public string Model { get; set; } = "gpt-4o-mini-transcribe";
    public string ApiKey { get; set; } = string.Empty;
    public string Language { get; set; } = "tr";
}
