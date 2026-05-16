using ServisPilot.Domain.Common;

namespace ServisPilot.Domain.Entities;

public sealed class Team : AuditableEntity
{
    public string Name { get; set; } = string.Empty;
    public string? Description { get; set; }
}
