namespace ServisPilot.Infrastructure.Storage;

public sealed class FileStorageOptions
{
    public const string SectionName = "FileStorage";

    public string RootPath { get; set; } = string.Empty;
    public long MaxFileSizeBytes { get; set; } = 15 * 1024 * 1024;
    public string[] AllowedMimeTypes { get; set; } = [];
}
