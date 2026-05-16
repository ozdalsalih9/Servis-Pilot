namespace ServisPilot.Application.Catalog;

public sealed record SaveLocationRequest(
    Guid CustomerId,
    string Name,
    string AddressLine,
    string City,
    string Notes);
