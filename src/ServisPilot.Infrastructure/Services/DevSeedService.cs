using ServisPilot.Application.Development;
using ServisPilot.Infrastructure.Persistence;

namespace ServisPilot.Infrastructure.Services;

internal sealed class DevSeedService : IDevSeedService
{
    private readonly DatabaseInitializer _databaseInitializer;

    public DevSeedService(DatabaseInitializer databaseInitializer)
    {
        _databaseInitializer = databaseInitializer;
    }

    public Task SeedAsync(CancellationToken cancellationToken = default)
    {
        return _databaseInitializer.InitializeAsync(resetData: true, cancellationToken);
    }
}
