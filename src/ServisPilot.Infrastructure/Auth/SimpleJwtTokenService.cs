using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;
using ServisPilot.Application.Auth;
using ServisPilot.Domain.Entities;

namespace ServisPilot.Infrastructure.Auth;

internal sealed class SimpleJwtTokenService : ITokenService
{
    private static readonly JsonSerializerOptions SerializerOptions = new(JsonSerializerDefaults.Web);
    private readonly JwtOptions _options;

    public SimpleJwtTokenService(JwtOptions options)
    {
        _options = options;
    }

    public string CreateAccessToken(User user)
    {
        var now = DateTimeOffset.UtcNow;
        var header = new Dictionary<string, object>
        {
            ["alg"] = "HS256",
            ["typ"] = "JWT"
        };

        var payload = new JwtPayload
        {
            Subject = user.Id.ToString(),
            Email = user.Email,
            Name = user.FullName,
            Role = JwtHelpers.ToApiString(user.Role),
            Issuer = _options.Issuer,
            Audience = _options.Audience,
            IssuedAt = now.ToUnixTimeSeconds(),
            NotBefore = now.ToUnixTimeSeconds(),
            ExpiresAt = now.AddMinutes(_options.ExpirationMinutes).ToUnixTimeSeconds()
        };

        var encodedHeader = Base64UrlEncode(JsonSerializer.SerializeToUtf8Bytes(header, SerializerOptions));
        var encodedPayload = Base64UrlEncode(JsonSerializer.SerializeToUtf8Bytes(payload, SerializerOptions));
        var signatureInput = $"{encodedHeader}.{encodedPayload}";
        var signature = ComputeSignature(signatureInput, _options.SigningKey);

        return $"{signatureInput}.{signature}";
    }

    public string CreateRefreshToken()
    {
        Span<byte> bytes = stackalloc byte[48];
        RandomNumberGenerator.Fill(bytes);
        return Convert.ToBase64String(bytes)
            .Replace('+', '-')
            .Replace('/', '_')
            .TrimEnd('=');
    }

    public string HashRefreshToken(string refreshToken)
    {
        var bytes = SHA256.HashData(Encoding.UTF8.GetBytes(refreshToken));
        return Convert.ToHexString(bytes);
    }

    public bool TryValidate(string token, out JwtValidationResult result)
    {
        result = default;
        var parts = token.Split('.');

        if (parts.Length != 3)
        {
            return false;
        }

        var signatureInput = $"{parts[0]}.{parts[1]}";
        var expectedSignature = ComputeSignature(signatureInput, _options.SigningKey);

        if (!CryptographicOperations.FixedTimeEquals(
                Encoding.UTF8.GetBytes(expectedSignature),
                Encoding.UTF8.GetBytes(parts[2])))
        {
            return false;
        }

        var payloadBytes = Base64UrlDecode(parts[1]);
        var payload = JsonSerializer.Deserialize<JwtPayload>(payloadBytes, SerializerOptions);

        if (payload is null)
        {
            return false;
        }

        var now = DateTimeOffset.UtcNow.ToUnixTimeSeconds();

        if (!string.Equals(payload.Issuer, _options.Issuer, StringComparison.Ordinal) ||
            !string.Equals(payload.Audience, _options.Audience, StringComparison.Ordinal) ||
            payload.ExpiresAt <= now ||
            payload.NotBefore > now ||
            !Guid.TryParse(payload.Subject, out var userId))
        {
            return false;
        }

        result = new JwtValidationResult(
            userId,
            payload.Email ?? string.Empty,
            payload.Name ?? string.Empty,
            payload.Role ?? string.Empty);

        return true;
    }

    private static string ComputeSignature(string value, string signingKey)
    {
        using var hmac = new HMACSHA256(Encoding.UTF8.GetBytes(signingKey));
        var hash = hmac.ComputeHash(Encoding.UTF8.GetBytes(value));
        return Base64UrlEncode(hash);
    }

    private static string Base64UrlEncode(byte[] bytes)
    {
        return Convert.ToBase64String(bytes)
            .TrimEnd('=')
            .Replace('+', '-')
            .Replace('/', '_');
    }

    private static byte[] Base64UrlDecode(string value)
    {
        var padded = value.Replace('-', '+').Replace('_', '/');
        padded = padded.PadRight(padded.Length + (4 - padded.Length % 4) % 4, '=');
        return Convert.FromBase64String(padded);
    }

    private sealed class JwtPayload
    {
        [JsonPropertyName("sub")]
        public string? Subject { get; set; }

        [JsonPropertyName("email")]
        public string? Email { get; set; }

        [JsonPropertyName("name")]
        public string? Name { get; set; }

        [JsonPropertyName("role")]
        public string? Role { get; set; }

        [JsonPropertyName("iss")]
        public string? Issuer { get; set; }

        [JsonPropertyName("aud")]
        public string? Audience { get; set; }

        [JsonPropertyName("iat")]
        public long IssuedAt { get; set; }

        [JsonPropertyName("nbf")]
        public long NotBefore { get; set; }

        [JsonPropertyName("exp")]
        public long ExpiresAt { get; set; }
    }
}

internal readonly record struct JwtValidationResult(Guid UserId, string Email, string FullName, string Role);
