namespace ServisPilot.Application.Catalog;

public sealed record LocationLookupDto(
    Guid Id,
    Guid CustomerId,
    string Name,
    string AddressLine,
    string City);
