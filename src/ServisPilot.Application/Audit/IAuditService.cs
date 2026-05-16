namespace ServisPilot.Application.Audit;

public interface IAuditService
{
    Task WriteAsync(
        Guid? userId,
        string action,
        string entityType,
        string entityId,
        string? detail,
        string? ipAddress,
        CancellationToken cancellationToken = default);
}
