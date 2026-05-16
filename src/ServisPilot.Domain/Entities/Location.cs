using ServisPilot.Domain.Common;

namespace ServisPilot.Domain.Entities;

public sealed class Location : AuditableEntity
{
    public Guid CustomerId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string AddressLine { get; set; } = string.Empty;
    public string City { get; set; } = string.Empty;
    public string Notes { get; set; } = string.Empty;
}
