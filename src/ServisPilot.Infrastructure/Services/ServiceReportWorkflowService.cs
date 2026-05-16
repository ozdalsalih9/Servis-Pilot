using System.Text;
using Microsoft.EntityFrameworkCore;
using ServisPilot.Application.Ai;
using ServisPilot.Application.Audit;
using ServisPilot.Domain.Entities;
using ServisPilot.Domain.Enums;
using ServisPilot.Infrastructure.Ai;
using ServisPilot.Infrastructure.Persistence;

namespace ServisPilot.Infrastructure.Services;

internal sealed class ServiceReportWorkflowService : IServiceReportWorkflowService
{
    private readonly ApplicationDbContext _dbContext;
    private readonly IAuditService _auditService;
    private readonly ILocalAiClient _localAiClient;

    public ServiceReportWorkflowService(
        ApplicationDbContext dbContext,
        IAuditService auditService,
        ILocalAiClient localAiClient)
    {
        _dbContext = dbContext;
        _auditService = auditService;
        _localAiClient = localAiClient;
    }

    public async Task<ServiceReportDto> CreateDraftAsync(
        Guid workOrderId,
        Guid actorUserId,
        CancellationToken cancellationToken = default)
    {
        var workOrder = await _dbContext.WorkOrders.SingleOrDefaultAsync(x => x.Id == workOrderId, cancellationToken)
            ?? throw new KeyNotFoundException("Work order not found.");

        var latestExtraction = await _dbContext.AiExtractions.AsNoTracking()
            .Where(x => x.WorkOrderId == workOrderId)
            .OrderByDescending(x => x.CreatedAt)
            .FirstOrDefaultAsync(cancellationToken);

        var report = new ServiceReport
        {
            WorkOrderId = workOrder.Id,
            SourceExtractionId = latestExtraction?.Id,
            ReportText = await BuildReportTextAsync(workOrder, latestExtraction, cancellationToken),
            Status = "draft",
            GeneratedByUserId = actorUserId
        };

        await _dbContext.ServiceReports.AddAsync(report, cancellationToken);
        await _dbContext.WorkOrderEvents.AddAsync(new WorkOrderEvent
        {
            WorkOrderId = workOrder.Id,
            EventType = WorkOrderEventType.ReportDraftGenerated,
            ActorUserId = actorUserId,
            Note = "Servis raporu taslagi olusturuldu."
        }, cancellationToken);
        await _dbContext.SaveChangesAsync(cancellationToken);

        await _auditService.WriteAsync(
            actorUserId,
            "workorder.report.draft.generated",
            nameof(ServiceReport),
            report.Id.ToString(),
            workOrder.Code,
            null,
            cancellationToken);

        return Map(report);
    }

    public async Task<ServiceReportDto?> GetLatestAsync(Guid workOrderId, CancellationToken cancellationToken = default)
    {
        var report = await _dbContext.ServiceReports.AsNoTracking()
            .Where(x => x.WorkOrderId == workOrderId)
            .OrderByDescending(x => x.CreatedAt)
            .FirstOrDefaultAsync(cancellationToken);

        return report is null ? null : Map(report);
    }

    public async Task<ServiceReportDto> UpdateAsync(
        Guid workOrderId,
        Guid reportId,
        UpdateServiceReportRequest request,
        Guid actorUserId,
        CancellationToken cancellationToken = default)
    {
        var report = await _dbContext.ServiceReports.SingleOrDefaultAsync(
            x => x.Id == reportId && x.WorkOrderId == workOrderId,
            cancellationToken)
            ?? throw new KeyNotFoundException("Service report not found.");

        var trimmedText = request.ReportText.Trim();
        if (string.IsNullOrWhiteSpace(trimmedText))
        {
            throw new InvalidOperationException("Report text cannot be empty.");
        }

        var wasApproved = report.Status == "approved";
        report.ReportText = trimmedText;
        report.UpdatedAt = DateTimeOffset.UtcNow;

        if (request.Approve && !wasApproved)
        {
            report.Status = "approved";
            report.ApprovedByUserId = actorUserId;
            report.ApprovedAt = DateTimeOffset.UtcNow;
            await _dbContext.WorkOrderEvents.AddAsync(new WorkOrderEvent
            {
                WorkOrderId = workOrderId,
                EventType = WorkOrderEventType.ReportApproved,
                ActorUserId = actorUserId,
                Note = "Servis raporu onaylandi."
            }, cancellationToken);
        }

        await _dbContext.SaveChangesAsync(cancellationToken);

        await _auditService.WriteAsync(
            actorUserId,
            request.Approve ? "workorder.report.approved" : "workorder.report.updated",
            nameof(ServiceReport),
            report.Id.ToString(),
            report.Status,
            null,
            cancellationToken);

        return Map(report);
    }

