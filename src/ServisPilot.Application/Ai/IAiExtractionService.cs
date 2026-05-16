namespace ServisPilot.Application.Ai;

public interface IAiExtractionService
{
    Task<string> ExtractAsync(Guid workOrderId, CancellationToken cancellationToken = default);
}
