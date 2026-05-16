namespace ServisPilot.Application.Ai;

public sealed record UpdateServiceReportRequest(
    string ReportText,
    bool Approve);
