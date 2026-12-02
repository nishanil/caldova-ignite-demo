package com.caldova.fraud;

import java.math.BigDecimal;
import java.time.LocalDate;

public class ClaimNotice {
    public String claimReference;
    public String policyReference;
    public String vendorReference;
    public LocalDate lossDate;
    public LocalDate policyStart;
    public BigDecimal claimedAmount;
    public BigDecimal coverageLimit;

    public ClaimNotice() {
    }

    public ClaimNotice(String claimReference, String policyReference, String vendorReference,
                       LocalDate lossDate, LocalDate policyStart,
                       BigDecimal claimedAmount, BigDecimal coverageLimit) {
        this.claimReference = claimReference;
        this.policyReference = policyReference;
        this.vendorReference = vendorReference;
        this.lossDate = lossDate;
        this.policyStart = policyStart;
        this.claimedAmount = claimedAmount;
        this.coverageLimit = coverageLimit;
    }
}
