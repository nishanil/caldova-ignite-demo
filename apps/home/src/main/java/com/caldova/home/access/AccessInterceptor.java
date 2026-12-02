package com.caldova.home.access;

import java.io.IOException;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;

@Component
public class AccessInterceptor implements HandlerInterceptor {

    private final CsrfService csrfService;

    public AccessInterceptor(CsrfService csrfService) {
        this.csrfService = csrfService;
    }

    @Override
    public boolean preHandle(
        HttpServletRequest request,
        HttpServletResponse response,
        Object handler
    ) throws IOException {
        HttpSession session = request.getSession(false);
        Persona persona = session == null ? null : SessionAccess.getPersona(session);

        if (persona == null) {
            response.sendError(HttpStatus.UNAUTHORIZED.value(), "A valid Caldova handoff is required.");
            return false;
        }

        String path = request.getRequestURI().substring(request.getContextPath().length());
        if (path.startsWith("/customer/") && persona != Persona.CUSTOMER) {
            response.sendError(HttpStatus.FORBIDDEN.value(), "Customer access is required.");
            return false;
        }
        if (path.startsWith("/adjuster/") && persona != Persona.ADJUSTER) {
            response.sendError(HttpStatus.FORBIDDEN.value(), "Adjuster access is required.");
            return false;
        }

        if (HttpMethod.POST.matches(request.getMethod()) && !csrfService.isValid(request)) {
            response.sendError(HttpStatus.FORBIDDEN.value(), "The form token is invalid.");
            return false;
        }

        return true;
    }
}
