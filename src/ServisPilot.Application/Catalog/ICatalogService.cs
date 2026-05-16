namespace ServisPilot.Application.Catalog;

public interface ICatalogService
{
    Task<IReadOnlyCollection<CustomerLookupDto>> GetCustomersAsync(CancellationToken cancellationToken = default);

    Task<IReadOnlyCollection<LocationLookupDto>> GetLocationsAsync(
        Guid customerId,
        CancellationToken cancellationToken = default);

    Task<IReadOnlyCollection<AssetLookupDto>> GetAssetsAsync(
        Guid locationId,
        CancellationToken cancellationToken = default);

    Task<CustomerLookupDto> CreateCustomerAsync(
        SaveCustomerRequest request,
        CancellationToken cancellationToken = default);

    Task<CustomerLookupDto> UpdateCustomerAsync(
        Guid id,
        SaveCustomerRequest request,
        CancellationToken cancellationToken = default);

    Task<LocationLookupDto> CreateLocationAsync(
        SaveLocationRequest request,
        CancellationToken cancellationToken = default);

    Task<LocationLookupDto> UpdateLocationAsync(
        Guid id,
        SaveLocationRequest request,
        CancellationToken cancellationToken = default);

    Task<AssetLookupDto> CreateAssetAsync(
        SaveAssetRequest request,
        CancellationToken cancellationToken = default);

    Task<AssetLookupDto> UpdateAssetAsync(
        Guid id,
        SaveAssetRequest request,
        CancellationToken cancellationToken = default);
}
