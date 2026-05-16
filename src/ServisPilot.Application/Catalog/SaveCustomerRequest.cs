namespace ServisPilot.Application.Catalog;

public sealed record SaveCustomerRequest(
    string CompanyName,
    string ContactName,
    string Phone,
    string Email,
    string Address);
