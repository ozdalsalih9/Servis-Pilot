namespace ServisPilot.Application.WorkOrders;

public sealed record AiSummaryDto(
    string IssueType,
    string Priority,
    string AssetText,
    string SummaryText,
    string RequiredParts,
    string FollowUpActions);
