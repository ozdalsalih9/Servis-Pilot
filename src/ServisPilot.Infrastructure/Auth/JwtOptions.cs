namespace ServisPilot.Infrastructure.Auth;

public sealed class JwtOptions
{
    public const string SectionName = "Jwt";

    public string Issuer { get; set; } = "ServisPilot";
    public string Audience { get; set; } = "ServisPilot.Mobile";
    public string SigningKey { get; set; } = "servispilot-dev-signing-key-change-me";
    public int ExpirationMinutes { get; set; } = 120;
    public int RefreshTokenDays { get; set; } = 14;
}
