namespace ServisPilot.Infrastructure.Auth;

public static class AuthorizationPolicies
{
    public const string WorkOrderRead = "WorkOrderRead";
    public const string WorkOrderCreate = "WorkOrderCreate";
    public const string WorkOrderAssignment = "WorkOrderAssignment";
    public const string WorkOrderWorkflowWrite = "WorkOrderWorkflowWrite";
    public const string AttachmentAccess = "AttachmentAccess";
}
