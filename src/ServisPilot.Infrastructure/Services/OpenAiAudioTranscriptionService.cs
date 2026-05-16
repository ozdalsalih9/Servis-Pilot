using System.Net.Http.Headers;
using System.Text.Json;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using ServisPilot.Application.Ai;
using ServisPilot.Application.Files;
using ServisPilot.Domain.Enums;
using ServisPilot.Infrastructure.Ai;
using ServisPilot.Infrastructure.Persistence;

namespace ServisPilot.Infrastructure.Services;

internal sealed class OpenAiAudioTranscriptionService : IAudioTranscriptionService
{
    private readonly HttpClient _httpClient;
    private readonly ApplicationDbContext _dbContext;
    private readonly IFileStorageService _fileStorageService;
    private readonly OpenAiTranscriptionOptions _options;

    public OpenAiAudioTranscriptionService(
        HttpClient httpClient,
        ApplicationDbContext dbContext,
        IFileStorageService fileStorageService,
        IOptions<OpenAiTranscriptionOptions> options)
    {
        _httpClient = httpClient;
        _dbContext = dbContext;
        _fileStorageService = fileStorageService;
        _options = options.Value;
    }

    public async Task<AudioTranscriptionProviderResult> TranscribeAsync(
        Guid mediaFileId,
        CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(_options.ApiKey))
        {
            return AudioTranscriptionProviderResult.ProviderUnavailable(
                "OpenAI transcription provider is selected, but Ai:Transcription:ApiKey is empty.");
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

        using var request = new HttpRequestMessage(
            HttpMethod.Post,
            BuildEndpointUri(_options.BaseUrl));
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", _options.ApiKey);

        using var form = new MultipartFormDataContent();
        form.Add(new StringContent(_options.Model), "model");
        form.Add(new StringContent("json"), "response_format");

        if (!string.IsNullOrWhiteSpace(_options.Language))
        {
            form.Add(new StringContent(_options.Language), "language");
        }

        using var fileContent = new StreamContent(storedFile);
        fileContent.Headers.ContentType = MediaTypeHeaderValue.Parse(
            string.IsNullOrWhiteSpace(mediaFile.ContentType)
                ? "application/octet-stream"
                : mediaFile.ContentType);
        form.Add(fileContent, "file", SafeFileName(mediaFile.OriginalName, mediaFile.StoredFileName));
        request.Content = form;

        using var response = await _httpClient.SendAsync(request, cancellationToken);
        var responseText = await response.Content.ReadAsStringAsync(cancellationToken);

        if (!response.IsSuccessStatusCode)
        {
            return AudioTranscriptionProviderResult.Failed(
                ExtractErrorMessage(responseText)
                    ?? $"Transcription provider returned HTTP {(int)response.StatusCode}.");
        }

        var transcript = ExtractTranscriptText(responseText);
        if (string.IsNullOrWhiteSpace(transcript))
        {
            return AudioTranscriptionProviderResult.Failed(
                "Transcription provider returned an empty transcript.");
        }

        return new AudioTranscriptionProviderResult(
            true,
            transcript.Trim(),
            null,
            null);
    }

    private static Uri BuildEndpointUri(string baseUrl)
    {
        var normalized = string.IsNullOrWhiteSpace(baseUrl)
            ? "https://api.openai.com/v1"
            : baseUrl.Trim().TrimEnd('/');

        return new Uri($"{normalized}/audio/transcriptions", UriKind.Absolute);
    }

    private static string SafeFileName(string originalName, string fallback)
    {
        var fileName = string.IsNullOrWhiteSpace(originalName) ? fallback : originalName;
        return string.IsNullOrWhiteSpace(fileName) ? "audio.m4a" : Path.GetFileName(fileName);
    }

    private static string? ExtractTranscriptText(string responseText)
    {
        using var document = JsonDocument.Parse(responseText);
        return document.RootElement.TryGetProperty("text", out var textElement)
            ? textElement.GetString()
            : null;
    }

    private static string? ExtractErrorMessage(string responseText)
    {
        if (string.IsNullOrWhiteSpace(responseText))
        {
            return null;
        }

        try
        {
            using var document = JsonDocument.Parse(responseText);
            if (document.RootElement.TryGetProperty("error", out var errorElement)
                && errorElement.TryGetProperty("message", out var messageElement))
            {
                return messageElement.GetString();
            }
        }
        catch (JsonException)
        {
            return responseText.Length > 300 ? responseText[..300] : responseText;
        }

        return null;
    }
}
