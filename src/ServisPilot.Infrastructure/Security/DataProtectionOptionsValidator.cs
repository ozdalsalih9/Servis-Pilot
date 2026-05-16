using Microsoft.Extensions.Options;

namespace ServisPilot.Infrastructure.Security;

internal sealed class DataProtectionOptionsValidator : IValidateOptions<DataProtectionPersistenceOptions>
{
    public ValidateOptionsResult Validate(string? name, DataProtectionPersistenceOptions options)
    {
        if (string.IsNullOrWhiteSpace(options.ApplicationName))
        {
            return ValidateOptionsResult.Fail("DataProtection:ApplicationName must be configured.");
        }

        if (string.IsNullOrWhiteSpace(options.KeysPath))
        {
            return ValidateOptionsResult.Fail("DataProtection:KeysPath must be configured.");
        }

        return ValidateOptionsResult.Success;
    }
}
