package com.caldova.home.access;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.InvalidKeyException;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Clock;
import java.time.Instant;
import java.util.Base64;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import javax.annotation.PostConstruct;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

@Service
public class HandoffTokenService {

    private static final String HMAC_ALGORITHM = "HmacSHA256";
    private static final long MAX_TOKEN_LIFETIME_SECONDS = 300;

    private final ObjectMapper objectMapper;
    private final Clock clock;
    private final byte[] secret;
    private final Map<String, Long> consumedNonces = new ConcurrentHashMap<>();

    @Autowired
    public HandoffTokenService(
        ObjectMapper objectMapper,
        @Value("${caldova.handoff.secret}") String secret
    ) {
        this(objectMapper, Clock.systemUTC(), secret);
    }

    HandoffTokenService(ObjectMapper objectMapper, Clock clock, String secret) {
        this.objectMapper = objectMapper;
        this.clock = clock;
        this.secret = secret.getBytes(StandardCharsets.UTF_8);
    }

    @PostConstruct
    void validateConfiguration() {
        if (secret.length < 32) {
            throw new IllegalStateException("CALDOVA_HANDOFF_SECRET must contain at least 32 bytes.");
        }
    }

    public HandoffPayload consume(String token) {
        if (token == null || token.isBlank()) {
            throw new InvalidHandoffException("A signed handoff token is required.");
        }

        String[] parts = token.split("\\.", -1);
        if (parts.length != 2 || parts[0].isBlank() || parts[1].isBlank()) {
            throw new InvalidHandoffException("The handoff token is malformed.");
        }

        byte[] providedSignature;
        try {
            providedSignature = Base64.getUrlDecoder().decode(parts[1]);
        } catch (IllegalArgumentException exception) {
            throw new InvalidHandoffException("The handoff signature is malformed.", exception);
        }

        byte[] expectedSignature = sign(parts[0]);
        if (!MessageDigest.isEqual(expectedSignature, providedSignature)) {
            throw new InvalidHandoffException("The handoff signature is invalid.");
        }

        HandoffPayload payload;
        try {
            byte[] payloadBytes = Base64.getUrlDecoder().decode(parts[0]);
            payload = objectMapper.readValue(payloadBytes, HandoffPayload.class);
        } catch (IllegalArgumentException | IOException exception) {
            throw new InvalidHandoffException("The handoff payload is invalid.", exception);
        }

        long now = Instant.now(clock).getEpochSecond();
        if (!"home".equals(payload.getProduct())) {
            throw new InvalidHandoffException("The handoff is not intended for Caldova Home.");
        }
        if (payload.getPersona() == null) {
            throw new InvalidHandoffException("The handoff persona is required.");
        }
        if (payload.getExpiresAt() < now || payload.getExpiresAt() > now + MAX_TOKEN_LIFETIME_SECONDS) {
            throw new InvalidHandoffException("The handoff token has expired or has an invalid lifetime.");
        }
        if (payload.getNonce() == null || payload.getNonce().isBlank()) {
            throw new InvalidHandoffException("The handoff nonce is required.");
        }
        if (payload.getPersona() == Persona.CUSTOMER
            && !"HOME-CUST-7842".equals(payload.getCustomerId())) {
            throw new InvalidHandoffException("The handoff customer is not valid for Caldova Home.");
        }
        if (payload.getPersona() == Persona.ADJUSTER
            && payload.getCustomerId() != null
            && !payload.getCustomerId().isBlank()) {
            throw new InvalidHandoffException("An adjuster handoff cannot contain a customer identifier.");
        }

        if (consumedNonces.putIfAbsent(payload.getNonce(), payload.getExpiresAt()) != null) {
            throw new InvalidHandoffException("The handoff token has already been used.");
        }

        return payload;
    }

    String createToken(Persona persona, String customerId, long lifetimeSeconds) {
        HandoffPayload payload = new HandoffPayload();
        payload.setProduct("home");
        payload.setPersona(persona);
        payload.setCustomerId(customerId);
        payload.setNonce(UUID.randomUUID().toString());
        payload.setExpiresAt(Instant.now(clock).plusSeconds(lifetimeSeconds).getEpochSecond());

        try {
            String encodedPayload = Base64.getUrlEncoder()
                .withoutPadding()
                .encodeToString(objectMapper.writeValueAsBytes(payload));
            String signature = Base64.getUrlEncoder()
                .withoutPadding()
                .encodeToString(sign(encodedPayload));
            return encodedPayload + "." + signature;
        } catch (JsonProcessingException exception) {
            throw new IllegalStateException("Unable to create a handoff token.", exception);
        }
    }

    @Scheduled(fixedDelay = 300000)
    void removeExpiredNonces() {
        long now = Instant.now(clock).getEpochSecond();
        consumedNonces.entrySet().removeIf(entry -> entry.getValue() < now);
    }

    private byte[] sign(String encodedPayload) {
        try {
            Mac mac = Mac.getInstance(HMAC_ALGORITHM);
            mac.init(new SecretKeySpec(secret, HMAC_ALGORITHM));
            return mac.doFinal(encodedPayload.getBytes(StandardCharsets.US_ASCII));
        } catch (NoSuchAlgorithmException | InvalidKeyException exception) {
            throw new IllegalStateException("Unable to verify the handoff signature.", exception);
        }
    }
}
