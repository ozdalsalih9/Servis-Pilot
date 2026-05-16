using Microsoft.Extensions.Options;

namespace ServisPilot.Infrastructure.Auth;

internal sealed class JwtOptionsValidator : IValidateOptions<JwtOptions>
{
    public ValidateOptionsResult Validate(string? name, JwtOptions options)
    {
        if (string.IsNullOrWhiteSpace(options.Issuer))
        {
            return ValidateOptionsResult.Fail("Jwt:Issuer must be configured.");
        }

        if (string.IsNullOrWhiteSpace(options.Audience))
        {
            return ValidateOptionsResult.Fail("Jwt:Audience must be configured.");
        }

        if (string.IsNullOrWhiteSpace(options.SigningKey) || options.SigningKey.Length < 16)
        {
            return ValidateOptionsResult.Fail("Jwt:SigningKey must be configured and at least 16 characters.");
        }

        if (options.ExpirationMinutes <= 0)
        {
            return ValidateOptionsResult.Fail("Jwt:ExpirationMinutes must be greater than zero.");
        }

        if (options.RefreshTokenDays <= 0)
        {
            return ValidateOptionsResult.Fail("Jwt:RefreshTokenDays must be greater than zero.");
        }

        return ValidateOptionsResult.Success;
    }
}
