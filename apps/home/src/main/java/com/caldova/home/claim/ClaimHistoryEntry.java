package com.caldova.home.claim;

import java.time.OffsetDateTime;

public class ClaimHistoryEntry {

    private final String eventType;
    private final String persona;
    private final String note;
    private final OffsetDateTime occurredAt;

    public ClaimHistoryEntry(
        String eventType,
        String persona,
        String note,
        OffsetDateTime occurredAt
    ) {
        this.eventType = eventType;
        this.persona = persona;
        this.note = note;
        this.occurredAt = occurredAt;
    }

    public String getEventType() {
        return eventType;
    }

    public String getPersona() {
        return persona;
    }

    public String getNote() {
        return note;
    }

    public OffsetDateTime getOccurredAt() {
        return occurredAt;
    }
}
