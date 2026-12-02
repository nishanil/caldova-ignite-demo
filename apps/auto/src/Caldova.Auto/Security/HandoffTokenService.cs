using System;
using System.Security.Cryptography;
using System.Text;
using Newtonsoft.Json;
using Caldova.Auto.Infrastructure;

namespace Caldova.Auto.Security
{
    public class HandoffTokenService
    {
        private readonly byte[] _secret;

        public HandoffTokenService()
            : this(AppConfiguration.HandoffSecret)
        {
        }

        internal HandoffTokenService(string secret)
        {
            _secret = Encoding.UTF8.GetBytes(secret);
            if (_secret.Length < 32)
            {
                throw new InvalidOperationException(
                    "CALDOVA_HANDOFF_SECRET must contain at least 32 bytes."
                );
            }
        }

        public string CreateHomeToken(Persona persona)
        {
            var payload = new HandoffPayload
            {
                Product = "home",
                Persona = persona == Persona.Customer ? "CUSTOMER" : "ADJUSTER",
                CustomerId = persona == Persona.Customer ? "HOME-CUST-7842" : null,
                Nonce = Guid.NewGuid().ToString(),
                ExpiresAt = DateTimeOffset.UtcNow.AddMinutes(2).ToUnixTimeSeconds()
            };

            string json = JsonConvert.SerializeObject(payload);
            string encodedPayload = Base64UrlEncode(Encoding.UTF8.GetBytes(json));
            byte[] signature;
            using (var hmac = new HMACSHA256(_secret))
            {
                signature = hmac.ComputeHash(Encoding.ASCII.GetBytes(encodedPayload));
            }
            return encodedPayload + "." + Base64UrlEncode(signature);
        }

        private static string Base64UrlEncode(byte[] value)
        {
            return Convert.ToBase64String(value)
                .TrimEnd('=')
                .Replace('+', '-')
                .Replace('/', '_');
        }

        private sealed class HandoffPayload
        {
            [JsonProperty("product")]
            public string Product { get; set; }

            [JsonProperty("persona")]
            public string Persona { get; set; }

            [JsonProperty("customerId")]
            public string CustomerId { get; set; }

            [JsonProperty("nonce")]
            public string Nonce { get; set; }

            [JsonProperty("expiresAt")]
            public long ExpiresAt { get; set; }
        }
    }
}
