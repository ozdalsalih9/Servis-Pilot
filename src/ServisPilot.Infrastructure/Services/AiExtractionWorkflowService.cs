using System.Text.Json;
using Microsoft.EntityFrameworkCore;
using ServisPilot.Application.Ai;
using ServisPilot.Application.Audit;
using ServisPilot.Domain.Entities;
using ServisPilot.Domain.Enums;
using ServisPilot.Infrastructure.Ai;
using ServisPilot.Infrastructure.Persistence;

namespace ServisPilot.Infrastructure.Services;

internal sealed class AiExtractionWorkflowService : IAiExtractionWorkflowService
{
    private readonly ApplicationDbContext _dbContext;
    private readonly IAuditService _auditService;
    private readonly ILocalAiClient _localAiClient;

    public AiExtractionWorkflowService(
        ApplicationDbContext dbContext,
        IAuditService auditService,
        ILocalAiClient localAiClient)
    {
        _dbContext = dbContext;
        _auditService = auditService;
        _localAiClient = localAiClient;
    }

    public async Task<AiExtractionDto> GenerateAsync(
        Guid workOrderId,
        Guid actorUserId,
        CancellationToken cancellationToken = default)
    {
        var workOrder = await _dbContext.WorkOrders.SingleOrDefaultAsync(x => x.Id == workOrderId, cancellationToken)
            ?? throw new KeyNotFoundException("Work order not found.");

        var latestTranscript = await _dbContext.AudioTranscripts.AsNoTracking()
            .Where(x => x.WorkOrderId == workOrderId && x.Status == "completed")
            .OrderByDescending(x => x.CreatedAt)
            .FirstOrDefaultAsync(cancellationToken);

        var notes = await _dbContext.WorkOrderNotes.AsNoTracking()
            .Where(x => x.WorkOrderId == workOrderId)
            .OrderBy(x => x.CreatedAt)
            .Select(x => x.Note)
            .ToArrayAsync(cancellationToken);

        var attachments = await _dbContext.MediaFiles.AsNoTracking()
            .Where(x => x.WorkOrderId == workOrderId)
            .OrderBy(x => x.CreatedAt)
            .Select(x => new { x.FileType, x.OriginalName })
            .ToArrayAsync(cancellationToken);

        var evidenceText = string.Join(" ", new[]
        {
            workOrder.Title,
            workOrder.Description,
            latestTranscript?.TranscriptText ?? string.Empty,
            string.Join(" ", notes)
        }).ToLowerInvariant();

        var localPayload = new LocalAiWorkOrderPayload(
            workOrder.Id.ToString(),
            workOrder.Code,
            workOrder.Title,
            workOrder.Description,
            workOrder.CustomerName,
            workOrder.LocationText,
            workOrder.AssetName,
            workOrder.SerialNumber,
            ToApiString(workOrder.Priority),
            ToApiString(workOrder.Status),
            latestTranscript?.TranscriptText,
            notes,
            attachments.Select(x => $"{x.FileType}: {x.OriginalName}").ToArray());

        LocalAiExtractionResponse? localExtraction = null;
        try
        {
            localExtraction = await _localAiClient.ExtractAsync(localPayload, cancellationToken);
        }
        catch
        {
            localExtraction = null;
        }

        var issueType = localExtraction?.IssueType ?? InferIssueType(evidenceText);
        var priority = NormalizePriority(localExtraction?.Priority) ?? ToApiString(workOrder.Priority);
        var requiredParts = localExtraction?.RequiredParts ?? InferRequiredParts(evidenceText);
        var followUpActions = localExtraction?.FollowUpActions ?? BuildFollowUpActions(workOrder, evidenceText, attachments.Length);
        var summary = localExtraction?.SummaryText ?? BuildSummary(workOrder, latestTranscript, notes);

        var rawPayload = new
        {
            issueType,
            priority,
            workOrder.LocationText,
            asset = workOrder.AssetName,
            workOrder.SerialNumber,
            requiredParts,
            followUpActions,
            summary,
            provider = localExtraction is null ? "deterministic" : "local-http",
            localModel = localExtraction?.ModelPredictions
        };
        var rawJson = JsonSerializer.Serialize(rawPayload);

        var extraction = new AiExtraction
        {
            WorkOrderId = workOrder.Id,
            SourceTranscriptId = latestTranscript?.Id,
            ExtractedIssueType = issueType,
            ExtractedPriority = priority,
            ExtractedLocationText = workOrder.LocationText,
            ExtractedAssetText = workOrder.AssetName ?? "Cihaz belirtilmedi",
            ExtractedSerialNumber = workOrder.SerialNumber,
            ExtractedRequiredParts = requiredParts,
            ExtractedFollowUpActions = followUpActions,
            SummaryText = summary,
            RawJson = rawJson
        };

        workOrder.AiSummary = summary;
        workOrder.AiExtractedJson = rawJson;
        workOrder.UpdatedAt = DateTimeOffset.UtcNow;

        await _dbContext.AiExtractions.AddAsync(extraction, cancellationToken);
        await _dbContext.WorkOrderEvents.AddAsync(new WorkOrderEvent
        {
            WorkOrderId = workOrder.Id,
            EventType = WorkOrderEventType.AiExtractionGenerated,
            ActorUserId = actorUserId,
            Note = "AI saha ozeti ve aksiyon onerileri olusturuldu."
        }, cancellationToken);
        await _dbContext.SaveChangesAsync(cancellationToken);

        await _auditService.WriteAsync(
            actorUserId,
            "workorder.ai.extraction.generated",
            nameof(AiExtraction),
            extraction.Id.ToString(),
            issueType,
            null,
            cancellationToken);

        return Map(extraction);
    }

