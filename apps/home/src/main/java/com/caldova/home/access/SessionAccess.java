package com.caldova.home.access;

import javax.servlet.http.HttpSession;

public final class SessionAccess {

    public static final String PERSONA = "persona";
    public static final String CUSTOMER_ID = "customerId";
    public static final String CLAIM_DRAFT = "claimDraft";

    private SessionAccess() {
    }

    public static Persona getPersona(HttpSession session) {
        return (Persona) session.getAttribute(PERSONA);
    }

    public static String getCustomerId(HttpSession session) {
        return (String) session.getAttribute(CUSTOMER_ID);
    }
}
