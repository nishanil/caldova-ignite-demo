package com.caldova.loss;

import java.math.BigDecimal;
import java.time.YearMonth;

public class LossLedgerEntry {
    public final String product;
    public final YearMonth period;
    public final BigDecimal paid;
    public final BigDecimal reserve;
    public final BigDecimal earnedPremium;

    public LossLedgerEntry(String product, YearMonth period, BigDecimal paid,
                           BigDecimal reserve, BigDecimal earnedPremium) {
        if (product == null || product.isBlank() || period == null || paid == null
                || reserve == null || earnedPremium == null || paid.signum() < 0
                || reserve.signum() < 0 || earnedPremium.signum() < 0) {
            throw new IllegalArgumentException("Invalid synthetic loss ledger entry");
        }
        this.product = product;
        this.period = period;
        this.paid = paid;
        this.reserve = reserve;
        this.earnedPremium = earnedPremium;
    }
}