    public async Task<ServiceReportPdfDto> GetPdfAsync(
        Guid workOrderId,
        Guid reportId,
        CancellationToken cancellationToken = default)
    {
        var report = await _dbContext.ServiceReports.AsNoTracking()
            .SingleOrDefaultAsync(x => x.Id == reportId && x.WorkOrderId == workOrderId, cancellationToken)
            ?? throw new KeyNotFoundException("Service report not found.");

        var workOrder = await _dbContext.WorkOrders.AsNoTracking()
            .SingleOrDefaultAsync(x => x.Id == workOrderId, cancellationToken)
            ?? throw new KeyNotFoundException("Work order not found.");

        var fileName = $"{workOrder.Code}-servis-raporu.pdf";
        var pdf = ServiceReportPdfDocument.Create(workOrder, report, fileName);
        return new ServiceReportPdfDto(report.Id, fileName, pdf);
    }

    private async Task<string> BuildReportTextAsync(
        WorkOrder workOrder,
        AiExtraction? extraction,
        CancellationToken cancellationToken)
    {
        var notes = await _dbContext.WorkOrderNotes.AsNoTracking()
            .Where(x => x.WorkOrderId == workOrder.Id)
            .OrderBy(x => x.CreatedAt)
            .Select(x => x.Note)
            .ToArrayAsync(cancellationToken);

        var attachments = await _dbContext.MediaFiles.AsNoTracking()
            .Where(x => x.WorkOrderId == workOrder.Id)
            .OrderBy(x => x.CreatedAt)
            .Select(x => $"{x.FileType}: {x.OriginalName}")
            .ToArrayAsync(cancellationToken);

        var latestTranscript = await _dbContext.AudioTranscripts.AsNoTracking()
            .Where(x => x.WorkOrderId == workOrder.Id && x.Status == "completed")
            .OrderByDescending(x => x.CreatedAt)
            .Select(x => x.TranscriptText)
            .FirstOrDefaultAsync(cancellationToken);

        if (_localAiClient.IsEnabled)
        {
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
                latestTranscript,
                notes,
                attachments,
                extraction is null
                    ? null
                    : new LocalAiExtractionResponse(
                        extraction.ExtractedIssueType,
                        extraction.ExtractedPriority,
                        extraction.ExtractedAssetText,
                        extraction.ExtractedSerialNumber,
                        extraction.ExtractedRequiredParts,
                        extraction.ExtractedFollowUpActions,
                        extraction.SummaryText));

            try
            {
                var localReport = await _localAiClient.CreateReportDraftAsync(localPayload, cancellationToken);
                if (!string.IsNullOrWhiteSpace(localReport))
                {
                    return localReport;
                }
            }
            catch
            {
                // Fall back to the deterministic report template below.
            }
        }

        var builder = new StringBuilder();
        builder.AppendLine("SERVIS RAPORU TASLAGI");
        builder.AppendLine();
        builder.AppendLine($"Is Emri: {workOrder.Code} - {workOrder.Title}");
        builder.AppendLine($"Musteri: {workOrder.CustomerName}");
        builder.AppendLine($"Lokasyon: {workOrder.LocationText}");
        builder.AppendLine($"Cihaz: {workOrder.AssetName ?? "Belirtilmedi"}");
        builder.AppendLine($"Seri No: {workOrder.SerialNumber ?? "Belirtilmedi"}");
        builder.AppendLine($"Oncelik: {workOrder.Priority}");
        builder.AppendLine($"Durum: {workOrder.Status}");
        builder.AppendLine();
        builder.AppendLine("Talep / Ariza Tanimi:");
        builder.AppendLine(workOrder.Description);
        builder.AppendLine();
        builder.AppendLine("AI Saha Ozeti:");
        builder.AppendLine(extraction?.SummaryText ?? workOrder.AiSummary ?? "AI ozeti henuz olusturulmadi.");
        builder.AppendLine();
        builder.AppendLine("Yapilan Islem ve Bulgular:");
        builder.AppendLine(notes.Length == 0
            ? "Saha notu henuz eklenmedi."
            : string.Join(Environment.NewLine, notes.Select((note, index) => $"{index + 1}. {note}")));
        builder.AppendLine();
        builder.AppendLine("Parca / Malzeme Ihtiyaci:");
        builder.AppendLine(extraction?.ExtractedRequiredParts ?? "Saha tespitine gore netlestirilecek.");
        builder.AppendLine();
        builder.AppendLine("Takip Aksiyonlari:");
        builder.AppendLine(extraction?.ExtractedFollowUpActions ?? "Musteri bilgilendirilecek ve gerekirse takip ziyareti planlanacak.");
        builder.AppendLine();
        builder.AppendLine("Ekler / Kanitlar:");
        builder.AppendLine(attachments.Length == 0
            ? "Ek dosya bulunmuyor."
            : string.Join(Environment.NewLine, attachments));
        builder.AppendLine();
        builder.AppendLine("Teknisyen Onayi:");
        builder.AppendLine("Bu rapor taslak olarak olusturulmustur; sahadaki teknisyen veya operasyon sorumlusu tarafindan duzenlenip onaylanmalidir.");

        return builder.ToString().Trim();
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

    private static ServiceReportDto Map(ServiceReport report)
    {
        return new ServiceReportDto(
            report.Id,
            report.WorkOrderId,
            report.SourceExtractionId,
            report.ReportText,
            report.Status,
            report.GeneratedByUserId,
            report.ApprovedByUserId,
            report.ApprovedAt,
            report.CreatedAt,
            report.UpdatedAt);
    }
}
