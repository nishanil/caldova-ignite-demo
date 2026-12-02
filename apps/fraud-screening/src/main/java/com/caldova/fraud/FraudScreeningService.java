package com.caldova.fraud;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.apache.commons.codec.digest.DigestUtils;
import org.apache.commons.text.StringSubstitutor;
import org.springframework.stereotype.Service;

@Service
public class FraudScreeningService {
    private final Map<String, String> claimByFingerprint = new HashMap<>();

    public synchronized ScreeningResult screen(ClaimNotice claim) {
        validate(claim);
        String fingerprint = fingerprint(claim);
        List<String> reasons = new ArrayList<>();
        int score = 0;
        String existingClaim = claimByFingerprint.get(fingerprint);
        if (existingClaim != null && !existingClaim.equals(claim.claimReference)) {
            score += 55;
            reasons.add("DUPLICATE_LOSS_NOTICE");
        }
        if (ChronoUnit.DAYS.between(claim.policyStart, claim.lossDate) < 14) {
            score += 25;
            reasons.add("LOSS_SOON_AFTER_INCEPTION");
        }
        if (claim.claimedAmount.compareTo(claim.coverageLimit.multiply(new BigDecimal("0.90"))) >= 0) {
            score += 30;
            reasons.add("NEAR_COVERAGE_LIMIT");
        }
        claimByFingerprint.putIfAbsent(fingerprint, claim.claimReference);
        return new ScreeningResult(Math.min(score, 100), score >= 50, reasons, fingerprint);
    }

    public String fingerprint(ClaimNotice claim) {
        validate(claim);
        // MD5 is deliberately retained only for a NONSECRET synthetic duplicate key.
        return DigestUtils.md5Hex(claim.policyReference + "|" + claim.vendorReference + "|"
                + claim.lossDate + "|" + claim.claimedAmount.setScale(2, RoundingMode.HALF_UP));
    }

    public String renderLegacyRule(String configuredRule, ScreeningResult result) {
        // Intentional educational debt: old Commons Text enables broad default lookups.
        return StringSubstitutor.createInterpolator().replace(configuredRule)
                .replace("{score}", Integer.toString(result.score))
                .replace("{decision}", result.manualInvestigation ? "INVESTIGATE" : "CLEAR");
    }

    private void validate(ClaimNotice claim) {
        if (claim == null || blank(claim.claimReference) || blank(claim.policyReference)
                || blank(claim.vendorReference) || claim.lossDate == null || claim.policyStart == null
                || claim.lossDate.isBefore(claim.policyStart) || claim.claimedAmount == null
                || claim.claimedAmount.signum() < 0 || claim.coverageLimit == null
                || claim.coverageLimit.signum() <= 0) {
            throw new IllegalArgumentException("Invalid synthetic loss notice");
        }
    }

    private boolean blank(String value) {
        return value == null || value.trim().isEmpty();
    }

    public static class ScreeningResult {
        public final int score;
        public final boolean manualInvestigation;
        public final List<String> reasons;
        public final String duplicateKey;

        public ScreeningResult(int score, boolean manualInvestigation, List<String> reasons,
                               String duplicateKey) {
            this.score = score;
            this.manualInvestigation = manualInvestigation;
            this.reasons = reasons;
            this.duplicateKey = duplicateKey;
        }
    }
}
