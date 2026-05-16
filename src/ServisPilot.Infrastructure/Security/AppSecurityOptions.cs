namespace ServisPilot.Infrastructure.Security;

public sealed class AppSecurityOptions
{
    public const string SectionName = "Security";

    public bool RequireHttps { get; set; } = true;
    public bool EnableHsts { get; set; } = true;
    public bool TrustForwardedHeaders { get; set; } = true;
}
