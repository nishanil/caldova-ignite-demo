package com.caldova.home.claim;

public class SubmissionResult {

    private final String claimNumber;
    private final String claimStatus;

    public SubmissionResult(String claimNumber, String claimStatus) {
        this.claimNumber = claimNumber;
        this.claimStatus = claimStatus;
    }

    public String getClaimNumber() {
        return claimNumber;
    }

    public String getClaimStatus() {
        return claimStatus;
    }
}
