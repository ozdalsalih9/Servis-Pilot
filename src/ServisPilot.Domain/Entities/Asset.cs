using ServisPilot.Domain.Common;

namespace ServisPilot.Domain.Entities;

public sealed class Asset : AuditableEntity
{
    public Guid LocationId { get; set; }
    public string AssetType { get; set; } = string.Empty;
    public string Brand { get; set; } = string.Empty;
    public string Model { get; set; } = string.Empty;
    public string SerialNumber { get; set; } = string.Empty;
    public string AssetTag { get; set; } = string.Empty;
    public string Notes { get; set; } = string.Empty;
}
