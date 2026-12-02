package com.caldova.fraud;

import java.math.BigDecimal;
import java.time.LocalDate;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class FraudScreeningServiceTest {
    private final FraudScreeningService service = new FraudScreeningService();

    private ClaimNotice notice(String reference, String amount) {
        return new ClaimNotice(reference, "SYN-POLICY-1", "SYN-VENDOR-1",
                LocalDate.of(2020, 6, 3), LocalDate.of(2020, 6, 1),
                new BigDecimal(amount), new BigDecimal("10000"));
    }

    @Test
    void combinesTimingLimitAndDuplicateSignals() {
        FraudScreeningService.ScreeningResult first = service.screen(notice("SYN-CLAIM-1", "9500"));
        assertEquals(55, first.score);
        assertTrue(first.manualInvestigation);
        FraudScreeningService.ScreeningResult duplicate = service.screen(notice("SYN-CLAIM-2", "9500.00"));
        assertEquals(100, duplicate.score);
        assertTrue(duplicate.reasons.contains("DUPLICATE_LOSS_NOTICE"));
        assertEquals(first.duplicateKey, duplicate.duplicateKey);
    }

    @Test
    void retryingTheSameClaimDoesNotCreateADuplicateSignal() {
        service.screen(notice("SYN-CLAIM-3", "100"));
        FraudScreeningService.ScreeningResult result = service.screen(notice("SYN-CLAIM-3", "100"));
        assertEquals(25, result.score);
        assertFalse(result.manualInvestigation);
        assertEquals("Claim CLEAR; score 25",
                service.renderLegacyRule("Claim {decision}; score {score}", result));
    }

    @Test
    void rejectsInvalidCoverageAndPreInceptionLosses() {
        ClaimNotice invalid = notice("SYN-CLAIM-4", "100");
        invalid.coverageLimit = BigDecimal.ZERO;
        assertThrows(IllegalArgumentException.class, () -> service.screen(invalid));
        invalid.coverageLimit = BigDecimal.TEN;
        invalid.lossDate = LocalDate.of(2019, 1, 1);
        assertThrows(IllegalArgumentException.class, () -> service.screen(invalid));
    }
}
