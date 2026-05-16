namespace ServisPilot.Application.Catalog;

public sealed record SaveAssetRequest(
    Guid LocationId,
    string AssetType,
    string Brand,
    string Model,
    string SerialNumber,
    string AssetTag,
    string Notes);
