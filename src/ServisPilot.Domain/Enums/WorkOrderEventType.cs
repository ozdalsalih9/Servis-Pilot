namespace ServisPilot.Domain.Enums;

public enum WorkOrderEventType
{
    Created,
    Assigned,
    StatusChanged,
    NoteAdded,
    AttachmentAdded,
    Closed,
    AudioTranscribed,
    AiExtractionGenerated,
    ReportDraftGenerated,
    ReportApproved
}
