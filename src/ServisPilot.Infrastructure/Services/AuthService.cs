using Microsoft.EntityFrameworkCore;
using ServisPilot.Application.Audit;
using ServisPilot.Application.Auth;
using ServisPilot.Domain.Entities;
using ServisPilot.Infrastructure.Auth;
using ServisPilot.Infrastructure.Persistence;

namespace ServisPilot.Infrastructure.Services;

internal sealed class AuthService : IAuthService
{
    private readonly ApplicationDbContext _dbContext;
    private readonly ITokenService _tokenService;
    private readonly IAuditService _auditService;
    private readonly Infrastructure.Auth.JwtOptions _jwtOptions;

    public AuthService(
        ApplicationDbContext dbContext,
        ITokenService tokenService,
        IAuditService auditService,
        Infrastructure.Auth.JwtOptions jwtOptions)
    {
        _dbContext = dbContext;
        _tokenService = tokenService;
        _auditService = auditService;
        _jwtOptions = jwtOptions;
    }

    public async Task<LoginResponse?> LoginAsync(
        LoginRequest request,
        AuthContext context,
        CancellationToken cancellationToken = default)
    {
        var user = await _dbContext.Users.SingleOrDefaultAsync(
            x => x.IsActive && x.Email.ToLower() == request.Email.ToLower(),
            cancellationToken);

        if (user is null || !PasswordHasher.Verify(request.Password, user.PasswordHash))
        {
            await _auditService.WriteAsync(
                null,
                "auth.login.failed",
                nameof(User),
                request.Email,
                "Invalid credentials.",
                context.IpAddress,
                cancellationToken);

            return null;
        }

        user.LastLoginAt = DateTimeOffset.UtcNow;

        var refreshToken = _tokenService.CreateRefreshToken();
        var refreshTokenEntity = new RefreshToken
        {
            UserId = user.Id,
            TokenHash = _tokenService.HashRefreshToken(refreshToken),
            ExpiresAt = DateTimeOffset.UtcNow.AddDays(_jwtOptions.RefreshTokenDays),
            CreatedByIp = context.IpAddress,
            UserAgent = context.UserAgent
        };

        await _dbContext.RefreshTokens.AddAsync(refreshTokenEntity, cancellationToken);
        await _dbContext.SaveChangesAsync(cancellationToken);

        var accessToken = _tokenService.CreateAccessToken(user);
        var response = new LoginResponse(
            accessToken,
            refreshToken,
            new AuthenticatedUserDto(
                user.Id,
                user.FullName,
                user.Email,
                Infrastructure.Auth.JwtHelpers.ToApiString(user.Role)));

        await _auditService.WriteAsync(
            user.Id,
            "auth.login.success",
            nameof(User),
            user.Id.ToString(),
            "User logged in.",
            context.IpAddress,
            cancellationToken);

        return response;
    }

    public async Task<LoginResponse?> RefreshAsync(
        RefreshTokenRequest request,
        AuthContext context,
        CancellationToken cancellationToken = default)
    {
        var tokenHash = _tokenService.HashRefreshToken(request.RefreshToken);

        var persistedToken = await _dbContext.RefreshTokens
            .SingleOrDefaultAsync(x => x.TokenHash == tokenHash, cancellationToken);

        if (persistedToken is null || !persistedToken.IsActive)
        {
            return null;
        }

        var user = await _dbContext.Users.SingleOrDefaultAsync(
            x => x.Id == persistedToken.UserId && x.IsActive,
            cancellationToken);

        if (user is null)
        {
            return null;
        }

        persistedToken.RevokedAt = DateTimeOffset.UtcNow;

        var replacementToken = _tokenService.CreateRefreshToken();
        persistedToken.ReplacedByTokenHash = _tokenService.HashRefreshToken(replacementToken);
        var replacementTokenHash = persistedToken.ReplacedByTokenHash!;

        await _dbContext.RefreshTokens.AddAsync(new RefreshToken
        {
            UserId = user.Id,
            TokenHash = replacementTokenHash,
            ExpiresAt = DateTimeOffset.UtcNow.AddDays(_jwtOptions.RefreshTokenDays),
            CreatedByIp = context.IpAddress,
            UserAgent = context.UserAgent
        }, cancellationToken);

        await _dbContext.SaveChangesAsync(cancellationToken);

        return new LoginResponse(
            _tokenService.CreateAccessToken(user),
            replacementToken,
            new AuthenticatedUserDto(
                user.Id,
                user.FullName,
                user.Email,
                Infrastructure.Auth.JwtHelpers.ToApiString(user.Role)));
    }

    public async Task<AuthenticatedUserDto?> GetCurrentUserAsync(Guid userId, CancellationToken cancellationToken = default)
    {
        var user = await _dbContext.Users.SingleOrDefaultAsync(x => x.Id == userId && x.IsActive, cancellationToken);
        if (user is null)
        {
            return null;
        }

        return new AuthenticatedUserDto(
            user.Id,
            user.FullName,
            user.Email,
            Infrastructure.Auth.JwtHelpers.ToApiString(user.Role));
    }
}
