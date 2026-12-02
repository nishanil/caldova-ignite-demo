package com.caldova.risk;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.HashMap;
import java.util.Map;
import org.springframework.stereotype.Service;

@Service
public class UnderwritingService {
    private static final Map<String, Rating> RATINGS = new HashMap<>();

    public synchronized Rating rate(QuoteRequest quote) {
        if (quote == null || quote.quoteReference == null || quote.quoteReference.trim().isEmpty()
                || quote.priorLosses < 0 || quote.floodBand < 0 || quote.floodBand > 5
                || quote.constructionYear < 1900 || quote.constructionYear > 2100
                || !Double.isFinite(quote.insuredValue) || quote.insuredValue <= 0) {
            throw new IllegalArgumentException("Invalid synthetic underwriting quote");
        }
        long rawPoints = 20L + quote.priorLosses * 18L + quote.floodBand * 12L;
        rawPoints += quote.constructionYear < 1980 ? 15 : 0;
        rawPoints -= quote.monitoredAlarm ? 8 : 0;
        int points = (int) Math.max(0, Math.min(100, rawPoints));
        String eligibility = points >= 85 ? "DECLINE" : points >= 60 ? "MANUAL_REVIEW" : "ACCEPT";
        BigDecimal premium = BigDecimal.valueOf(quote.insuredValue)
                .multiply(BigDecimal.valueOf(0.0025 + points * 0.00004))
                .setScale(2, RoundingMode.HALF_UP);
        Rating rating = new Rating(points, eligibility, premium);
        RATINGS.put(quote.quoteReference, rating);
        return rating;
    }

    public synchronized Rating previousRating(String quoteReference) {
        Rating rating = RATINGS.get(quoteReference);
        if (rating == null) {
            throw new IllegalArgumentException("No rating for quote " + quoteReference);
        }
        return rating;
    }

    public static class Rating {
        public final int points;
        public final String eligibility;
        public final BigDecimal annualPremium;

        public Rating(int points, String eligibility, BigDecimal annualPremium) {
            this.points = points;
            this.eligibility = eligibility;
            this.annualPremium = annualPremium;
        }
    }
}
