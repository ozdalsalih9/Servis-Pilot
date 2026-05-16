using Microsoft.EntityFrameworkCore;
using ServisPilot.Application.Users;
using ServisPilot.Domain.Entities;
using ServisPilot.Domain.Enums;
using ServisPilot.Infrastructure.Auth;
using ServisPilot.Infrastructure.Persistence;

namespace ServisPilot.Infrastructure.Services;

internal sealed class UserManagementService : IUserManagementService
{
    private readonly ApplicationDbContext _dbContext;

    public UserManagementService(ApplicationDbContext dbContext)
    {
        _dbContext = dbContext;
    }

    public async Task<IReadOnlyCollection<UserAdminDto>> GetUsersAsync(CancellationToken cancellationToken = default)
    {
        return await _dbContext.Users.AsNoTracking()
            .OrderBy(x => x.FullName)
            .Select(x => new UserAdminDto(
                x.Id,
                x.FullName,
                x.Email,
                ToApiString(x.Role),
                x.IsActive,
                x.CreatedAt,
                x.LastLoginAt))
            .ToArrayAsync(cancellationToken);
    }

    public async Task<UserAdminDto> CreateAsync(
        SaveUserRequest request,
        CancellationToken cancellationToken = default)
    {
        var role = ParseRole(request.Role);
        var password = request.Password?.Trim();
        if (string.IsNullOrWhiteSpace(password))
        {
            throw new InvalidOperationException("Password is required for new users.");
        }

        var email = Required(request.Email, "Email").ToLowerInvariant();
        await EnsureEmailUniqueAsync(email, null, cancellationToken);

        var teamId = await _dbContext.Teams
            .OrderBy(x => x.CreatedAt)
            .Select(x => x.Id)
            .FirstOrDefaultAsync(cancellationToken);

        if (teamId == Guid.Empty)
        {
            throw new InvalidOperationException("Team is not configured.");
        }

        var user = new User
        {
            TeamId = teamId,
            FullName = Required(request.FullName, "Full name"),
            Email = email,
            PasswordHash = PasswordHasher.Hash(password),
            Role = role,
            IsActive = request.IsActive
        };

        await _dbContext.Users.AddAsync(user, cancellationToken);
        await _dbContext.SaveChangesAsync(cancellationToken);
        return Map(user);
    }

    public async Task<UserAdminDto> UpdateAsync(
        Guid id,
        SaveUserRequest request,
        CancellationToken cancellationToken = default)
    {
        var user = await _dbContext.Users.SingleOrDefaultAsync(x => x.Id == id, cancellationToken)
            ?? throw new KeyNotFoundException("User not found.");

        var email = Required(request.Email, "Email").ToLowerInvariant();
        await EnsureEmailUniqueAsync(email, id, cancellationToken);

        user.FullName = Required(request.FullName, "Full name");
        user.Email = email;
        user.Role = ParseRole(request.Role);
        user.IsActive = request.IsActive;
        user.UpdatedAt = DateTimeOffset.UtcNow;

        if (!string.IsNullOrWhiteSpace(request.Password))
        {
            user.PasswordHash = PasswordHasher.Hash(request.Password.Trim());
        }

        await _dbContext.SaveChangesAsync(cancellationToken);
        return Map(user);
    }

    private async Task EnsureEmailUniqueAsync(
        string email,
        Guid? exceptUserId,
        CancellationToken cancellationToken)
    {
        var exists = await _dbContext.Users.AnyAsync(
            x => x.Email.ToLower() == email && (!exceptUserId.HasValue || x.Id != exceptUserId.Value),
            cancellationToken);

        if (exists)
        {
            throw new InvalidOperationException("Email is already in use.");
        }
    }

    private static UserRole ParseRole(string value)
    {
        var normalized = value.Trim().Replace("-", string.Empty).Replace("_", string.Empty);
        if (Enum.TryParse<UserRole>(normalized, true, out var role))
        {
            return role;
        }

        throw new InvalidOperationException("Invalid user role.");
    }

    private static string Required(string value, string fieldName)
    {
        var trimmed = value.Trim();
        if (string.IsNullOrWhiteSpace(trimmed))
        {
            throw new InvalidOperationException($"{fieldName} is required.");
        }

        return trimmed;
    }

    private static UserAdminDto Map(User user)
    {
        return new UserAdminDto(
            user.Id,
            user.FullName,
            user.Email,
            ToApiString(user.Role),
            user.IsActive,
            user.CreatedAt,
            user.LastLoginAt);
    }

    private static string ToApiString(UserRole role) => role switch
    {
        UserRole.Admin => "admin",
        UserRole.Operations => "operations",
        UserRole.Technician => "technician",
        _ => throw new ArgumentOutOfRangeException(nameof(role), role, null)
    };
}
