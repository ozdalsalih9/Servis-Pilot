using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using ServisPilot.Application.Users;
using ServisPilot.Infrastructure.Auth;

namespace ServisPilot.Api.Controllers;

[ApiController]
[Authorize(Policy = AuthorizationPolicies.WorkOrderAssignment)]
[Route("api/users")]
public sealed class UsersController : ControllerBase
{
    [HttpGet]
    [ProducesResponseType(typeof(IReadOnlyCollection<UserAdminDto>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetUsers(
        [FromServices] IUserManagementService userManagementService,
        CancellationToken cancellationToken)
    {
        var response = await userManagementService.GetUsersAsync(cancellationToken);
        return Ok(response);
    }

    [HttpGet("assignable")]
    [ProducesResponseType(typeof(IReadOnlyCollection<AssignableUserDto>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetAssignable(
        [FromServices] IUserDirectoryService userDirectoryService,
        CancellationToken cancellationToken)
    {
        var response = await userDirectoryService.GetAssignableUsersAsync(cancellationToken);
        return Ok(response);
    }

    [HttpPost]
    [ProducesResponseType(typeof(UserAdminDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> Create(
        [FromBody] SaveUserRequest request,
        [FromServices] IUserManagementService userManagementService,
        CancellationToken cancellationToken)
    {
        try
        {
            return Ok(await userManagementService.CreateAsync(request, cancellationToken));
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }

    [HttpPatch("{id:guid}")]
    [ProducesResponseType(typeof(UserAdminDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> Update(
        Guid id,
        [FromBody] SaveUserRequest request,
        [FromServices] IUserManagementService userManagementService,
        CancellationToken cancellationToken)
    {
        try
        {
            return Ok(await userManagementService.UpdateAsync(id, request, cancellationToken));
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }
}
