using Microsoft.Extensions.Options;

namespace ServisPilot.Infrastructure.Storage;

internal sealed class FileStorageOptionsValidator : IValidateOptions<FileStorageOptions>
{
    public ValidateOptionsResult Validate(string? name, FileStorageOptions options)
    {
        if (string.IsNullOrWhiteSpace(options.RootPath))
        {
            return ValidateOptionsResult.Fail("FileStorage:RootPath must be configured.");
        }

        if (options.MaxFileSizeBytes <= 0)
        {
            return ValidateOptionsResult.Fail("FileStorage:MaxFileSizeBytes must be greater than zero.");
        }

        if (options.AllowedMimeTypes is null || options.AllowedMimeTypes.Length == 0)
        {
            return ValidateOptionsResult.Fail("FileStorage:AllowedMimeTypes must contain at least one MIME type.");
        }

        return ValidateOptionsResult.Success;
    }
}
