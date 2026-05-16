using Microsoft.Extensions.Diagnostics.HealthChecks;
using ServisPilot.Application.Files;

namespace ServisPilot.Infrastructure.Health;

internal sealed class FileStorageHealthCheck : IHealthCheck
{
    private readonly IFileStorageService _fileStorageService;

    public FileStorageHealthCheck(IFileStorageService fileStorageService)
    {
        _fileStorageService = fileStorageService;
    }

    public async Task<HealthCheckResult> CheckHealthAsync(
        HealthCheckContext context,
        CancellationToken cancellationToken = default)
    {
        var canWrite = await _fileStorageService.CanWriteAsync(cancellationToken);
        return canWrite
            ? HealthCheckResult.Healthy("Storage is writable.")
            : HealthCheckResult.Unhealthy("Storage is not writable.");
    }
}
