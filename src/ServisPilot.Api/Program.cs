using Microsoft.AspNetCore.Diagnostics.HealthChecks;
using Microsoft.AspNetCore.HttpOverrides;
using System.Text.Json;
using ServisPilot.Application.Development;
using ServisPilot.Infrastructure;
using ServisPilot.Infrastructure.Persistence;
using ServisPilot.Infrastructure.Security;

var builder = WebApplication.CreateBuilder(args);
const string LocalWebClientCorsPolicy = "LocalWebClient";

var securityOptions = builder.Configuration
    .GetSection(AppSecurityOptions.SectionName)
    .Get<AppSecurityOptions>()
    ?? new AppSecurityOptions();

builder.Services.AddControllers();
builder.Services.AddProblemDetails();
builder.Services.AddCors(options =>
{
    options.AddPolicy(LocalWebClientCorsPolicy, policy =>
    {
        policy
            .SetIsOriginAllowed(origin =>
            {
                if (!Uri.TryCreate(origin, UriKind.Absolute, out var uri))
                {
                    return false;
                }

                return uri.Scheme is "http" or "https"
                    && (string.Equals(uri.Host, "localhost", StringComparison.OrdinalIgnoreCase)
                        || string.Equals(uri.Host, "127.0.0.1", StringComparison.OrdinalIgnoreCase));
            })
            .AllowAnyHeader()
            .AllowAnyMethod();
    });
});
builder.Services.AddInfrastructure(builder.Configuration);

if (securityOptions.TrustForwardedHeaders)
{
    builder.Services.Configure<ForwardedHeadersOptions>(options =>
    {
        options.ForwardedHeaders =
            ForwardedHeaders.XForwardedFor |
            ForwardedHeaders.XForwardedProto |
            ForwardedHeaders.XForwardedHost;
        options.ForwardLimit = 2;
        options.KnownNetworks.Clear();
        options.KnownProxies.Clear();
    });
}

var app = builder.Build();
var appSecurity = app.Services.GetRequiredService<AppSecurityOptions>();

await using (var scope = app.Services.CreateAsyncScope())
{
    var databaseInitializer = scope.ServiceProvider.GetRequiredService<DatabaseInitializer>();
    await databaseInitializer.InitializeAsync(resetData: false);
}

app.UseExceptionHandler();

if (appSecurity.TrustForwardedHeaders)
{
    app.UseForwardedHeaders();
}

if (!app.Environment.IsDevelopment() && appSecurity.EnableHsts)
{
    app.UseHsts();
}

if (appSecurity.RequireHttps)
{
    app.UseHttpsRedirection();
}

app.UseCors(LocalWebClientCorsPolicy);

app.Use(async (context, next) =>
{
    context.Response.Headers["X-Content-Type-Options"] = "nosniff";
    context.Response.Headers["X-Frame-Options"] = "DENY";
    context.Response.Headers["Referrer-Policy"] = "no-referrer";

    await next();
});

app.UseAuthentication();
app.UseAuthorization();

var healthOptions = new HealthCheckOptions
{
    ResponseWriter = async (context, report) =>
    {
        context.Response.ContentType = "application/json";

        var payload = new
        {
            status = report.Status.ToString().ToLowerInvariant(),
            service = "ServisPilot.Api",
            utcNow = DateTimeOffset.UtcNow,
            checks = report.Entries.ToDictionary(
                entry => entry.Key,
                entry => new
                {
                    status = entry.Value.Status.ToString().ToLowerInvariant(),
                    description = entry.Value.Description
                })
        };

        await context.Response.WriteAsync(JsonSerializer.Serialize(payload));
    }
};

app.MapGet("/health/live", () => Results.Ok(new
{
    status = "healthy",
    service = "ServisPilot.Api",
    utcNow = DateTimeOffset.UtcNow
}));
app.MapHealthChecks("/health/ready", healthOptions);
app.MapHealthChecks("/health", healthOptions);

if (app.Environment.IsDevelopment())
{
    app.MapPost("/api/dev/seed", async (
        IDevSeedService devSeedService,
        CancellationToken cancellationToken) =>
    {
        await devSeedService.SeedAsync(cancellationToken);
        return Results.Ok(new { status = "seeded" });
    });
}

app.MapControllers();

app.Run();
