using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using ServisPilot.Application.Catalog;
using ServisPilot.Infrastructure.Auth;

namespace ServisPilot.Api.Controllers;

[ApiController]
[Authorize(Policy = AuthorizationPolicies.WorkOrderRead)]
[Route("api/catalog")]
public sealed class CatalogController : ControllerBase
{
    [HttpGet("customers")]
    [ProducesResponseType(typeof(IReadOnlyCollection<CustomerLookupDto>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetCustomers(
        [FromServices] ICatalogService catalogService,
        CancellationToken cancellationToken)
    {
        var response = await catalogService.GetCustomersAsync(cancellationToken);
        return Ok(response);
    }

    [HttpGet("customers/{customerId:guid}/locations")]
    [ProducesResponseType(typeof(IReadOnlyCollection<LocationLookupDto>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetLocations(
        Guid customerId,
        [FromServices] ICatalogService catalogService,
        CancellationToken cancellationToken)
    {
        var response = await catalogService.GetLocationsAsync(customerId, cancellationToken);
        return Ok(response);
    }

    [HttpGet("locations/{locationId:guid}/assets")]
    [ProducesResponseType(typeof(IReadOnlyCollection<AssetLookupDto>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetAssets(
        Guid locationId,
        [FromServices] ICatalogService catalogService,
        CancellationToken cancellationToken)
    {
        var response = await catalogService.GetAssetsAsync(locationId, cancellationToken);
        return Ok(response);
    }

    [HttpPost("customers")]
    [Authorize(Policy = AuthorizationPolicies.WorkOrderCreate)]
    [ProducesResponseType(typeof(CustomerLookupDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> CreateCustomer(
        [FromBody] SaveCustomerRequest request,
        [FromServices] ICatalogService catalogService,
        CancellationToken cancellationToken)
    {
        try
        {
            return Ok(await catalogService.CreateCustomerAsync(request, cancellationToken));
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }

    [HttpPatch("customers/{id:guid}")]
    [Authorize(Policy = AuthorizationPolicies.WorkOrderCreate)]
    [ProducesResponseType(typeof(CustomerLookupDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> UpdateCustomer(
        Guid id,
        [FromBody] SaveCustomerRequest request,
        [FromServices] ICatalogService catalogService,
        CancellationToken cancellationToken)
    {
        try
        {
            return Ok(await catalogService.UpdateCustomerAsync(id, request, cancellationToken));
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }

    [HttpPost("locations")]
    [Authorize(Policy = AuthorizationPolicies.WorkOrderCreate)]
    [ProducesResponseType(typeof(LocationLookupDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> CreateLocation(
        [FromBody] SaveLocationRequest request,
        [FromServices] ICatalogService catalogService,
        CancellationToken cancellationToken)
    {
        try
        {
            return Ok(await catalogService.CreateLocationAsync(request, cancellationToken));
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }

    [HttpPatch("locations/{id:guid}")]
    [Authorize(Policy = AuthorizationPolicies.WorkOrderCreate)]
    [ProducesResponseType(typeof(LocationLookupDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> UpdateLocation(
        Guid id,
        [FromBody] SaveLocationRequest request,
        [FromServices] ICatalogService catalogService,
        CancellationToken cancellationToken)
    {
        try
        {
            return Ok(await catalogService.UpdateLocationAsync(id, request, cancellationToken));
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }

    [HttpPost("assets")]
    [Authorize(Policy = AuthorizationPolicies.WorkOrderCreate)]
    [ProducesResponseType(typeof(AssetLookupDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> CreateAsset(
        [FromBody] SaveAssetRequest request,
        [FromServices] ICatalogService catalogService,
        CancellationToken cancellationToken)
    {
        try
        {
            return Ok(await catalogService.CreateAssetAsync(request, cancellationToken));
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }

    [HttpPatch("assets/{id:guid}")]
    [Authorize(Policy = AuthorizationPolicies.WorkOrderCreate)]
    [ProducesResponseType(typeof(AssetLookupDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> UpdateAsset(
        Guid id,
        [FromBody] SaveAssetRequest request,
        [FromServices] ICatalogService catalogService,
        CancellationToken cancellationToken)
    {
        try
        {
            return Ok(await catalogService.UpdateAssetAsync(id, request, cancellationToken));
        }
        catch (Exception ex) when (ex is InvalidOperationException or KeyNotFoundException)
        {
            return ValidationProblem(detail: ex.Message);
        }
    }
}
