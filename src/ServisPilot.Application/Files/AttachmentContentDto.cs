namespace ServisPilot.Application.Files;

public sealed record AttachmentContentDto(
    Guid Id,
    string OriginalName,
    string ContentType,
    Stream Content,
    long SizeBytes);
