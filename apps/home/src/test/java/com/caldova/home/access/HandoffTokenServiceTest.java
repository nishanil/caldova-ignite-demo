package com.caldova.home.access;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.fasterxml.jackson.databind.ObjectMapper;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class HandoffTokenServiceTest {

    private static final String SECRET = java.util.UUID.randomUUID().toString();
    private HandoffTokenService service;

    @BeforeEach
    void setUp() {
        Clock clock = Clock.fixed(Instant.parse("2026-09-24T18:00:00Z"), ZoneOffset.UTC);
        service = new HandoffTokenService(new ObjectMapper(), clock, SECRET);
        service.validateConfiguration();
    }

    @Test
    void consumesAValidCustomerTokenOnce() {
        String token = service.createToken(Persona.CUSTOMER, "HOME-CUST-7842", 60);

        HandoffPayload payload = service.consume(token);

        assertThat(payload.getProduct()).isEqualTo("home");
        assertThat(payload.getPersona()).isEqualTo(Persona.CUSTOMER);
        assertThat(payload.getCustomerId()).isEqualTo("HOME-CUST-7842");
        assertThatThrownBy(() -> service.consume(token))
            .isInstanceOf(InvalidHandoffException.class)
            .hasMessageContaining("already been used");
    }

    @Test
    void rejectsATamperedToken() {
        String token = service.createToken(Persona.ADJUSTER, null, 60);
        String tampered = "A" + token.substring(1);

        assertThatThrownBy(() -> service.consume(tampered))
            .isInstanceOf(InvalidHandoffException.class)
            .hasMessageContaining("signature");
    }

    @Test
    void rejectsAnUnexpectedCustomer() {
        String token = service.createToken(Persona.CUSTOMER, "HOME-CUST-OTHER", 60);

        assertThatThrownBy(() -> service.consume(token))
            .isInstanceOf(InvalidHandoffException.class)
            .hasMessageContaining("customer");
    }
}
