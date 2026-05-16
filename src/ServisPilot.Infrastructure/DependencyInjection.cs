using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Diagnostics.HealthChecks;
using Microsoft.Extensions.Options;
using System.IO;
using ServisPilot.Application.Ai;
using ServisPilot.Application.Audit;
using ServisPilot.Application.Auth;
using ServisPilot.Application.Catalog;
using ServisPilot.Application.Development;
using ServisPilot.Application.Files;
using ServisPilot.Application.Notifications;
using ServisPilot.Application.WorkOrders;
using ServisPilot.Application.Users;
using ServisPilot.Infrastructure.Ai;
using ServisPilot.Infrastructure.Auth;
using ServisPilot.Infrastructure.Health;
using ServisPilot.Infrastructure.Persistence;
using ServisPilot.Infrastructure.Security;
using ServisPilot.Infrastructure.Services;
using ServisPilot.Infrastructure.Storage;

namespace ServisPilot.Infrastructure;

public static class DependencyInjection
{
    public static IServiceCollection AddInfrastructure(this IServiceCollection services, IConfiguration configuration)
    {
        services.AddSingleton<IValidateOptions<JwtOptions>, JwtOptionsValidator>();
        services.AddOptions<JwtOptions>()
            .Bind(configuration.GetSection(JwtOptions.SectionName))
            .ValidateOnStart();
        services.AddSingleton(sp => sp.GetRequiredService<IOptions<JwtOptions>>().Value);

        services.AddSingleton<IValidateOptions<FileStorageOptions>, FileStorageOptionsValidator>();
        services.AddOptions<FileStorageOptions>()
            .Bind(configuration.GetSection(FileStorageOptions.SectionName))
            .ValidateOnStart();
        services.AddSingleton(sp => sp.GetRequiredService<IOptions<FileStorageOptions>>().Value);

        services.AddSingleton<IValidateOptions<DataProtectionPersistenceOptions>, DataProtectionOptionsValidator>();
        services.AddOptions<DataProtectionPersistenceOptions>()
            .Bind(configuration.GetSection(DataProtectionPersistenceOptions.SectionName))
            .ValidateOnStart();
        services.AddSingleton(sp => sp.GetRequiredService<IOptions<DataProtectionPersistenceOptions>>().Value);

        services.AddSingleton<IValidateOptions<AppSecurityOptions>, AppSecurityOptionsValidator>();
        services.AddOptions<AppSecurityOptions>()
            .Bind(configuration.GetSection(AppSecurityOptions.SectionName))
            .ValidateOnStart();
        services.AddSingleton(sp => sp.GetRequiredService<IOptions<AppSecurityOptions>>().Value);

        services.AddOptions<OpenAiTranscriptionOptions>()
            .Bind(configuration.GetSection(OpenAiTranscriptionOptions.SectionName));
        services.AddOptions<LocalAiOptions>()
            .Bind(configuration.GetSection(LocalAiOptions.SectionName));
        services.AddScoped<DatabaseInitializer>();

        var connectionString = configuration.GetConnectionString("DefaultConnection")
            ?? configuration["SERVISPILOT_DB"];

        if (string.IsNullOrWhiteSpace(connectionString))
        {
            throw new InvalidOperationException("ConnectionStrings:DefaultConnection must be configured.");
        }

        var dataProtectionOptions = configuration
            .GetSection(DataProtectionPersistenceOptions.SectionName)
            .Get<DataProtectionPersistenceOptions>()
            ?? throw new InvalidOperationException("DataProtection configuration must be provided.");

        if (string.IsNullOrWhiteSpace(dataProtectionOptions.KeysPath))
        {
            throw new InvalidOperationException("DataProtection:KeysPath must be configured.");
        }

        Directory.CreateDirectory(dataProtectionOptions.KeysPath);

        services.AddDataProtection()
            .SetApplicationName(dataProtectionOptions.ApplicationName)
            .PersistKeysToFileSystem(new DirectoryInfo(dataProtectionOptions.KeysPath));

        services.AddDbContext<ApplicationDbContext>(options =>
            options.UseNpgsql(connectionString));

        services.AddScoped<IAuthService, AuthService>();
        services.AddScoped<IWorkOrderService, WorkOrderService>();
        services.AddScoped<ICatalogService, CatalogService>();
        services.AddScoped<IUserDirectoryService, UserDirectoryService>();
        services.AddScoped<IUserManagementService, UserManagementService>();
        services.AddScoped<IDevSeedService, DevSeedService>();
        services.AddScoped<IAuditService, AuditService>();
        services.AddScoped<INotificationService, NotificationService>();
        services.AddScoped<IAttachmentService, AttachmentService>();
        var transcriptionProvider = configuration[$"{OpenAiTranscriptionOptions.SectionName}:Provider"];
        if (string.Equals(transcriptionProvider, "openai", StringComparison.OrdinalIgnoreCase))
        {
            services.AddHttpClient<IAudioTranscriptionService, OpenAiAudioTranscriptionService>();
        }
        else if (string.Equals(transcriptionProvider, "local-http", StringComparison.OrdinalIgnoreCase))
        {
            services.AddHttpClient<IAudioTranscriptionService, LocalHttpAudioTranscriptionService>();
        }
        else
        {
            services.AddScoped<IAudioTranscriptionService, NullAudioTranscriptionService>();
        }
        services.AddHttpClient<ILocalAiClient, LocalAiClient>();
        services.AddScoped<IAiExtractionService, NullAiExtractionService>();
        services.AddScoped<IServiceReportDraftService, NullServiceReportDraftService>();
        services.AddScoped<ITranscriptWorkflowService, TranscriptWorkflowService>();
        services.AddScoped<IAiExtractionWorkflowService, AiExtractionWorkflowService>();
        services.AddScoped<IServiceReportWorkflowService, ServiceReportWorkflowService>();
        services.AddScoped<IFileStorageService, LocalFileStorageService>();
        services.AddScoped<ITokenService, SimpleJwtTokenService>();
        services.AddScoped<SimpleJwtTokenService>();
        services.AddHealthChecks()
            .AddCheck<DatabaseConnectivityHealthCheck>("database", failureStatus: HealthStatus.Unhealthy)
            .AddCheck<FileStorageHealthCheck>("storage", failureStatus: HealthStatus.Unhealthy);

        services
            .AddAuthentication("Bearer")
            .AddScheme<AuthenticationSchemeOptions, SimpleJwtAuthenticationHandler>("Bearer", _ => { });

        services.AddAuthorization(options =>
        {
            options.AddPolicy(AuthorizationPolicies.WorkOrderRead, policy =>
                policy.RequireRole("admin", "operations", "technician"));
            options.AddPolicy(AuthorizationPolicies.WorkOrderCreate, policy =>
                policy.RequireRole("admin", "operations"));
            options.AddPolicy(AuthorizationPolicies.WorkOrderAssignment, policy =>
                policy.RequireRole("admin", "operations"));
            options.AddPolicy(AuthorizationPolicies.WorkOrderWorkflowWrite, policy =>
                policy.RequireRole("admin", "operations", "technician"));
            options.AddPolicy(AuthorizationPolicies.AttachmentAccess, policy =>
                policy.RequireRole("admin", "operations", "technician"));
        });

        return services;
    }
}
