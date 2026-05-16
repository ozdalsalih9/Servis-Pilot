using ServisPilot.Domain.Common;

namespace ServisPilot.Domain.Entities;

public sealed class AuditLog : AuditableEntity
{
    public Guid? UserId { get; set; }
    public string Action { get; set; } = string.Empty;
    public string EntityType { get; set; } = string.Empty;
    public string EntityId { get; set; } = string.Empty;
    public string? Detail { get; set; }
    public string? IpAddress { get; set; }
}
