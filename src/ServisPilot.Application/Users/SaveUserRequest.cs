namespace ServisPilot.Application.Users;

public sealed record SaveUserRequest(
    string FullName,
    string Email,
    string Role,
    bool IsActive,
    string? Password);
