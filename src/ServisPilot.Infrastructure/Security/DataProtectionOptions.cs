namespace ServisPilot.Infrastructure.Security;

public sealed class DataProtectionPersistenceOptions
{
    public const string SectionName = "DataProtection";

    public string ApplicationName { get; set; } = "ServisPilot";
    public string KeysPath { get; set; } = string.Empty;
}
