namespace ServisPilot.Application.Files;

public sealed record FileStorageOpenResult(Stream Stream, string RelativePath);
