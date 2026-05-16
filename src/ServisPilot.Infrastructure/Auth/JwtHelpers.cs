using ServisPilot.Domain.Enums;

namespace ServisPilot.Infrastructure.Auth;

internal static class JwtHelpers
{
    public static string ToApiString(UserRole role) => role switch
    {
        UserRole.Admin => "admin",
        UserRole.Operations => "operations",
        UserRole.Technician => "technician",
        _ => throw new ArgumentOutOfRangeException(nameof(role), role, null)
    };
}
