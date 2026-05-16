using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using ServisPilot.Application.Ai;
using ServisPilot.Infrastructure.Auth;

namespace ServisPilot.Api.Controllers;

[ApiController]
[Authorize(Policy = AuthorizationPolicies.WorkOrderRead)]
[Route("api/work-orders/{workOrderId:guid}")]
public sealed class WorkOrderAiController : ControllerBase
{
    [HttpPost("audio-transcripts")]
    [Authorize(Policy = AuthorizationPolicies.WorkOrderWorkflowWrite)]
    [ProducesResponseType(typeof(AudioTranscriptDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> CreateTranscript(
        Guid workOrderId,
        [FromBody] CreateAudioTranscriptRequest request,
        [FromServices] ITranscriptWorkflowService transcriptWorkflowService,
        CancellationToken cancellationToken)
    {
        try
        {
            var response = await transcriptWorkflowService.CreateAsync(
                workOrderId,
                request,
                GetCurrentUserId(),
                cancellationToken);
            return Ok(response);
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }

    [HttpPost("ai-extractions")]
    [Authorize(Policy = AuthorizationPolicies.WorkOrderWorkflowWrite)]
    [ProducesResponseType(typeof(AiExtractionDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> GenerateExtraction(
        Guid workOrderId,
        [FromServices] IAiExtractionWorkflowService aiExtractionWorkflowService,
        CancellationToken cancellationToken)
    {
        try
        {
            var response = await aiExtractionWorkflowService.GenerateAsync(
                workOrderId,
                GetCurrentUserId(),
                cancellationToken);
            return Ok(response);
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }

    [HttpPost("reports/draft")]
    [Authorize(Policy = AuthorizationPolicies.WorkOrderWorkflowWrite)]
    [ProducesResponseType(typeof(ServiceReportDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> CreateReportDraft(
        Guid workOrderId,
        [FromServices] IServiceReportWorkflowService serviceReportWorkflowService,
        CancellationToken cancellationToken)
    {
        try
        {
            var response = await serviceReportWorkflowService.CreateDraftAsync(
                workOrderId,
                GetCurrentUserId(),
                cancellationToken);
            return Ok(response);
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }

    [HttpGet("reports/latest")]
    [ProducesResponseType(typeof(ServiceReportDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetLatestReport(
        Guid workOrderId,
        [FromServices] IServiceReportWorkflowService serviceReportWorkflowService,
        CancellationToken cancellationToken)
    {
        var response = await serviceReportWorkflowService.GetLatestAsync(workOrderId, cancellationToken);
        return response is null ? NotFound() : Ok(response);
    }

    [HttpPatch("reports/{reportId:guid}")]
    [Authorize(Policy = AuthorizationPolicies.WorkOrderWorkflowWrite)]
    [ProducesResponseType(typeof(ServiceReportDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> UpdateReport(
        Guid workOrderId,
        Guid reportId,
        [FromBody] UpdateServiceReportRequest request,
        [FromServices] IServiceReportWorkflowService serviceReportWorkflowService,
        CancellationToken cancellationToken)
    {
        try
        {
            var response = await serviceReportWorkflowService.UpdateAsync(
                workOrderId,
                reportId,
                request,
                GetCurrentUserId(),
                cancellationToken);
            return Ok(response);
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }

    [HttpGet("reports/{reportId:guid}/pdf")]
    [ProducesResponseType(typeof(FileContentResult), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DownloadReportPdf(
        Guid workOrderId,
        Guid reportId,
        [FromServices] IServiceReportWorkflowService serviceReportWorkflowService,
        CancellationToken cancellationToken)
    {
        try
        {
            var response = await serviceReportWorkflowService.GetPdfAsync(workOrderId, reportId, cancellationToken);
            Response.Headers.CacheControl = "no-store";
            return File(response.Content, "application/pdf", response.FileName);
        }
        catch (KeyNotFoundException)
        {
            return NotFound();
        }
    }

    private Guid GetCurrentUserId()
    {
        var raw = User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(raw, out var userId) ? userId : Guid.Empty;
    }
}
