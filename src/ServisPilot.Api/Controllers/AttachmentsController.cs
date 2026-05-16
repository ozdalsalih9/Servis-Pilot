using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using ServisPilot.Application.Files;
using ServisPilot.Infrastructure.Auth;

namespace ServisPilot.Api.Controllers;

[ApiController]
[Authorize(Policy = AuthorizationPolicies.AttachmentAccess)]
[Route("api/attachments")]
public sealed class AttachmentsController : ControllerBase
{
    [HttpGet("{id:guid}")]
    public async Task<IActionResult> Download(
        Guid id,
        [FromServices] IAttachmentService attachmentService,
        CancellationToken cancellationToken)
    {
        var response = await attachmentService.GetContentAsync(id, cancellationToken);
        if (response is null)
        {
            return NotFound();
        }

        Response.Headers.CacheControl = "no-store";
        Response.Headers["X-Content-Type-Options"] = "nosniff";
        return File(response.Content, response.ContentType, response.OriginalName, enableRangeProcessing: true);
    }
}
