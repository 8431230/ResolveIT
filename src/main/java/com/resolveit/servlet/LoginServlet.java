package com.resolveit.servlet;

import com.resolveit.connection.DBConnection;
import com.resolveit.util.ValidationUtil;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.Locale;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import org.mindrot.jbcrypt.BCrypt;

/**
 * Single unified authentication servlet (/login) for both USER and ADMIN roles.
 */
@WebServlet("/login")
public class LoginServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws IOException {
        String ctx = request.getContextPath();
        HttpSession session = request.getSession(false);
        if (session != null && session.getAttribute("user_id") != null) {
            String role = (String) session.getAttribute("role");
            if ("ADMIN".equalsIgnoreCase(role)) {
                response.sendRedirect(ctx + "/admin");
            } else {
                response.sendRedirect(ctx + "/dashboard");
            }
            return;
        }
        response.sendRedirect(ctx + "/login.html");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        ValidationUtil.prepareUtf8(request, response);
        String ctx = request.getContextPath();

        String email = ValidationUtil.trimToNull(request.getParameter("email"));
        String password = request.getParameter("password");
        String selectedRole = ValidationUtil.trimToNull(request.getParameter("role"));

        if (email == null || password == null || password.isEmpty() || selectedRole == null) {
            response.sendRedirect(ctx + "/login.html?error=empty");
            return;
        }

        email = email.toLowerCase(Locale.ROOT);
        selectedRole = selectedRole.toUpperCase(Locale.ROOT);

        if (!"USER".equals(selectedRole) && !"ADMIN".equals(selectedRole)) {
            response.sendRedirect(ctx + "/login.html?error=invalid");
            return;
        }

        String sql = "SELECT user_id, full_name, email, password, role FROM users WHERE LOWER(email) = ?";

        try (Connection con = DBConnection.openConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, email);

            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    response.sendRedirect(ctx + "/login.html?error=invalid");
                    return;
                }

                int userId = rs.getInt("user_id");
                String fullName = rs.getString("full_name");
                String dbEmail = rs.getString("email");
                String storedPassword = rs.getString("password");
                String databaseRole = rs.getString("role");

                if (databaseRole == null) {
                    response.sendRedirect(ctx + "/login.html?error=invalid");
                    return;
                }
                databaseRole = databaseRole.trim().toUpperCase(Locale.ROOT);

                if (!"ADMIN".equals(databaseRole) && !"USER".equals(databaseRole)) {
                    response.sendRedirect(ctx + "/login.html?error=invalid");
                    return;
                }

                // 1. Verify password against stored BCrypt hash (or upgrade legacy plaintext safely)
                boolean passwordMatches = verifyPassword(con, userId, password, storedPassword);
                if (!passwordMatches) {
                    response.sendRedirect(ctx + "/login.html?error=invalid");
                    return;
                }

                // 2. Verify selected role matches authoritative database role
                if (!selectedRole.equals(databaseRole)) {
                    response.sendRedirect(ctx + "/login.html?error=role_mismatch");
                    return;
                }

                // 3. Prevent session fixation
                HttpSession oldSession = request.getSession(false);
                if (oldSession != null) {
                    oldSession.invalidate();
                }

                HttpSession session = request.getSession(true);
                session.setMaxInactiveInterval(30 * 60);
                session.setAttribute("user_id", userId);
                session.setAttribute("full_name", fullName);
                session.setAttribute("email", dbEmail);
                session.setAttribute("role", databaseRole);

                // 4. Redirect to role-appropriate dashboard
                if ("ADMIN".equals(databaseRole)) {
                    response.sendRedirect(ctx + "/admin");
                } else {
                    response.sendRedirect(ctx + "/dashboard");
                }
            }
        } catch (SQLException e) {
            getServletContext().log("ResolveIT login error", e);
            response.sendRedirect(ctx + "/login.html?error=server");
        }
    }

    private static boolean verifyPassword(Connection con, int userId, String rawPassword, String storedPassword)
            throws SQLException {
        if (storedPassword == null) {
            return false;
        }
        if (storedPassword.startsWith("$2")) {
            String normalized = storedPassword;
            if (storedPassword.startsWith("$2b$") || storedPassword.startsWith("$2y$")) {
                normalized = "$2a$" + storedPassword.substring(4);
            }
            try {
                return BCrypt.checkpw(rawPassword, normalized);
            } catch (IllegalArgumentException e) {
                return false;
            }
        }
        if (rawPassword.equals(storedPassword)) {
            String newHash = BCrypt.hashpw(rawPassword, BCrypt.gensalt(10));
            try (PreparedStatement updatePs = con.prepareStatement("UPDATE users SET password = ? WHERE user_id = ?")) {
                updatePs.setString(1, newHash);
                updatePs.setInt(2, userId);
                updatePs.executeUpdate();
            }
            return true;
        }
        return false;
    }
}
