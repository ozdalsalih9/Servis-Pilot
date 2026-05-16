using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.Extensions.Options;
using ServisPilot.Infrastructure.Ai;

namespace ServisPilot.Infrastructure.Services;

internal sealed class LocalAiClient : ILocalAiClient
{
    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);
    private readonly HttpClient _httpClient;
    private readonly LocalAiOptions _options;

    public LocalAiClient(HttpClient httpClient, IOptions<LocalAiOptions> options)
    {
        _httpClient = httpClient;
        _options = options.Value;
        _httpClient.Timeout = TimeSpan.FromSeconds(Math.Max(5, _options.TimeoutSeconds));
    }

    public bool IsEnabled => _options.Enabled;

    public async Task<LocalAiExtractionResponse?> ExtractAsync(
        LocalAiWorkOrderPayload payload,
        CancellationToken cancellationToken = default)
    {
        if (!IsEnabled)
        {
            return null;
        }

        using var response = await _httpClient.PostAsJsonAsync(
            BuildUri("/extract"),
            payload,
            JsonOptions,
            cancellationToken);

        if (!response.IsSuccessStatusCode)
        {
            return null;
        }

        return await response.Content.ReadFromJsonAsync<LocalAiExtractionResponse>(
            JsonOptions,
            cancellationToken);
    }

    public async Task<string?> CreateReportDraftAsync(
        LocalAiWorkOrderPayload payload,
        CancellationToken cancellationToken = default)
    {
        if (!IsEnabled)
        {
            return null;
        }

        using var response = await _httpClient.PostAsJsonAsync(
            BuildUri("/report-draft"),
            payload,
            JsonOptions,
            cancellationToken);

        if (!response.IsSuccessStatusCode)
        {
            return null;
        }

        var result = await response.Content.ReadFromJsonAsync<LocalReportDraftResponse>(
            JsonOptions,
            cancellationToken);

        return string.IsNullOrWhiteSpace(result?.ReportText) ? null : result.ReportText;
    }

    private Uri BuildUri(string path)
    {
        var baseUrl = string.IsNullOrWhiteSpace(_options.BaseUrl)
            ? "http://127.0.0.1:9000"
            : _options.BaseUrl.Trim().TrimEnd('/');

        return new Uri($"{baseUrl}{path}", UriKind.Absolute);
    }

    private sealed record LocalReportDraftResponse(string ReportText);
}
