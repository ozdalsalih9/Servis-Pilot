namespace ServisPilot.Application.Auth;

public sealed record LoginResponse(string AccessToken, string RefreshToken, AuthenticatedUserDto User);
