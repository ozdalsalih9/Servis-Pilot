using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using ServisPilot.Application.WorkOrders;
using ServisPilot.Infrastructure.Auth;

namespace ServisPilot.Api.Controllers;

[ApiController]
[Authorize(Policy = AuthorizationPolicies.WorkOrderRead)]
[Route("api/work-orders")]
public sealed class WorkOrdersController : ControllerBase
{
    [HttpGet]
    [ProducesResponseType(typeof(IReadOnlyCollection<WorkOrderListItemDto>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetList(
        [FromQuery] string? search,
        [FromQuery] string? status,
        [FromQuery] string? priority,
        [FromQuery] Guid? assignedUserId,
        [FromServices] IWorkOrderService workOrderService,
        CancellationToken cancellationToken)
    {
        var response = await workOrderService.GetListAsync(search, status, priority, assignedUserId, cancellationToken);
        return Ok(response);
    }

    [HttpGet("{id:guid}")]
    [ProducesResponseType(typeof(WorkOrderDetailDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetById(
        Guid id,
        [FromServices] IWorkOrderService workOrderService,
        CancellationToken cancellationToken)
    {
        var response = await workOrderService.GetByIdAsync(id, cancellationToken);
        return response is null ? NotFound() : Ok(response);
    }

    [HttpPost]
    [Authorize(Policy = AuthorizationPolicies.WorkOrderCreate)]
    [ProducesResponseType(typeof(WorkOrderDetailDto), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> Create(
        [FromBody] CreateWorkOrderRequest request,
        [FromServices] IWorkOrderService workOrderService,
        CancellationToken cancellationToken)
    {
        try
        {
            var response = await workOrderService.CreateAsync(request, GetCurrentUserId(), cancellationToken);
            return CreatedAtAction(nameof(GetById), new { id = response.Id }, response);
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }

    [HttpPatch("{id:guid}/assign")]
    [HttpPost("{id:guid}/assign")]
    [Authorize(Policy = AuthorizationPolicies.WorkOrderAssignment)]
    [ProducesResponseType(typeof(WorkOrderDetailDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> Assign(
        Guid id,
        [FromBody] AssignWorkOrderRequest request,
        [FromServices] IWorkOrderService workOrderService,
        CancellationToken cancellationToken)
    {
        try
        {
            var response = await workOrderService.AssignAsync(id, request, GetCurrentUserId(), cancellationToken);
            return Ok(response);
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }

    [HttpPatch("{id:guid}/status")]
    [HttpPost("{id:guid}/status")]
    [Authorize(Policy = AuthorizationPolicies.WorkOrderWorkflowWrite)]
    [ProducesResponseType(typeof(WorkOrderDetailDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> UpdateStatus(
        Guid id,
        [FromBody] UpdateWorkOrderStatusRequest request,
        [FromServices] IWorkOrderService workOrderService,
        CancellationToken cancellationToken)
    {
        try
        {
            var response = await workOrderService.UpdateStatusAsync(id, request, GetCurrentUserId(), cancellationToken);
            return Ok(response);
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }

    [HttpPost("{id:guid}/close")]
    [Authorize(Policy = AuthorizationPolicies.WorkOrderWorkflowWrite)]
    [ProducesResponseType(typeof(WorkOrderDetailDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> Close(
        Guid id,
        [FromBody] CloseWorkOrderRequest request,
        [FromServices] IWorkOrderService workOrderService,
        CancellationToken cancellationToken)
    {
        try
        {
            var response = await workOrderService.CloseAsync(id, request, GetCurrentUserId(), cancellationToken);
            return Ok(response);
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }

    [HttpPost("{id:guid}/notes")]
    [Authorize(Policy = AuthorizationPolicies.WorkOrderWorkflowWrite)]
    [ProducesResponseType(typeof(WorkOrderEventDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> AddNote(
        Guid id,
        [FromBody] AddWorkOrderNoteRequest request,
        [FromServices] IWorkOrderService workOrderService,
        CancellationToken cancellationToken)
    {
        try
        {
            var response = await workOrderService.AddNoteAsync(id, request, GetCurrentUserId(), cancellationToken);
            return Ok(response);
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }

    [HttpDelete("{id:guid}")]
    [Authorize(Roles = "admin")]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> Delete(
        Guid id,
        [FromServices] IWorkOrderService workOrderService,
        CancellationToken cancellationToken)
    {
        try
        {
            await workOrderService.DeleteAsync(id, GetCurrentUserId(), cancellationToken);
            return NoContent();
        }
        catch (KeyNotFoundException)
        {
            return NotFound();
        }
    }

    [HttpGet("{id:guid}/timeline")]
    [ProducesResponseType(typeof(IReadOnlyCollection<WorkOrderEventDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetTimeline(
        Guid id,
        [FromServices] IWorkOrderService workOrderService,
        CancellationToken cancellationToken)
    {
        try
        {
            var response = await workOrderService.GetTimelineAsync(id, cancellationToken);
            return Ok(response);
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
