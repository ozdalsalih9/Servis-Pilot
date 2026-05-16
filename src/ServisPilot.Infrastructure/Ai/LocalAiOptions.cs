namespace ServisPilot.Infrastructure.Ai;

internal sealed class LocalAiOptions
{
    public const string SectionName = "Ai:Local";

    public bool Enabled { get; set; }
    public string BaseUrl { get; set; } = "http://127.0.0.1:9000";
    public int TimeoutSeconds { get; set; } = 45;
}
