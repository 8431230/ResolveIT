package com.resolveit.servlet;

import com.resolveit.connection.DBConnection;
import com.resolveit.util.AuthUtil;
import com.resolveit.util.ValidationUtil;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import org.mindrot.jbcrypt.BCrypt;

@WebServlet("/profile")
public class ProfileServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        ValidationUtil.prepareUtf8(request, response);
        ValidationUtil.setNoCacheHeaders(response);

        HttpSession session = AuthUtil.requireAuthenticatedUser(request, response);
        if (session == null) {
            return;
        }

        int userId = (Integer) session.getAttribute("user_id");

        String userSql = "SELECT full_name, email, role FROM users WHERE user_id = ?";
        String statsSql =
            "SELECT COUNT(*) AS total, COALESCE(SUM(status = 'Resolved'), 0) AS resolved " +
            "FROM complaints WHERE user_id = ?";

        try (Connection con = DBConnection.openConnection()) {
            try (PreparedStatement ps = con.prepareStatement(userSql)) {
                ps.setInt(1, userId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        String fullName = rs.getString("full_name");
                        String email = rs.getString("email");
                        String role = rs.getString("role");
                        session.setAttribute("full_name", fullName);
                        session.setAttribute("email", email);
                        session.setAttribute("role", role);
                        request.setAttribute("profileName", fullName);
                        request.setAttribute("profileEmail", email);
                        request.setAttribute("profileRole", role);
                    }
                }
            }

            try (PreparedStatement statsPs = con.prepareStatement(statsSql)) {
                statsPs.setInt(1, userId);
                try (ResultSet rs = statsPs.executeQuery()) {
                    if (rs.next()) {
                        request.setAttribute("totalTickets", rs.getInt("total"));
                        request.setAttribute("resolvedTickets", rs.getInt("resolved"));
                    }
                }
            }

            AuthUtil.exposeFlashToRequest(request);
            request.getRequestDispatcher("/WEB-INF/profile.jsp").forward(request, response);
        } catch (SQLException e) {
            getServletContext().log("ResolveIT profile load error", e);
            request.setAttribute("flashError", "Unable to load profile details.");
            request.getRequestDispatcher("/WEB-INF/profile.jsp").forward(request, response);
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        ValidationUtil.prepareUtf8(request, response);
        ValidationUtil.setNoCacheHeaders(response);

        HttpSession session = AuthUtil.requireAuthenticatedUser(request, response);
        if (session == null) {
            return;
        }

        int userId = (Integer) session.getAttribute("user_id");
        String ctx = request.getContextPath();
        String action = ValidationUtil.trimToNull(request.getParameter("action"));

        if ("updateProfile".equals(action)) {
            String fullName = ValidationUtil.trimToNull(request.getParameter("full_name"));
            if (fullName == null || fullName.length() < 2 || fullName.length() > 100) {
                AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Full name must be between 2 and 100 characters.");
                response.sendRedirect(ctx + "/profile");
                return;
            }

            String sql = "UPDATE users SET full_name = ? WHERE user_id = ?";
            try (Connection con = DBConnection.openConnection();
                 PreparedStatement ps = con.prepareStatement(sql)) {
                ps.setString(1, fullName);
                ps.setInt(2, userId);
                int updated = ps.executeUpdate();
                if (updated > 0) {
                    session.setAttribute("full_name", fullName);
                    AuthUtil.setFlash(request, AuthUtil.FLASH_SUCCESS, "Profile details updated successfully.");
                } else {
                    AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Unable to update profile.");
                }
            } catch (SQLException e) {
                getServletContext().log("ResolveIT profile update error", e);
                AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Database error while updating profile.");
            }
            response.sendRedirect(ctx + "/profile");
            return;
        }

        if ("changePassword".equals(action)) {
            String currentPassword = request.getParameter("current_password");
            String newPassword = request.getParameter("new_password");
            String confirmPassword = request.getParameter("confirm_password");

            if (currentPassword == null || currentPassword.isEmpty()
                    || newPassword == null || newPassword.length() < 6 || newPassword.length() > 72) {
                AuthUtil.setFlash(
                    request,
                    AuthUtil.FLASH_ERROR,
                    "Please enter your current password and a new password (6 to 72 characters)."
                );
                response.sendRedirect(ctx + "/profile");
                return;
            }

            if (!newPassword.equals(confirmPassword)) {
                AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "New password and confirmation do not match.");
                response.sendRedirect(ctx + "/profile");
                return;
            }

            String selectSql = "SELECT password FROM users WHERE user_id = ?";
            String updateSql = "UPDATE users SET password = ? WHERE user_id = ?";

            try (Connection con = DBConnection.openConnection()) {
                String storedPassword = null;
                try (PreparedStatement ps = con.prepareStatement(selectSql)) {
                    ps.setInt(1, userId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            storedPassword = rs.getString("password");
                        }
                    }
                }

                boolean matches = storedPassword != null && (
                    storedPassword.startsWith("$2")
                        ? BCrypt.checkpw(currentPassword, storedPassword)
                        : currentPassword.equals(storedPassword)
                );

                if (!matches) {
                    AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Your current password is incorrect.");
                    response.sendRedirect(ctx + "/profile");
                    return;
                }

                String newHash = BCrypt.hashpw(newPassword, BCrypt.gensalt(10));
                try (PreparedStatement ps = con.prepareStatement(updateSql)) {
                    ps.setString(1, newHash);
                    ps.setInt(2, userId);
                    ps.executeUpdate();
                }

                AuthUtil.setFlash(request, AuthUtil.FLASH_SUCCESS, "Password changed successfully.");
            } catch (SQLException e) {
                getServletContext().log("ResolveIT password update error", e);
                AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Unable to change password right now.");
            }
            response.sendRedirect(ctx + "/profile");
            return;
        }

        AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Unsupported profile action.");
        response.sendRedirect(ctx + "/profile");
    }
}
