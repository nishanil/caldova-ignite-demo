package com.caldova.home.web;

import javax.validation.constraints.NotBlank;
import javax.validation.constraints.Size;

public class PolicySearchForm {

    @NotBlank(message = "Enter a policy number.")
    @Size(max = 32, message = "Policy number is too long.")
    private String policyNumber;

    public String getPolicyNumber() {
        return policyNumber;
    }

    public void setPolicyNumber(String policyNumber) {
        this.policyNumber = policyNumber;
    }
}
