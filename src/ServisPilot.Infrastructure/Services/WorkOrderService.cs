using Microsoft.EntityFrameworkCore;
using ServisPilot.Application.Files;
using ServisPilot.Application.Audit;
using ServisPilot.Application.Ai;
using ServisPilot.Application.Notifications;
using ServisPilot.Application.WorkOrders;
using ServisPilot.Domain.Entities;
using ServisPilot.Domain.Enums;
using ServisPilot.Infrastructure.Persistence;

namespace ServisPilot.Infrastructure.Services;

internal sealed class WorkOrderService : IWorkOrderService
{
    private readonly ApplicationDbContext _dbContext;
    private readonly IAuditService _auditService;
    private readonly INotificationService _notificationService;

    public WorkOrderService(
        ApplicationDbContext dbContext,
        IAuditService auditService,
        INotificationService notificationService)
    {
        _dbContext = dbContext;
        _auditService = auditService;
        _notificationService = notificationService;
    }

    public async Task<IReadOnlyCollection<WorkOrderListItemDto>> GetListAsync(
        string? search,
        string? status,
        string? priority,
        Guid? assignedUserId,
        CancellationToken cancellationToken = default)
    {
        var query = _dbContext.WorkOrders.AsNoTracking().AsQueryable();

        if (!string.IsNullOrWhiteSpace(search))
        {
            var normalizedSearch = search.Trim().ToLowerInvariant();
            query = query.Where(x =>
                x.Title.ToLower().Contains(normalizedSearch) ||
                x.CustomerName.ToLower().Contains(normalizedSearch) ||
                x.LocationText.ToLower().Contains(normalizedSearch) ||
                (x.AssetName != null && x.AssetName.ToLower().Contains(normalizedSearch)));
        }

        if (TryParseStatus(status, out var parsedStatus))
        {
            query = query.Where(x => x.Status == parsedStatus);
        }

        if (TryParsePriority(priority, out var parsedPriority))
        {
            query = query.Where(x => x.Priority == parsedPriority);
        }

        if (assignedUserId.HasValue)
        {
            query = query.Where(x => x.AssignedUserId == assignedUserId.Value);
        }

        var workOrders = await query
            .OrderByDescending(x => x.OpenedAt)
            .ToListAsync(cancellationToken);

        var assignedUserIds = workOrders
            .Where(x => x.AssignedUserId.HasValue)
            .Select(x => x.AssignedUserId!.Value)
            .Distinct()
            .ToList();

        var userMap = await _dbContext.Users
            .Where(x => assignedUserIds.Contains(x.Id))
            .ToDictionaryAsync(x => x.Id, x => x.FullName, cancellationToken);

        return workOrders
            .Select(x => MapListItem(x, userMap))
            .ToArray();
    }

