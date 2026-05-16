using ServisPilot.Application.Files;
using ServisPilot.Infrastructure.Storage;

namespace ServisPilot.Infrastructure.Services;

internal sealed class LocalFileStorageService : IFileStorageService
{
    private readonly FileStorageOptions _options;

    public LocalFileStorageService(FileStorageOptions options)
    {
        _options = options;
    }

    public async Task<FileStorageSaveResult> SaveAsync(
        Stream stream,
        string originalFileName,
        CancellationToken cancellationToken = default)
    {
        Directory.CreateDirectory(_options.RootPath);

        var extension = Path.GetExtension(originalFileName);
        var storedFileName = $"{Guid.NewGuid():N}{extension}";
        var subPath = Path.Combine(DateTime.UtcNow.ToString("yyyy"), DateTime.UtcNow.ToString("MM"));
        var directoryPath = Path.Combine(_options.RootPath, subPath);

        Directory.CreateDirectory(directoryPath);

        var fullPath = Path.Combine(directoryPath, storedFileName);
        await using var fileStream = File.Create(fullPath);
        await stream.CopyToAsync(fileStream, cancellationToken);

        var relativePath = Path.Combine(subPath, storedFileName).Replace('\\', '/');
        return new FileStorageSaveResult(relativePath, storedFileName);
    }

    public Task<FileStorageOpenResult> OpenReadAsync(
        string relativePath,
        CancellationToken cancellationToken = default)
    {
        var normalizedRelativePath = relativePath.Replace('/', Path.DirectorySeparatorChar);
        var fullPath = Path.GetFullPath(Path.Combine(_options.RootPath, normalizedRelativePath));
        var normalizedRoot = Path.GetFullPath(_options.RootPath);

        if (!fullPath.StartsWith(normalizedRoot, StringComparison.OrdinalIgnoreCase))
        {
            throw new InvalidOperationException("Attachment path is invalid.");
        }

        var stream = File.OpenRead(fullPath);
        return Task.FromResult(new FileStorageOpenResult(stream, relativePath));
    }

    public async Task<bool> CanWriteAsync(CancellationToken cancellationToken = default)
    {
        try
        {
            Directory.CreateDirectory(_options.RootPath);
            var probePath = Path.Combine(_options.RootPath, $".probe-{Guid.NewGuid():N}.tmp");
            await File.WriteAllTextAsync(probePath, "ok", cancellationToken);
            File.Delete(probePath);
            return true;
        }
        catch
        {
            return false;
        }
    }
}
