using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json.Serialization;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using ServisPilot.Application.Ai;
using ServisPilot.Application.Files;
using ServisPilot.Domain.Enums;
using ServisPilot.Infrastructure.Ai;
using ServisPilot.Infrastructure.Persistence;

namespace ServisPilot.Infrastructure.Services;

internal sealed class LocalHttpAudioTranscriptionService : IAudioTranscriptionService
{
    private readonly HttpClient _httpClient;
    private readonly ApplicationDbContext _dbContext;
    private readonly IFileStorageService _fileStorageService;
    private readonly LocalAiOptions _options;

    public LocalHttpAudioTranscriptionService(
        HttpClient httpClient,
        ApplicationDbContext dbContext,
        IFileStorageService fileStorageService,
        IOptions<LocalAiOptions> options)
    {
        _httpClient = httpClient;
        _dbContext = dbContext;
        _fileStorageService = fileStorageService;
        _options = options.Value;
        _httpClient.Timeout = TimeSpan.FromSeconds(Math.Max(10, _options.TimeoutSeconds));
    }

    public async Task<AudioTranscriptionProviderResult> TranscribeAsync(
        Guid mediaFileId,
        CancellationToken cancellationToken = default)
    {
        if (!_options.Enabled)
        {
            return AudioTranscriptionProviderResult.ProviderUnavailable(
                "Local AI service is disabled.");
        }

        var mediaFile = await _dbContext.MediaFiles.AsNoTracking()
            .SingleOrDefaultAsync(x => x.Id == mediaFileId, cancellationToken);

        if (mediaFile is null)
        {
            return AudioTranscriptionProviderResult.Failed("Audio attachment not found.");
        }

        if (mediaFile.FileType != MediaFileType.Audio)
        {
            return AudioTranscriptionProviderResult.Failed("Selected attachment is not an audio file.");
        }

        await using var storedFile = (await _fileStorageService.OpenReadAsync(
            mediaFile.StoragePath,
            cancellationToken)).Stream;

        using var form = new MultipartFormDataContent();
        using var fileContent = new StreamContent(storedFile);
        fileContent.Headers.ContentType = MediaTypeHeaderValue.Parse(
            string.IsNullOrWhiteSpace(mediaFile.ContentType)
                ? "application/octet-stream"
                : mediaFile.ContentType);
        form.Add(fileContent, "file", Path.GetFileName(mediaFile.OriginalName));

        using var response = await _httpClient.PostAsync(BuildUri("/transcribe"), form, cancellationToken);
        var result = await response.Content.ReadFromJsonAsync<LocalTranscriptionResponse>(
            cancellationToken: cancellationToken);

        if (!response.IsSuccessStatusCode || result is null)
        {
            return AudioTranscriptionProviderResult.Failed(
                $"Local transcription service returned HTTP {(int)response.StatusCode}.");
        }

        if (result.Status == "completed" && !string.IsNullOrWhiteSpace(result.Text))
        {
            return new AudioTranscriptionProviderResult(true, result.Text.Trim(), null, null);
        }

        var message = result.ErrorMessage ?? "Local transcription service did not return text.";
        return result.Status == "provider_unavailable"
            ? AudioTranscriptionProviderResult.ProviderUnavailable(message)
            : AudioTranscriptionProviderResult.Failed(message);
    }

    private Uri BuildUri(string path)
    {
        var baseUrl = string.IsNullOrWhiteSpace(_options.BaseUrl)
            ? "http://127.0.0.1:9000"
            : _options.BaseUrl.Trim().TrimEnd('/');

        return new Uri($"{baseUrl}{path}", UriKind.Absolute);
    }

    private sealed record LocalTranscriptionResponse(
        [property: JsonPropertyName("status")] string Status,
        [property: JsonPropertyName("text")] string? Text,
        [property: JsonPropertyName("errorMessage")] string? ErrorMessage);
}
