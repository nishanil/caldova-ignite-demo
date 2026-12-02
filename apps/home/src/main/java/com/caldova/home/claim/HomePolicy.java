package com.caldova.home.claim;

import java.time.LocalDate;

public class HomePolicy {

    private final String policyNumber;
    private final String customerId;
    private final String customerName;
    private final String policyStatus;
    private final LocalDate coverageStartDate;
    private final LocalDate coverageEndDate;
    private final String propertyType;
    private final String address;

    public HomePolicy(
        String policyNumber,
        String customerId,
        String customerName,
        String policyStatus,
        LocalDate coverageStartDate,
        LocalDate coverageEndDate,
        String propertyType,
        String address
    ) {
        this.policyNumber = policyNumber;
        this.customerId = customerId;
        this.customerName = customerName;
        this.policyStatus = policyStatus;
        this.coverageStartDate = coverageStartDate;
        this.coverageEndDate = coverageEndDate;
        this.propertyType = propertyType;
        this.address = address;
    }

    public String getPolicyNumber() {
        return policyNumber;
    }

    public String getCustomerId() {
        return customerId;
    }

    public String getCustomerName() {
        return customerName;
    }

    public String getPolicyStatus() {
        return policyStatus;
    }

    public LocalDate getCoverageStartDate() {
        return coverageStartDate;
    }

    public LocalDate getCoverageEndDate() {
        return coverageEndDate;
    }

    public String getPropertyType() {
        return propertyType;
    }

    public String getAddress() {
        return address;
    }
}
