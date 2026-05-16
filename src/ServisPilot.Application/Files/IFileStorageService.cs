namespace ServisPilot.Application.Files;

public interface IFileStorageService
{
    Task<FileStorageSaveResult> SaveAsync(
        Stream stream,
        string originalFileName,
        CancellationToken cancellationToken = default);

    Task<FileStorageOpenResult> OpenReadAsync(
        string relativePath,
        CancellationToken cancellationToken = default);

    Task<bool> CanWriteAsync(CancellationToken cancellationToken = default);
}
