package com.caldova.home.claim;

import java.time.LocalDate;
import java.time.OffsetDateTime;

public class ClaimSummary {

    private final String claimNumber;
    private final String policyNumber;
    private final String claimStatus;
    private final LocalDate incidentDate;
    private final String damagedAreas;
    private final OffsetDateTime submittedAt;

    public ClaimSummary(
        String claimNumber,
        String policyNumber,
        String claimStatus,
        LocalDate incidentDate,
        String damagedAreas,
        OffsetDateTime submittedAt
    ) {
        this.claimNumber = claimNumber;
        this.policyNumber = policyNumber;
        this.claimStatus = claimStatus;
        this.incidentDate = incidentDate;
        this.damagedAreas = damagedAreas;
        this.submittedAt = submittedAt;
    }

    public String getClaimNumber() {
        return claimNumber;
    }

    public String getPolicyNumber() {
        return policyNumber;
    }

    public String getClaimStatus() {
        return claimStatus;
    }

    public LocalDate getIncidentDate() {
        return incidentDate;
    }

    public String getDamagedAreas() {
        return damagedAreas;
    }

    public OffsetDateTime getSubmittedAt() {
        return submittedAt;
    }
}
