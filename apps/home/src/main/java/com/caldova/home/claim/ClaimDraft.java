package com.caldova.home.claim;

import java.io.Serializable;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

public class ClaimDraft implements Serializable {

    private static final long serialVersionUID = 1L;

    private String submissionId;
    private String policyNumber;
    private LocalDate incidentDate;
    private String incidentLocation;
    private String incidentDescription;
    private List<String> damagedAreas = new ArrayList<>();
    private String damageDescription;
    private List<StoredPhoto> photos = new ArrayList<>();

    public String getSubmissionId() {
        return submissionId;
    }

    public void setSubmissionId(String submissionId) {
        this.submissionId = submissionId;
    }

    public String getPolicyNumber() {
        return policyNumber;
    }

    public void setPolicyNumber(String policyNumber) {
        this.policyNumber = policyNumber;
    }

    public LocalDate getIncidentDate() {
        return incidentDate;
    }

    public void setIncidentDate(LocalDate incidentDate) {
        this.incidentDate = incidentDate;
    }

    public String getIncidentLocation() {
        return incidentLocation;
    }

    public void setIncidentLocation(String incidentLocation) {
        this.incidentLocation = incidentLocation;
    }

    public String getIncidentDescription() {
        return incidentDescription;
    }

    public void setIncidentDescription(String incidentDescription) {
        this.incidentDescription = incidentDescription;
    }

    public List<String> getDamagedAreas() {
        return damagedAreas;
    }

    public void setDamagedAreas(List<String> damagedAreas) {
        this.damagedAreas = damagedAreas;
    }

    public String getDamageDescription() {
        return damageDescription;
    }

    public void setDamageDescription(String damageDescription) {
        this.damageDescription = damageDescription;
    }

    public List<StoredPhoto> getPhotos() {
        return photos;
    }

    public void setPhotos(List<StoredPhoto> photos) {
        this.photos = photos;
    }
}
