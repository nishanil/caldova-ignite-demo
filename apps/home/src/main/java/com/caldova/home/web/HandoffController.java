package com.caldova.home.web;

import com.caldova.home.access.HandoffPayload;
import com.caldova.home.access.HandoffTokenService;
import com.caldova.home.access.InvalidHandoffException;
import com.caldova.home.access.Persona;
import com.caldova.home.access.SessionAccess;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpSession;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;

@Controller
public class HandoffController {

    private final HandoffTokenService tokenService;

    public HandoffController(HandoffTokenService tokenService) {
        this.tokenService = tokenService;
    }

    @GetMapping("/")
    @ResponseStatus(HttpStatus.UNAUTHORIZED)
    public String accessRequired() {
        return "access-required";
    }

    @GetMapping("/handoff")
    public String handoff(@RequestParam String token, HttpServletRequest request) {
        HandoffPayload payload = tokenService.consume(token);
        HttpSession session = request.getSession(true);
        request.changeSessionId();
        session.setAttribute(SessionAccess.PERSONA, payload.getPersona());
        session.setAttribute(SessionAccess.CUSTOMER_ID, payload.getCustomerId());

        return payload.getPersona() == Persona.CUSTOMER
            ? "redirect:/customer/policies"
            : "redirect:/adjuster/claims";
    }

    @PostMapping("/logout")
    public String logout(HttpServletRequest request) {
        HttpSession session = request.getSession(false);
        if (session != null) {
            session.invalidate();
        }
        return "logged-out";
    }

    @ExceptionHandler(InvalidHandoffException.class)
    @ResponseStatus(HttpStatus.UNAUTHORIZED)
    public String invalidHandoff(InvalidHandoffException exception, Model model) {
        model.addAttribute("errorMessage", exception.getMessage());
        return "access-required";
    }
}
