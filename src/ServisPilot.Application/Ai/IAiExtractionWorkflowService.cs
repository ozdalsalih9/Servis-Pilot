namespace ServisPilot.Application.Ai;

public interface IAiExtractionWorkflowService
{
    Task<AiExtractionDto> GenerateAsync(
        Guid workOrderId,
        Guid actorUserId,
        CancellationToken cancellationToken = default);
}
