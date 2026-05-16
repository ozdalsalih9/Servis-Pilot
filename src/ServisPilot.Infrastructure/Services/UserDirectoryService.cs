using Microsoft.EntityFrameworkCore;
using ServisPilot.Application.Users;
using ServisPilot.Domain.Enums;
using ServisPilot.Infrastructure.Persistence;

namespace ServisPilot.Infrastructure.Services;

internal sealed class UserDirectoryService : IUserDirectoryService
{
    private readonly ApplicationDbContext _dbContext;

    public UserDirectoryService(ApplicationDbContext dbContext)
    {
        _dbContext = dbContext;
    }

    public async Task<IReadOnlyCollection<AssignableUserDto>> GetAssignableUsersAsync(
        CancellationToken cancellationToken = default)
    {
        return await _dbContext.Users.AsNoTracking()
            .Where(x => x.IsActive && x.Role == UserRole.Technician)
            .OrderBy(x => x.FullName)
            .Select(x => new AssignableUserDto(
                x.Id,
                x.FullName,
                x.Email,
                ToApiString(x.Role)))
            .ToArrayAsync(cancellationToken);
    }

    private static string ToApiString(UserRole role) => role switch
    {
        UserRole.Admin => "admin",
        UserRole.Operations => "operations",
        UserRole.Technician => "technician",
        _ => throw new ArgumentOutOfRangeException(nameof(role), role, null)
    };
}
