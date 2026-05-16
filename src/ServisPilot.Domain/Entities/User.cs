using ServisPilot.Domain.Common;
using ServisPilot.Domain.Enums;

namespace ServisPilot.Domain.Entities;

public sealed class User : AuditableEntity
{
    public Guid TeamId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string PasswordHash { get; set; } = string.Empty;
    public UserRole Role { get; set; }
    public bool IsActive { get; set; } = true;
    public DateTimeOffset? LastLoginAt { get; set; }
}
