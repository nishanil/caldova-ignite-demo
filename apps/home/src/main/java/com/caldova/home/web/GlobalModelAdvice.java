package com.caldova.home.web;

import com.caldova.home.access.CsrfService;
import com.caldova.home.access.SessionAccess;
import javax.servlet.http.HttpServletRequest;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.ControllerAdvice;
import org.springframework.web.bind.annotation.ModelAttribute;

@ControllerAdvice
public class GlobalModelAdvice {

    private final CsrfService csrfService;
    private final String caldovaPortalUrl;

    public GlobalModelAdvice(
        CsrfService csrfService,
        @Value("${caldova.portal-base-url}") String caldovaPortalBaseUrl
    ) {
        this.csrfService = csrfService;
        this.caldovaPortalUrl = caldovaPortalBaseUrl.replaceAll("/+$", "") + "/Portal/Index";
    }

    @ModelAttribute("csrfToken")
    public String csrfToken(HttpServletRequest request) {
        return csrfService.getOrCreateToken(request.getSession());
    }

    @ModelAttribute("currentPersona")
    public Object currentPersona(HttpServletRequest request) {
        return SessionAccess.getPersona(request.getSession());
    }

    @ModelAttribute("caldovaPortalUrl")
    public String caldovaPortalUrl() {
        return caldovaPortalUrl;
    }
}
