namespace ServisPilot.Application.Catalog;

public sealed record AssetLookupDto(
    Guid Id,
    Guid LocationId,
    string AssetType,
    string Brand,
    string Model,
    string SerialNumber,
    string? AssetTag);
