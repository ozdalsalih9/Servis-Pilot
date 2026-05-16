namespace ServisPilot.Application.Development;

public interface IDevSeedService
{
    Task SeedAsync(CancellationToken cancellationToken = default);
}
