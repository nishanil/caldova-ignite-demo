package com.caldova.risk;

import javax.validation.constraints.Max;
import javax.validation.constraints.Min;
import javax.validation.constraints.NotBlank;
import javax.validation.constraints.Positive;

public class QuoteRequest {
    @NotBlank
    public String quoteReference;
    @Min(1900) @Max(2100)
    public int constructionYear;
    @Min(0)
    public int priorLosses;
    @Min(0) @Max(5)
    public int floodBand;
    @Positive
    public double insuredValue;
    public boolean monitoredAlarm;

    public QuoteRequest() {
    }

    public QuoteRequest(String quoteReference, int constructionYear, int priorLosses,
                        int floodBand, double insuredValue, boolean monitoredAlarm) {
        this.quoteReference = quoteReference;
        this.constructionYear = constructionYear;
        this.priorLosses = priorLosses;
        this.floodBand = floodBand;
        this.insuredValue = insuredValue;
        this.monitoredAlarm = monitoredAlarm;
    }
}
