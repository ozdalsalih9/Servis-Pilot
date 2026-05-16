namespace ServisPilot.Application.Ai;

public interface IServiceReportWorkflowService
{
    Task<ServiceReportDto> CreateDraftAsync(
        Guid workOrderId,
        Guid actorUserId,
        CancellationToken cancellationToken = default);

    Task<ServiceReportDto?> GetLatestAsync(Guid workOrderId, CancellationToken cancellationToken = default);

    Task<ServiceReportDto> UpdateAsync(
        Guid workOrderId,
        Guid reportId,
        UpdateServiceReportRequest request,
        Guid actorUserId,
        CancellationToken cancellationToken = default);

    Task<ServiceReportPdfDto> GetPdfAsync(
        Guid workOrderId,
        Guid reportId,
        CancellationToken cancellationToken = default);
}
