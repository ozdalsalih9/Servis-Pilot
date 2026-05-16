namespace ServisPilot.Application.Users;

public sealed record AssignableUserDto(
    Guid Id,
    string FullName,
    string Email,
    string Role);
