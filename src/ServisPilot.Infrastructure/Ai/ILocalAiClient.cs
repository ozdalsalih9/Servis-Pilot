namespace ServisPilot.Infrastructure.Ai;

internal interface ILocalAiClient
{
    bool IsEnabled { get; }

    Task<LocalAiExtractionResponse?> ExtractAsync(
        LocalAiWorkOrderPayload payload,
        CancellationToken cancellationToken = default);

    Task<string?> CreateReportDraftAsync(
        LocalAiWorkOrderPayload payload,
        CancellationToken cancellationToken = default);
}

internal sealed record LocalAiWorkOrderPayload(
    string? WorkOrderId,
    string? Code,
    string Title,
    string Description,
    string CustomerName,
    string LocationText,
    string? AssetName,
    string? SerialNumber,
    string Priority,
    string Status,
    string? TranscriptText,
    IReadOnlyCollection<string> Notes,
    IReadOnlyCollection<string> Attachments,
    LocalAiExtractionResponse? Extraction = null);

internal sealed record LocalAiExtractionResponse(
    string IssueType,
    string Priority,
    string? AssetText,
    string? SerialNumber,
    string RequiredParts,
    string FollowUpActions,
    string SummaryText,
    IReadOnlyDictionary<string, decimal>? ModelPredictions = null,
    bool ModelLoaded = false);
