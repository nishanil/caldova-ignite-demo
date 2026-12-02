package com.caldova.home.access;

import java.security.MessageDigest;
import java.util.Base64;
import java.util.UUID;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpSession;
import org.springframework.stereotype.Service;

@Service
public class CsrfService {

    public static final String PARAMETER_NAME = "_csrf";
    private static final String SESSION_ATTRIBUTE = "csrfToken";

    public String getOrCreateToken(HttpSession session) {
        String token = (String) session.getAttribute(SESSION_ATTRIBUTE);
        if (token == null) {
            token = Base64.getUrlEncoder()
                .withoutPadding()
                .encodeToString(UUID.randomUUID().toString().getBytes());
            session.setAttribute(SESSION_ATTRIBUTE, token);
        }
        return token;
    }

    public boolean isValid(HttpServletRequest request) {
        String expected = (String) request.getSession(false).getAttribute(SESSION_ATTRIBUTE);
        String provided = request.getParameter(PARAMETER_NAME);
        return expected != null
            && provided != null
            && MessageDigest.isEqual(expected.getBytes(), provided.getBytes());
    }
}
