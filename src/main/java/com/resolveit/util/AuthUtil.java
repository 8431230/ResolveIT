package com.resolveit.util;

import java.io.IOException;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

/**
 * Session authentication, role verification, and flash message utilities.
 */
public final class AuthUtil {

    public static final String FLASH_SUCCESS = "flashSuccess";
    public static final String FLASH_ERROR = "flashError";

    private AuthUtil() {
    }

    public static HttpSession requireAuthenticatedUser(HttpServletRequest request, HttpServletResponse response)
            throws IOException {
        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("user_id") == null) {
            response.sendRedirect(request.getContextPath() + "/login.html?error=auth");
            return null;
        }
        return session;
    }

    public static HttpSession requireAdmin(HttpServletRequest request, HttpServletResponse response)
            throws IOException {
        HttpSession session = requireAuthenticatedUser(request, response);
        if (session == null) {
            return null;
        }
        String role = (String) session.getAttribute("role");
        if (!"ADMIN".equalsIgnoreCase(role)) {
            if ("USER".equalsIgnoreCase(role)) {
                response.sendRedirect(request.getContextPath() + "/dashboard");
            } else {
                response.sendRedirect(request.getContextPath() + "/login.html?error=auth");
            }
            return null;
        }
        return session;
    }

    public static void setFlash(HttpServletRequest request, String key, String message) {
        HttpSession session = request.getSession(true);
        session.setAttribute(key, message);
    }

    public static String consumeFlash(HttpServletRequest request, String key) {
        HttpSession session = request.getSession(false);
        if (session == null) {
            return null;
        }
        Object value = session.getAttribute(key);
        if (value != null) {
            session.removeAttribute(key);
            return value.toString();
        }
        return null;
    }

    public static void exposeFlashToRequest(HttpServletRequest request) {
        String success = consumeFlash(request, FLASH_SUCCESS);
        String error = consumeFlash(request, FLASH_ERROR);
        if (success != null) {
            request.setAttribute(FLASH_SUCCESS, success);
        }
        if (error != null) {
            request.setAttribute(FLASH_ERROR, error);
        }
    }
}
