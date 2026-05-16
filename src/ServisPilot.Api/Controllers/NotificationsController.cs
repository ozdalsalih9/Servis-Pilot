using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using ServisPilot.Application.Notifications;

namespace ServisPilot.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/notifications")]
public sealed class NotificationsController : ControllerBase
{
    [HttpGet]
    [ProducesResponseType(typeof(IReadOnlyCollection<AppNotificationDto>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetList(
        [FromQuery] bool unreadOnly,
        [FromServices] INotificationService notificationService,
        CancellationToken cancellationToken)
    {
        var response = await notificationService.GetForUserAsync(
            GetCurrentUserId(),
            unreadOnly,
            cancellationToken);
        return Ok(response);
    }

    [HttpGet("unread-count")]
    [ProducesResponseType(typeof(UnreadNotificationCountDto), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetUnreadCount(
        [FromServices] INotificationService notificationService,
        CancellationToken cancellationToken)
    {
        var count = await notificationService.CountUnreadAsync(GetCurrentUserId(), cancellationToken);
        return Ok(new UnreadNotificationCountDto(count));
    }

    [HttpPost("{id:guid}/read")]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> MarkRead(
        Guid id,
        [FromServices] INotificationService notificationService,
        CancellationToken cancellationToken)
    {
        try
        {
            await notificationService.MarkReadAsync(GetCurrentUserId(), id, cancellationToken);
            return NoContent();
        }
        catch (KeyNotFoundException)
        {
            return NotFound();
        }
    }

    [HttpPost("read-all")]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    public async Task<IActionResult> MarkAllRead(
        [FromServices] INotificationService notificationService,
        CancellationToken cancellationToken)
    {
        await notificationService.MarkAllReadAsync(GetCurrentUserId(), cancellationToken);
        return NoContent();
    }

    private Guid GetCurrentUserId()
    {
        var raw = User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(raw, out var userId) ? userId : Guid.Empty;
    }

    public sealed record UnreadNotificationCountDto(int Count);
}
