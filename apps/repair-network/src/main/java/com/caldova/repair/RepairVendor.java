package com.caldova.repair;

import java.math.BigDecimal;

public class RepairVendor {
    public final String vendorReference;
    public final String locality;
    public final String trade;
    public final BigDecimal hourlyRate;
    public final boolean approved;

    public RepairVendor(String vendorReference, String locality, String trade,
                        BigDecimal hourlyRate, boolean approved) {
        this.vendorReference = vendorReference;
        this.locality = locality;
        this.trade = trade;
        this.hourlyRate = hourlyRate;
        this.approved = approved;
    }
}
