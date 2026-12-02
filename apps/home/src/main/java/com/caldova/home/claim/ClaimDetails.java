package com.caldova.home.claim;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.List;

public class ClaimDetails extends ClaimSummary {

    private final String customerName;
    private final String propertyAddress;
    private final String incidentLocation;
    private final String incidentDescription;
    private final String damageDescription;
    private final List<StoredPhoto> photos;
    private final List<ClaimHistoryEntry> history;

    public ClaimDetails(
        String claimNumber,
        String policyNumber,
        String claimStatus,
        LocalDate incidentDate,
        String damagedAreas,
        OffsetDateTime submittedAt,
        String customerName,
        String propertyAddress,
        String incidentLocation,
        String incidentDescription,
        String damageDescription,
        List<StoredPhoto> photos,
        List<ClaimHistoryEntry> history
    ) {
        super(claimNumber, policyNumber, claimStatus, incidentDate, damagedAreas, submittedAt);
        this.customerName = customerName;
        this.propertyAddress = propertyAddress;
        this.incidentLocation = incidentLocation;
        this.incidentDescription = incidentDescription;
        this.damageDescription = damageDescription;
        this.photos = photos;
        this.history = history;
    }

    public String getCustomerName() {
        return customerName;
    }

    public String getPropertyAddress() {
        return propertyAddress;
    }

    public String getIncidentLocation() {
        return incidentLocation;
    }

    public String getIncidentDescription() {
        return incidentDescription;
    }

    public String getDamageDescription() {
        return damageDescription;
    }

    public List<StoredPhoto> getPhotos() {
        return photos;
    }

    public List<ClaimHistoryEntry> getHistory() {
        return history;
    }
}
