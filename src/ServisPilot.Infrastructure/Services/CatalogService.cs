using Microsoft.EntityFrameworkCore;
using ServisPilot.Application.Catalog;
using ServisPilot.Domain.Entities;
using ServisPilot.Infrastructure.Persistence;

namespace ServisPilot.Infrastructure.Services;

internal sealed class CatalogService : ICatalogService
{
    private readonly ApplicationDbContext _dbContext;

    public CatalogService(ApplicationDbContext dbContext)
    {
        _dbContext = dbContext;
    }

    public async Task<IReadOnlyCollection<CustomerLookupDto>> GetCustomersAsync(
        CancellationToken cancellationToken = default)
    {
        return await _dbContext.Customers.AsNoTracking()
            .OrderBy(x => x.CompanyName)
            .Select(x => new CustomerLookupDto(x.Id, x.CompanyName, x.ContactName, x.Phone))
            .ToArrayAsync(cancellationToken);
    }

    public async Task<IReadOnlyCollection<LocationLookupDto>> GetLocationsAsync(
        Guid customerId,
        CancellationToken cancellationToken = default)
    {
        return await _dbContext.Locations.AsNoTracking()
            .Where(x => x.CustomerId == customerId)
            .OrderBy(x => x.Name)
            .Select(x => new LocationLookupDto(x.Id, x.CustomerId, x.Name, x.AddressLine, x.City))
            .ToArrayAsync(cancellationToken);
    }

    public async Task<IReadOnlyCollection<AssetLookupDto>> GetAssetsAsync(
        Guid locationId,
        CancellationToken cancellationToken = default)
    {
        return await _dbContext.Assets.AsNoTracking()
            .Where(x => x.LocationId == locationId)
            .OrderBy(x => x.Brand)
            .ThenBy(x => x.Model)
            .Select(x => new AssetLookupDto(
                x.Id,
                x.LocationId,
                x.AssetType,
                x.Brand,
                x.Model,
                x.SerialNumber,
                x.AssetTag))
            .ToArrayAsync(cancellationToken);
    }

    public async Task<CustomerLookupDto> CreateCustomerAsync(
        SaveCustomerRequest request,
        CancellationToken cancellationToken = default)
    {
        var customer = new Customer();
        Apply(customer, request);
        await _dbContext.Customers.AddAsync(customer, cancellationToken);
        await _dbContext.SaveChangesAsync(cancellationToken);
        return Map(customer);
    }

    public async Task<CustomerLookupDto> UpdateCustomerAsync(
        Guid id,
        SaveCustomerRequest request,
        CancellationToken cancellationToken = default)
    {
        var customer = await _dbContext.Customers.SingleOrDefaultAsync(x => x.Id == id, cancellationToken)
            ?? throw new KeyNotFoundException("Customer not found.");

        Apply(customer, request);
        customer.UpdatedAt = DateTimeOffset.UtcNow;
        await _dbContext.SaveChangesAsync(cancellationToken);
        return Map(customer);
    }

    public async Task<LocationLookupDto> CreateLocationAsync(
        SaveLocationRequest request,
        CancellationToken cancellationToken = default)
    {
        await EnsureCustomerExistsAsync(request.CustomerId, cancellationToken);

        var location = new Location();
        Apply(location, request);
        await _dbContext.Locations.AddAsync(location, cancellationToken);
        await _dbContext.SaveChangesAsync(cancellationToken);
        return Map(location);
    }

    public async Task<LocationLookupDto> UpdateLocationAsync(
        Guid id,
        SaveLocationRequest request,
        CancellationToken cancellationToken = default)
    {
        await EnsureCustomerExistsAsync(request.CustomerId, cancellationToken);

        var location = await _dbContext.Locations.SingleOrDefaultAsync(x => x.Id == id, cancellationToken)
            ?? throw new KeyNotFoundException("Location not found.");

        Apply(location, request);
        location.UpdatedAt = DateTimeOffset.UtcNow;
        await _dbContext.SaveChangesAsync(cancellationToken);
        return Map(location);
    }

    public async Task<AssetLookupDto> CreateAssetAsync(
        SaveAssetRequest request,
        CancellationToken cancellationToken = default)
    {
        await EnsureLocationExistsAsync(request.LocationId, cancellationToken);

        var asset = new Asset();
        Apply(asset, request);
        await _dbContext.Assets.AddAsync(asset, cancellationToken);
        await _dbContext.SaveChangesAsync(cancellationToken);
        return Map(asset);
    }

    public async Task<AssetLookupDto> UpdateAssetAsync(
        Guid id,
        SaveAssetRequest request,
        CancellationToken cancellationToken = default)
    {
        await EnsureLocationExistsAsync(request.LocationId, cancellationToken);

        var asset = await _dbContext.Assets.SingleOrDefaultAsync(x => x.Id == id, cancellationToken)
            ?? throw new KeyNotFoundException("Asset not found.");

        Apply(asset, request);
        asset.UpdatedAt = DateTimeOffset.UtcNow;
        await _dbContext.SaveChangesAsync(cancellationToken);
        return Map(asset);
    }

    private async Task EnsureCustomerExistsAsync(Guid customerId, CancellationToken cancellationToken)
    {
        if (!await _dbContext.Customers.AnyAsync(x => x.Id == customerId, cancellationToken))
        {
            throw new KeyNotFoundException("Customer not found.");
        }
    }

    private async Task EnsureLocationExistsAsync(Guid locationId, CancellationToken cancellationToken)
    {
        if (!await _dbContext.Locations.AnyAsync(x => x.Id == locationId, cancellationToken))
        {
            throw new KeyNotFoundException("Location not found.");
        }
    }

    private static void Apply(Customer customer, SaveCustomerRequest request)
    {
        customer.CompanyName = Required(request.CompanyName, "Company name");
        customer.ContactName = request.ContactName.Trim();
        customer.Phone = request.Phone.Trim();
        customer.Email = request.Email.Trim();
        customer.Address = request.Address.Trim();
    }

    private static void Apply(Location location, SaveLocationRequest request)
    {
        location.CustomerId = request.CustomerId;
        location.Name = Required(request.Name, "Location name");
        location.AddressLine = Required(request.AddressLine, "Address");
        location.City = Required(request.City, "City");
        location.Notes = request.Notes.Trim();
    }

    private static void Apply(Asset asset, SaveAssetRequest request)
    {
        asset.LocationId = request.LocationId;
        asset.AssetType = Required(request.AssetType, "Asset type");
        asset.Brand = Required(request.Brand, "Brand");
        asset.Model = Required(request.Model, "Model");
        asset.SerialNumber = Required(request.SerialNumber, "Serial number");
        asset.AssetTag = request.AssetTag.Trim();
        asset.Notes = request.Notes.Trim();
    }

    private static string Required(string value, string fieldName)
    {
        var trimmed = value.Trim();
        if (string.IsNullOrWhiteSpace(trimmed))
        {
            throw new InvalidOperationException($"{fieldName} is required.");
        }

        return trimmed;
    }

    private static CustomerLookupDto Map(Customer customer)
    {
        return new CustomerLookupDto(customer.Id, customer.CompanyName, customer.ContactName, customer.Phone);
    }

    private static LocationLookupDto Map(Location location)
    {
        return new LocationLookupDto(
            location.Id,
            location.CustomerId,
            location.Name,
            location.AddressLine,
            location.City);
    }

    private static AssetLookupDto Map(Asset asset)
    {
        return new AssetLookupDto(
            asset.Id,
            asset.LocationId,
            asset.AssetType,
            asset.Brand,
            asset.Model,
            asset.SerialNumber,
            asset.AssetTag);
    }
}
