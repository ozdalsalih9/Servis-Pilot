using ServisPilot.Domain.Entities;

namespace ServisPilot.Application.Auth;

public interface ITokenService
{
    string CreateAccessToken(User user);
    string CreateRefreshToken();
    string HashRefreshToken(string refreshToken);
}
