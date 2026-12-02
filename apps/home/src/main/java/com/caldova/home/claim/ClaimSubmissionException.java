package com.caldova.home.claim;

public class ClaimSubmissionException extends RuntimeException {

    private final boolean businessRejection;

    public ClaimSubmissionException(String message, boolean businessRejection, Throwable cause) {
        super(message, cause);
        this.businessRejection = businessRejection;
    }

    public boolean isBusinessRejection() {
        return businessRejection;
    }
}
