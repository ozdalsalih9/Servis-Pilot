using Microsoft.Extensions.Options;

namespace ServisPilot.Infrastructure.Security;

internal sealed class AppSecurityOptionsValidator : IValidateOptions<AppSecurityOptions>
{
    public ValidateOptionsResult Validate(string? name, AppSecurityOptions options)
    {
        return ValidateOptionsResult.Success;
    }
}
