namespace ServisPilot.Application.Catalog;

public sealed record CustomerLookupDto(
    Guid Id,
    string CompanyName,
    string? ContactName,
    string? Phone);
