package com.caldova.home.web;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import javax.validation.constraints.NotBlank;
import javax.validation.constraints.NotEmpty;
import javax.validation.constraints.NotNull;
import javax.validation.constraints.PastOrPresent;
import javax.validation.constraints.Size;
import org.springframework.format.annotation.DateTimeFormat;

public class HomeClaimForm {

    @NotBlank
    private String policyNumber;

    @NotNull(message = "Enter the incident date.")
    @PastOrPresent(message = "Incident date cannot be in the future.")
    @DateTimeFormat(iso = DateTimeFormat.ISO.DATE)
    private LocalDate incidentDate;

    @NotBlank(message = "Enter the incident location.")
    @Size(max = 300, message = "Incident location is too long.")
    private String incidentLocation;

    @NotBlank(message = "Describe what happened.")
    @Size(max = 2000, message = "Incident description is too long.")
    private String incidentDescription;

    @NotEmpty(message = "Select at least one damaged area.")
    private List<String> damagedAreas = new ArrayList<>();

    @NotBlank(message = "Describe the property damage.")
    @Size(max = 2000, message = "Damage description is too long.")
    private String damageDescription;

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
}
