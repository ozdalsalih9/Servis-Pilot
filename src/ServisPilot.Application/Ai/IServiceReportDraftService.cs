namespace ServisPilot.Application.Ai;

public interface IServiceReportDraftService
{
    Task<string> GenerateDraftAsync(Guid workOrderId, CancellationToken cancellationToken = default);
}
