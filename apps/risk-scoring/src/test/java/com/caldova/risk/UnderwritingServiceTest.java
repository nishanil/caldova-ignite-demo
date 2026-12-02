package com.caldova.risk;

import java.math.BigDecimal;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class UnderwritingServiceTest {
    private final UnderwritingService service = new UnderwritingService();

    @Test
    void ratesLowRiskPropertyAndRetainsSyntheticQuote() {
        UnderwritingService.Rating rating = service.rate(
                new QuoteRequest("SYN-RISK-1", 2010, 0, 0, 100000, true));
        assertEquals(12, rating.points);
        assertEquals("ACCEPT", rating.eligibility);
        assertEquals(new BigDecimal("298.00"), rating.annualPremium);
        assertSame(rating, service.previousRating("SYN-RISK-1"));
    }

    @Test
    void sendsBorderlineRisksToManualReviewAndDeclinesSevereRisks() {
        assertEquals("MANUAL_REVIEW", service.rate(
                new QuoteRequest("SYN-RISK-2", 1970, 1, 1, 100000, false)).eligibility);
        assertEquals("DECLINE", service.rate(
                new QuoteRequest("SYN-RISK-3", 1970, 4, 5, 100000, false)).eligibility);
    }

    @Test
    void rejectsInvalidValuesAndUnknownQuotes() {
        assertThrows(IllegalArgumentException.class, () -> service.rate(null));
        assertThrows(IllegalArgumentException.class, () -> service.rate(
                new QuoteRequest("SYN-RISK-4", 2000, 0, 0, Double.NaN, false)));
        assertThrows(IllegalArgumentException.class, () -> service.previousRating("SYN-MISSING"));
    }

    @Test
    void capsExtremeLossCountsWithoutOverflowingTheRiskScore() {
        UnderwritingService.Rating rating = service.rate(
                new QuoteRequest("SYN-RISK-5", 1970, Integer.MAX_VALUE, 5, 100000, false));
        assertEquals(100, rating.points);
        assertEquals("DECLINE", rating.eligibility);
    }
}
