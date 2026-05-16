namespace ServisPilot.Application.WorkOrders;

public sealed record CloseWorkOrderRequest(string ClosingNote, string ResolutionCode);