    public async Task<WorkOrderDetailDto?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default)
    {
        var workOrder = await _dbContext.WorkOrders.AsNoTracking()
            .SingleOrDefaultAsync(x => x.Id == id, cancellationToken);

        if (workOrder is null)
        {
            return null;
        }

        return await MapDetailAsync(workOrder, cancellationToken);
    }

    public async Task<WorkOrderDetailDto> CreateAsync(
        CreateWorkOrderRequest request,
        Guid openedByUserId,
        CancellationToken cancellationToken = default)
    {
        var customer = await _dbContext.Customers.SingleOrDefaultAsync(x => x.Id == request.CustomerId, cancellationToken)
            ?? throw new KeyNotFoundException("Customer not found.");

        var location = await _dbContext.Locations.SingleOrDefaultAsync(x => x.Id == request.LocationId, cancellationToken)
            ?? throw new KeyNotFoundException("Location not found.");

        if (location.CustomerId != customer.Id)
        {
            throw new InvalidOperationException("Location does not belong to selected customer.");
        }

        Asset? asset = null;
        if (request.AssetId.HasValue)
        {
            asset = await _dbContext.Assets.SingleOrDefaultAsync(x => x.Id == request.AssetId.Value, cancellationToken)
                ?? throw new KeyNotFoundException("Asset not found.");

            if (asset.LocationId != location.Id)
            {
                throw new InvalidOperationException("Asset does not belong to selected location.");
            }
        }

        var now = DateTimeOffset.UtcNow;
        var workOrder = new WorkOrder
        {
            Code = await GenerateNextCodeAsync(cancellationToken),
            CustomerId = customer.Id,
            LocationId = location.Id,
            AssetId = asset?.Id,
            Title = request.Title.Trim(),
            Description = request.Description.Trim(),
            CustomerName = customer.CompanyName,
            CustomerPhone = customer.Phone,
            LocationText = $"{location.Name} - {location.AddressLine}",
            AssetName = asset is null ? null : $"{asset.Brand} {asset.Model}",
            SerialNumber = asset?.SerialNumber,
            Priority = ParsePriority(request.Priority),
            Status = WorkOrderStatus.Open,
            Source = WorkOrderSource.Mobile,
            OpenedByUserId = openedByUserId,
            CreatedByUserId = openedByUserId,
            OpenedAt = now,
            DueAt = request.DueAt?.ToUniversalTime()
        };

        await _dbContext.WorkOrders.AddAsync(workOrder, cancellationToken);
        await _dbContext.WorkOrderEvents.AddAsync(new WorkOrderEvent
        {
            WorkOrderId = workOrder.Id,
            EventType = WorkOrderEventType.Created,
            ActorUserId = openedByUserId,
            Note = "Is emri olusturuldu."
        }, cancellationToken);

        await _dbContext.SaveChangesAsync(cancellationToken);

        await _auditService.WriteAsync(
            openedByUserId,
            "workorder.created",
            nameof(WorkOrder),
            workOrder.Id.ToString(),
            workOrder.Code,
            null,
            cancellationToken);

        return await MapDetailAsync(workOrder, cancellationToken);
    }

    public async Task<WorkOrderDetailDto> AssignAsync(
        Guid id,
        AssignWorkOrderRequest request,
        Guid actorUserId,
        CancellationToken cancellationToken = default)
    {
        var workOrder = await GetWorkOrderAsync(id, cancellationToken);
        var assignedUser = await _dbContext.Users.SingleOrDefaultAsync(x => x.Id == request.AssignedUserId, cancellationToken)
            ?? throw new KeyNotFoundException("Assigned user not found.");

        workOrder.AssignedUserId = request.AssignedUserId;
        workOrder.Status = WorkOrderStatus.Assigned;

        await _dbContext.WorkOrderEvents.AddAsync(new WorkOrderEvent
        {
            WorkOrderId = workOrder.Id,
            EventType = WorkOrderEventType.Assigned,
            ActorUserId = actorUserId,
            Note = $"{assignedUser.FullName} atanmistir."
        }, cancellationToken);
        await _notificationService.NotifyWorkOrderAssignedAsync(
            assignedUser.Id,
            workOrder.Id,
            workOrder.Code,
            workOrder.Title,
            workOrder.CustomerName,
            workOrder.LocationText,
            ToApiString(workOrder.Priority),
            cancellationToken);

        await _dbContext.SaveChangesAsync(cancellationToken);

        await _auditService.WriteAsync(
            actorUserId,
            "workorder.assigned",
            nameof(WorkOrder),
            workOrder.Id.ToString(),
            assignedUser.FullName,
            null,
            cancellationToken);

        return await MapDetailAsync(workOrder, cancellationToken);
    }

    public async Task<WorkOrderEventDto> AddNoteAsync(
        Guid id,
        AddWorkOrderNoteRequest request,
        Guid actorUserId,
        CancellationToken cancellationToken = default)
    {
        var trimmedNote = request.Note.Trim();
        if (string.IsNullOrWhiteSpace(trimmedNote))
        {
            throw new InvalidOperationException("Note cannot be empty.");
        }

        var workOrder = await GetWorkOrderAsync(id, cancellationToken);
        var note = new WorkOrderNote
        {
            WorkOrderId = workOrder.Id,
            CreatedByUserId = actorUserId,
            Note = trimmedNote
        };

        var timelineEvent = new WorkOrderEvent
        {
            WorkOrderId = workOrder.Id,
            EventType = WorkOrderEventType.NoteAdded,
            ActorUserId = actorUserId,
            Note = trimmedNote
        };

        await _dbContext.WorkOrderNotes.AddAsync(note, cancellationToken);
        await _dbContext.WorkOrderEvents.AddAsync(timelineEvent, cancellationToken);
        await _dbContext.SaveChangesAsync(cancellationToken);

        await _auditService.WriteAsync(
            actorUserId,
            "workorder.note.added",
            nameof(WorkOrder),
            workOrder.Id.ToString(),
            "Note added to work order.",
            null,
            cancellationToken);

        return await MapTimelineEventAsync(timelineEvent, cancellationToken);
    }

    public async Task<IReadOnlyCollection<WorkOrderEventDto>> GetTimelineAsync(
        Guid id,
        CancellationToken cancellationToken = default)
    {
        var exists = await _dbContext.WorkOrders.AnyAsync(x => x.Id == id, cancellationToken);
        if (!exists)
        {
            throw new KeyNotFoundException("Work order not found.");
        }

        return await BuildTimelineAsync(id, cancellationToken);
    }

    public async Task DeleteAsync(
        Guid id,
        Guid actorUserId,
        CancellationToken cancellationToken = default)
    {
        var workOrder = await GetWorkOrderAsync(id, cancellationToken);
        var auditDetail = $"{workOrder.Code} - {workOrder.Title}";

        _dbContext.WorkOrders.Remove(workOrder);
        await _dbContext.SaveChangesAsync(cancellationToken);

        await _auditService.WriteAsync(
            actorUserId,
            "workorder.deleted",
            nameof(WorkOrder),
            id.ToString(),
            auditDetail,
            null,
            cancellationToken);
    }

    public async Task<WorkOrderDetailDto> UpdateStatusAsync(
        Guid id,
        UpdateWorkOrderStatusRequest request,
        Guid actorUserId,
        CancellationToken cancellationToken = default)
    {
        var workOrder = await GetWorkOrderAsync(id, cancellationToken);
        workOrder.Status = ParseStatus(request.Status);

        await _dbContext.WorkOrderEvents.AddAsync(new WorkOrderEvent
        {
            WorkOrderId = workOrder.Id,
            EventType = WorkOrderEventType.StatusChanged,
            ActorUserId = actorUserId,
            Note = $"Durum {ToApiString(workOrder.Status)} olarak guncellendi."
        }, cancellationToken);

        await _dbContext.SaveChangesAsync(cancellationToken);

        await _auditService.WriteAsync(
            actorUserId,
            "workorder.status.changed",
            nameof(WorkOrder),
            workOrder.Id.ToString(),
            ToApiString(workOrder.Status),
            null,
            cancellationToken);

        return await MapDetailAsync(workOrder, cancellationToken);
    }

    public async Task<WorkOrderDetailDto> CloseAsync(
        Guid id,
        CloseWorkOrderRequest request,
        Guid actorUserId,
        CancellationToken cancellationToken = default)
    {
        var workOrder = await GetWorkOrderAsync(id, cancellationToken);
        workOrder.Status = WorkOrderStatus.Completed;
        workOrder.ClosedAt = DateTimeOffset.UtcNow;

        await _dbContext.WorkOrderEvents.AddAsync(new WorkOrderEvent
        {
            WorkOrderId = workOrder.Id,
            EventType = WorkOrderEventType.Closed,
            ActorUserId = actorUserId,
            Note = $"{request.ResolutionCode}: {request.ClosingNote}"
        }, cancellationToken);

        await _dbContext.SaveChangesAsync(cancellationToken);

        await _auditService.WriteAsync(
            actorUserId,
            "workorder.closed",
            nameof(WorkOrder),
            workOrder.Id.ToString(),
            request.ResolutionCode,
            null,
            cancellationToken);

        return await MapDetailAsync(workOrder, cancellationToken);
    }

    private async Task<WorkOrder> GetWorkOrderAsync(Guid id, CancellationToken cancellationToken)
    {
        return await _dbContext.WorkOrders.SingleOrDefaultAsync(x => x.Id == id, cancellationToken)
            ?? throw new KeyNotFoundException("Work order not found.");
    }

    private WorkOrderListItemDto MapListItem(WorkOrder workOrder, IReadOnlyDictionary<Guid, string> userMap)
    {
        var assignedTechnicianName = workOrder.AssignedUserId.HasValue
            && userMap.TryGetValue(workOrder.AssignedUserId.Value, out var fullName)
            ? fullName
            : null;

        return new WorkOrderListItemDto(
            workOrder.Id,
            workOrder.Title,
            workOrder.CustomerName,
            workOrder.LocationText,
            ToApiString(workOrder.Status),
            ToApiString(workOrder.Priority),
            assignedTechnicianName,
            workOrder.OpenedAt,
            workOrder.DueAt);
    }

    private async Task<WorkOrderDetailDto> MapDetailAsync(WorkOrder workOrder, CancellationToken cancellationToken)
    {
        string? assignedTechnicianName = null;
        if (workOrder.AssignedUserId.HasValue)
        {
            assignedTechnicianName = await _dbContext.Users
                .Where(x => x.Id == workOrder.AssignedUserId.Value)
                .Select(x => x.FullName)
                .SingleOrDefaultAsync(cancellationToken);
        }

        var aiSummary = await _dbContext.AiExtractions.AsNoTracking()
            .Where(x => x.WorkOrderId == workOrder.Id)
            .OrderByDescending(x => x.CreatedAt)
            .Select(x => new AiSummaryDto(
                x.ExtractedIssueType,
                x.ExtractedPriority,
                x.ExtractedAssetText,
                x.SummaryText,
                x.ExtractedRequiredParts,
                x.ExtractedFollowUpActions))
            .FirstOrDefaultAsync(cancellationToken);

        var events = await BuildTimelineAsync(workOrder.Id, cancellationToken);
        var latestReport = await _dbContext.ServiceReports.AsNoTracking()
            .Where(x => x.WorkOrderId == workOrder.Id)
            .OrderByDescending(x => x.CreatedAt)
            .Select(x => new ServiceReportDto(
                x.Id,
                x.WorkOrderId,
                x.SourceExtractionId,
                x.ReportText,
                x.Status,
                x.GeneratedByUserId,
                x.ApprovedByUserId,
                x.ApprovedAt,
                x.CreatedAt,
                x.UpdatedAt))
            .FirstOrDefaultAsync(cancellationToken);

        var attachments = await _dbContext.MediaFiles.AsNoTracking()
            .Where(x => x.WorkOrderId == workOrder.Id)
            .OrderByDescending(x => x.CreatedAt)
            .Select(x => new AttachmentDto(
                x.Id,
                x.WorkOrderId,
                ToApiString(x.FileType),
                x.OriginalName,
                x.ContentType,
                x.SizeBytes,
                x.UploadedByUserId,
                x.CreatedAt))
            .ToArrayAsync(cancellationToken);

        return new WorkOrderDetailDto(
            workOrder.Id,
            workOrder.CustomerId,
            workOrder.LocationId,
            workOrder.AssetId,
            workOrder.Title,
            workOrder.Description,
            workOrder.CustomerName,
            workOrder.LocationText,
            ToApiString(workOrder.Status),
            ToApiString(workOrder.Priority),
            ToApiString(workOrder.Source),
            workOrder.AssignedUserId,
            assignedTechnicianName,
            workOrder.OpenedByUserId,
            workOrder.OpenedAt,
            workOrder.DueAt,
            workOrder.ClosedAt,
            aiSummary,
            latestReport,
            events,
            attachments);
    }

    private async Task<string> GenerateNextCodeAsync(CancellationToken cancellationToken)
    {
        var prefix = $"WO-{DateTime.UtcNow:yyyy}-";
        var lastCode = await _dbContext.WorkOrders
            .Where(x => x.Code.StartsWith(prefix))
            .OrderByDescending(x => x.Code)
            .Select(x => x.Code)
            .FirstOrDefaultAsync(cancellationToken);

        var nextNumber = 1;
        if (!string.IsNullOrWhiteSpace(lastCode))
        {
            var numericPart = lastCode[prefix.Length..];
            if (int.TryParse(numericPart, out var parsed))
            {
                nextNumber = parsed + 1;
            }
        }

        return $"{prefix}{nextNumber:0000}";
    }

    private async Task<IReadOnlyCollection<WorkOrderEventDto>> BuildTimelineAsync(
        Guid workOrderId,
        CancellationToken cancellationToken)
    {
        var events = await _dbContext.WorkOrderEvents.AsNoTracking()
            .Where(x => x.WorkOrderId == workOrderId)
            .OrderByDescending(x => x.CreatedAt)
            .ToListAsync(cancellationToken);

        var actorIds = events
            .Where(x => x.ActorUserId.HasValue)
            .Select(x => x.ActorUserId!.Value)
            .Distinct()
            .ToList();

        var actorMap = await _dbContext.Users.AsNoTracking()
            .Where(x => actorIds.Contains(x.Id))
            .ToDictionaryAsync(x => x.Id, x => x.FullName, cancellationToken);

        return events
            .Select(x => new WorkOrderEventDto(
                x.Id,
                ToApiString(x.EventType),
                x.ActorUserId,
                x.ActorUserId.HasValue && actorMap.TryGetValue(x.ActorUserId.Value, out var actorName) ? actorName : null,
                x.Note,
                x.CreatedAt))
            .ToArray();
    }

    private async Task<WorkOrderEventDto> MapTimelineEventAsync(
        WorkOrderEvent workOrderEvent,
        CancellationToken cancellationToken)
    {
        string? actorName = null;
        if (workOrderEvent.ActorUserId.HasValue)
        {
            actorName = await _dbContext.Users.AsNoTracking()
                .Where(x => x.Id == workOrderEvent.ActorUserId.Value)
                .Select(x => x.FullName)
                .SingleOrDefaultAsync(cancellationToken);
        }

        return new WorkOrderEventDto(
            workOrderEvent.Id,
            ToApiString(workOrderEvent.EventType),
            workOrderEvent.ActorUserId,
            actorName,
            workOrderEvent.Note,
            workOrderEvent.CreatedAt);
    }

    private static bool TryParseStatus(string? value, out WorkOrderStatus status)
    {
        status = default;
        return value is not null && Enum.TryParse(NormalizeEnumValue(value), true, out status);
    }

    private static bool TryParsePriority(string? value, out WorkOrderPriority priority)
    {
        priority = default;
        return value is not null && Enum.TryParse(NormalizeEnumValue(value), true, out priority);
    }

    private static WorkOrderStatus ParseStatus(string value)
    {
        if (Enum.TryParse<WorkOrderStatus>(NormalizeEnumValue(value), true, out var parsed))
        {
            return parsed;
        }

        throw new InvalidOperationException("Invalid work order status.");
    }

    private static WorkOrderPriority ParsePriority(string value)
    {
        if (Enum.TryParse<WorkOrderPriority>(NormalizeEnumValue(value), true, out var parsed))
        {
            return parsed;
        }

        throw new InvalidOperationException("Invalid work order priority.");
    }

    private static string NormalizeEnumValue(string value)
    {
        return value.Replace("-", string.Empty).Replace("_", string.Empty).Trim();
    }

    private static string ToApiString(WorkOrderStatus status) => status switch
    {
        WorkOrderStatus.Open => "open",
        WorkOrderStatus.InReview => "in_review",
        WorkOrderStatus.Assigned => "assigned",
        WorkOrderStatus.InProgress => "in_progress",
        WorkOrderStatus.OnHold => "on_hold",
        WorkOrderStatus.Completed => "completed",
        WorkOrderStatus.Cancelled => "cancelled",
        _ => throw new ArgumentOutOfRangeException(nameof(status), status, null)
    };

    private static string ToApiString(WorkOrderPriority priority) => priority switch
    {
        WorkOrderPriority.Low => "low",
        WorkOrderPriority.Medium => "medium",
        WorkOrderPriority.High => "high",
        WorkOrderPriority.Critical => "critical",
        _ => throw new ArgumentOutOfRangeException(nameof(priority), priority, null)
    };

    private static string ToApiString(WorkOrderSource source) => source switch
    {
        WorkOrderSource.Manual => "manual",
        WorkOrderSource.Mobile => "mobile",
        WorkOrderSource.AiGenerated => "ai_generated",
        _ => throw new ArgumentOutOfRangeException(nameof(source), source, null)
    };

    private static string ToApiString(WorkOrderEventType eventType) => eventType switch
    {
        WorkOrderEventType.Created => "created",
        WorkOrderEventType.Assigned => "assigned",
        WorkOrderEventType.StatusChanged => "status_changed",
        WorkOrderEventType.NoteAdded => "note_added",
        WorkOrderEventType.AttachmentAdded => "attachment_added",
        WorkOrderEventType.Closed => "closed",
        WorkOrderEventType.AudioTranscribed => "audio_transcribed",
        WorkOrderEventType.AiExtractionGenerated => "ai_extraction_generated",
        WorkOrderEventType.ReportDraftGenerated => "report_draft_generated",
        WorkOrderEventType.ReportApproved => "report_approved",
        _ => throw new ArgumentOutOfRangeException(nameof(eventType), eventType, null)
    };

    private static string ToApiString(MediaFileType fileType) => fileType switch
    {
        MediaFileType.Image => "image",
        MediaFileType.Audio => "audio",
        MediaFileType.Pdf => "pdf",
        _ => throw new ArgumentOutOfRangeException(nameof(fileType), fileType, null)
    };
}