    private static string InferIssueType(string evidenceText)
    {
        if (ContainsAny(evidenceText, "sogut", "soğut", "klima", "gaz", "kompresor", "kompresör"))
        {
            return "hvac_cooling_issue";
        }

        if (ContainsAny(evidenceText, "su", "kacak", "kaçak", "damla", "tesisat"))
        {
            return "water_leak";
        }

        if (ContainsAny(evidenceText, "elektrik", "sigorta", "voltaj", "enerji"))
        {
            return "electrical_issue";
        }

        if (ContainsAny(evidenceText, "bakim", "bakım", "periyodik", "kontrol"))
        {
            return "planned_maintenance";
        }

        return "field_service_issue";
    }

    private static string InferRequiredParts(string evidenceText)
    {
        if (ContainsAny(evidenceText, "filtre"))
        {
            return "Filtre kontrolu veya degisimi gerekebilir.";
        }

        if (ContainsAny(evidenceText, "gaz"))
        {
            return "Gaz seviyesi ve kacak kontrol ekipmani hazir bulundurulmali.";
        }

        if (ContainsAny(evidenceText, "sigorta", "elektrik"))
        {
            return "Elektrik olcum ekipmani ve uygun sarf malzemeler hazirlanmali.";
        }

        return "Saha tespitine gore parca ihtiyaci netlestirilecek.";
    }

    private static string BuildFollowUpActions(WorkOrder workOrder, string evidenceText, int attachmentCount)
    {
        var actions = new List<string>
        {
            "Musteri lokasyonunda bulgu ve uygulanan islem kayit altina alinsin."
        };

        if (workOrder.SerialNumber is null)
        {
            actions.Add("Cihaz seri numarasi sahada dogrulansin.");
        }

        if (attachmentCount == 0)
        {
            actions.Add("Servis kaniti icin fotograf veya sesli not eklensin.");
        }

        if (ContainsAny(evidenceText, "tekrar", "devam", "cozulmedi", "çözülmedi"))
        {
            actions.Add("Tekrarlayan ariza olarak takip ve kok neden kontrolu yapilsin.");
        }

        return string.Join(" ", actions);
    }

    private static string BuildSummary(WorkOrder workOrder, AudioTranscript? transcript, IReadOnlyCollection<string> notes)
    {
        var evidence = transcript?.TranscriptText;
        if (string.IsNullOrWhiteSpace(evidence) && notes.Count > 0)
        {
            evidence = notes.Last();
        }

        var basis = string.IsNullOrWhiteSpace(evidence) ? workOrder.Description : evidence;
        return $"{workOrder.CustomerName} - {workOrder.LocationText} icin \"{workOrder.Title}\" kaydi incelendi. {TrimToSentence(basis, 260)}";
    }

    private static string TrimToSentence(string value, int maxLength)
    {
        var trimmed = value.Trim();
        return trimmed.Length <= maxLength ? trimmed : $"{trimmed[..maxLength].Trim()}...";
    }

    private static bool ContainsAny(string value, params string[] terms)
    {
        return terms.Any(value.Contains);
    }

    private static string? NormalizePriority(string? priority)
    {
        if (string.IsNullOrWhiteSpace(priority))
        {
            return null;
        }

        var normalized = priority.Trim().ToLowerInvariant();
        return normalized is "low" or "medium" or "high" or "critical"
            ? normalized
            : null;
    }

    private static string ToApiString(WorkOrderPriority priority) => priority switch
    {
        WorkOrderPriority.Low => "low",
        WorkOrderPriority.Medium => "medium",
        WorkOrderPriority.High => "high",
        WorkOrderPriority.Critical => "critical",
        _ => "medium"
    };

    private static string ToApiString(WorkOrderStatus status) => status switch
    {
        WorkOrderStatus.Open => "open",
        WorkOrderStatus.InReview => "in_review",
        WorkOrderStatus.Assigned => "assigned",
        WorkOrderStatus.InProgress => "in_progress",
        WorkOrderStatus.OnHold => "on_hold",
        WorkOrderStatus.Completed => "completed",
        WorkOrderStatus.Cancelled => "cancelled",
        _ => "open"
    };

    private static AiExtractionDto Map(AiExtraction extraction)
    {
        return new AiExtractionDto(
            extraction.Id,
            extraction.WorkOrderId,
            extraction.SourceTranscriptId,
            extraction.ExtractedIssueType,
            extraction.ExtractedPriority,
            extraction.ExtractedLocationText,
            extraction.ExtractedAssetText,
            extraction.ExtractedSerialNumber,
            extraction.ExtractedRequiredParts,
            extraction.ExtractedFollowUpActions,
            extraction.SummaryText,
            extraction.RawJson,
            extraction.CreatedAt);
    }
}
