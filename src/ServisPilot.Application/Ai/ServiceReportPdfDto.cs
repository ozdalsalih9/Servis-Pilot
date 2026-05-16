namespace ServisPilot.Application.Ai;

public sealed record ServiceReportPdfDto(
    Guid ReportId,
    string FileName,
    byte[] Content);
