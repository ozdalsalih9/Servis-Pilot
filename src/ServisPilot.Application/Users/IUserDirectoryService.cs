namespace ServisPilot.Application.Users;

public interface IUserDirectoryService
{
    Task<IReadOnlyCollection<AssignableUserDto>> GetAssignableUsersAsync(
        CancellationToken cancellationToken = default);
}
