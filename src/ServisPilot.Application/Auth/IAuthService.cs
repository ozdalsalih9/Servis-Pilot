namespace ServisPilot.Application.Auth;

public interface IAuthService
{
    Task<LoginResponse?> LoginAsync(
        LoginRequest request,
        AuthContext context,
        CancellationToken cancellationToken = default);

    Task<LoginResponse?> RefreshAsync(
        RefreshTokenRequest request,
        AuthContext context,
        CancellationToken cancellationToken = default);

    Task<AuthenticatedUserDto?> GetCurrentUserAsync(Guid userId, CancellationToken cancellationToken = default);
}
