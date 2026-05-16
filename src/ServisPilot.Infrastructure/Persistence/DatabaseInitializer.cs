using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using ServisPilot.Domain.Entities;
using ServisPilot.Domain.Enums;
using ServisPilot.Infrastructure.Auth;

namespace ServisPilot.Infrastructure.Persistence;

public sealed class DatabaseInitializer
{
    private readonly ApplicationDbContext _dbContext;
    private readonly ILogger<DatabaseInitializer> _logger;

    public DatabaseInitializer(ApplicationDbContext dbContext, ILogger<DatabaseInitializer> logger)
    {
        _dbContext = dbContext;
        _logger = logger;
    }

    public async Task InitializeAsync(bool resetData, CancellationToken cancellationToken = default)
    {
        if (resetData)
        {
            _logger.LogWarning("Resetting ServisPilot database seed data.");
            await _dbContext.Database.EnsureDeletedAsync(cancellationToken);
        }

        await _dbContext.Database.MigrateAsync(cancellationToken);

        if (await _dbContext.Users.AnyAsync(cancellationToken))
        {
            return;
        }

        var now = DateTimeOffset.UtcNow;
        var team = new Team
        {
            Id = Guid.Parse("90000000-0000-0000-0000-000000000001"),
            Name = "Demo Operations Team",
            Description = "Default single-company team for on-prem demo"
        };

        var admin = new User
        {
            Id = Guid.Parse("10000000-0000-0000-0000-000000000001"),
            TeamId = team.Id,
            FullName = "Demo Admin",
            Email = "admin@demo.com",
            PasswordHash = PasswordHasher.Hash("Password123!"),
            Role = UserRole.Admin,
            CreatedAt = now.AddDays(-30),
            UpdatedAt = now.AddDays(-30)
        };

        var operations = new User
        {
            Id = Guid.Parse("10000000-0000-0000-0000-000000000002"),
            TeamId = team.Id,
            FullName = "Demo Operations",
            Email = "ops@demo.com",
            PasswordHash = PasswordHasher.Hash("Password123!"),
            Role = UserRole.Operations,
            CreatedAt = now.AddDays(-25),
            UpdatedAt = now.AddDays(-25)
        };

        var technician = new User
        {
            Id = Guid.Parse("10000000-0000-0000-0000-000000000003"),
            TeamId = team.Id,
            FullName = "Demo Technician",
            Email = "tech@demo.com",
            PasswordHash = PasswordHasher.Hash("Password123!"),
            Role = UserRole.Technician,
            CreatedAt = now.AddDays(-20),
            UpdatedAt = now.AddDays(-20)
        };

        var customer = new Customer
        {
            Id = Guid.Parse("20000000-0000-0000-0000-000000000001"),
            CompanyName = "Marmara Plaza",
            ContactName = "Ayse Yilmaz",
            Phone = "+90 532 000 00 01",
            Email = "tesis@marmaraplaza.com",
            Address = "Sisli / Istanbul",
            CreatedAt = now.AddDays(-45),
            UpdatedAt = now.AddDays(-45)
        };

        var location = new Location
        {
            Id = Guid.Parse("30000000-0000-0000-0000-000000000001"),
            CustomerId = customer.Id,
            Name = "3. Kat Toplanti Odasi",
            AddressLine = "Marmara Plaza, Kat 3",
            City = "Istanbul",
            Notes = "Yogun kullanim alani",
            CreatedAt = now.AddDays(-45),
            UpdatedAt = now.AddDays(-45)
        };

        var asset = new Asset
        {
            Id = Guid.Parse("40000000-0000-0000-0000-000000000001"),
            LocationId = location.Id,
            AssetType = "split_climate",
            Brand = "Daikin",
            Model = "FTXM50R",
            SerialNumber = "DK-FTXM-50-2024",
            AssetTag = "SP-AC-001",
            Notes = "Ic unite",
            CreatedAt = now.AddDays(-30),
            UpdatedAt = now.AddDays(-30)
        };

        var activeWorkOrder = new WorkOrder
        {
            Id = Guid.Parse("50000000-0000-0000-0000-000000000001"),
            Code = "WO-2026-0001",
            CustomerId = customer.Id,
            LocationId = location.Id,
            AssetId = asset.Id,
            Title = "Klima sogutmuyor",
            Description = "Toplanti odasinda sogutma performansi yetersiz.",
            CustomerName = customer.CompanyName,
            CustomerPhone = customer.Phone,
            LocationText = $"{location.Name} - {location.AddressLine}",
            AssetName = $"{asset.Brand} {asset.Model}",
            SerialNumber = asset.SerialNumber,
            Status = WorkOrderStatus.InProgress,
            Priority = WorkOrderPriority.High,
            Source = WorkOrderSource.Mobile,
            AssignedUserId = technician.Id,
            OpenedByUserId = operations.Id,
            CreatedByUserId = operations.Id,
            AiSummary = "3. kat toplanti odasindaki klima yetersiz sogutma sikayeti ile incelendi.",
            AiExtractedJson = """{"issueType":"cooling_failure","priority":"high"}""",
            OpenedAt = now.AddHours(-5),
            DueAt = now.AddHours(3),
            CreatedAt = now.AddHours(-5),
            UpdatedAt = now.AddHours(-2)
        };

        var backlogWorkOrder = new WorkOrder
        {
            Id = Guid.Parse("50000000-0000-0000-0000-000000000002"),
            Code = "WO-2026-0002",
            CustomerId = customer.Id,
            LocationId = location.Id,
            Title = "Aylik kombi bakimi",
            Description = "Planli periyodik bakim ziyareti.",
            CustomerName = customer.CompanyName,
            CustomerPhone = customer.Phone,
            LocationText = $"{location.Name} - {location.AddressLine}",
            Status = WorkOrderStatus.Open,
            Priority = WorkOrderPriority.Medium,
            Source = WorkOrderSource.Manual,
            OpenedByUserId = admin.Id,
            CreatedByUserId = admin.Id,
            OpenedAt = now.AddHours(-1),
            DueAt = now.AddDays(1),
            CreatedAt = now.AddHours(-1),
            UpdatedAt = now.AddHours(-1)
        };

        var events = new[]
        {
            new WorkOrderEvent
            {
                Id = Guid.Parse("60000000-0000-0000-0000-000000000001"),
                WorkOrderId = activeWorkOrder.Id,
                EventType = WorkOrderEventType.Created,
                ActorUserId = operations.Id,
                Note = "Is emri olusturuldu.",
                CreatedAt = now.AddHours(-5),
                UpdatedAt = now.AddHours(-5)
            },
            new WorkOrderEvent
            {
                Id = Guid.Parse("60000000-0000-0000-0000-000000000002"),
                WorkOrderId = activeWorkOrder.Id,
                EventType = WorkOrderEventType.Assigned,
                ActorUserId = operations.Id,
                Note = "Teknisyen atamasi yapildi.",
                CreatedAt = now.AddHours(-4),
                UpdatedAt = now.AddHours(-4)
            },
            new WorkOrderEvent
            {
                Id = Guid.Parse("60000000-0000-0000-0000-000000000003"),
                WorkOrderId = activeWorkOrder.Id,
                EventType = WorkOrderEventType.StatusChanged,
                ActorUserId = technician.Id,
                Note = "Is durumuna sahada baslandi.",
                CreatedAt = now.AddHours(-3),
                UpdatedAt = now.AddHours(-3)
            }
        };

        var extraction = new AiExtraction
        {
            Id = Guid.Parse("70000000-0000-0000-0000-000000000001"),
            WorkOrderId = activeWorkOrder.Id,
            ExtractedIssueType = "cooling_failure",
            ExtractedPriority = "high",
            ExtractedLocationText = location.Name,
            ExtractedAssetText = "Split klima ic unite",
            ExtractedRequiredParts = "filtre kontrolu",
            ExtractedFollowUpActions = "gaz seviyesi kontrol edilsin",
            SummaryText = "3. kat toplanti odasindaki klima yetersiz sogutma sikayeti ile incelendi.",
            RawJson = """{"issueType":"cooling_failure","priority":"high"}""",
            CreatedAt = now.AddHours(-2),
            UpdatedAt = now.AddHours(-2)
        };

        await _dbContext.Teams.AddAsync(team, cancellationToken);
        _dbContext.Users.AddRange(admin, operations, technician);
        await _dbContext.Customers.AddAsync(customer, cancellationToken);
        await _dbContext.Locations.AddAsync(location, cancellationToken);
        await _dbContext.Assets.AddAsync(asset, cancellationToken);
        _dbContext.WorkOrders.AddRange(activeWorkOrder, backlogWorkOrder);
        _dbContext.WorkOrderEvents.AddRange(events);
        await _dbContext.AiExtractions.AddAsync(extraction, cancellationToken);
        await _dbContext.SaveChangesAsync(cancellationToken);
    }
}
