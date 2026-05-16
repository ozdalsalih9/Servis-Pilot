namespace ServisPilot.Application.Users;

public interface IUserManagementService
{
    Task<IReadOnlyCollection<UserAdminDto>> GetUsersAsync(CancellationToken cancellationToken = default);

    Task<UserAdminDto> CreateAsync(SaveUserRequest request, CancellationToken cancellationToken = default);

    Task<UserAdminDto> UpdateAsync(Guid id, SaveUserRequest request, CancellationToken cancellationToken = default);
}
