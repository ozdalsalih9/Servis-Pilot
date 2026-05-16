using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using ServisPilot.Application.Files;
using ServisPilot.Infrastructure.Auth;

namespace ServisPilot.Api.Controllers;

[ApiController]
[Authorize(Policy = AuthorizationPolicies.AttachmentAccess)]
[Route("api/work-orders/{workOrderId:guid}/attachments")]
public sealed class WorkOrderAttachmentsController : ControllerBase
{
    [HttpPost]
    [RequestSizeLimit(20 * 1024 * 1024)]
    [ProducesResponseType(typeof(AttachmentDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> Upload(
        Guid workOrderId,
        IFormFile file,
        [FromServices] IAttachmentService attachmentService,
        CancellationToken cancellationToken)
    {
        if (file is null)
        {
            return ValidationProblem(detail: "File is required.");
        }

        await using var stream = file.OpenReadStream();

        try
        {
            var response = await attachmentService.UploadAsync(
                workOrderId,
                stream,
                file.FileName,
                file.ContentType,
                file.Length,
                GetCurrentUserId(),
                cancellationToken);

            return Ok(response);
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }

    private Guid GetCurrentUserId()
    {
        var raw = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
        return Guid.TryParse(raw, out var userId) ? userId : Guid.Empty;
    }
}
