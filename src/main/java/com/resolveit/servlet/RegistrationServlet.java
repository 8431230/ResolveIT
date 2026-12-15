package com.resolveit.servlet;

import com.resolveit.connection.DBConnection;
import com.resolveit.util.ValidationUtil;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.SQLIntegrityConstraintViolationException;
import java.util.Locale;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import org.mindrot.jbcrypt.BCrypt;

@WebServlet("/register")
public class RegistrationServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws IOException {
        response.sendRedirect(request.getContextPath() + "/index.html");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        ValidationUtil.prepareUtf8(request, response);
        String ctx = request.getContextPath();

        String fullName = ValidationUtil.trimToNull(request.getParameter("full_name"));
        String email = ValidationUtil.trimToNull(request.getParameter("email"));
        String password = request.getParameter("password");
        String confirmPassword = request.getParameter("confirm_password");

        if (fullName == null || fullName.length() < 2 || fullName.length() > 100) {
            response.sendRedirect(ctx + "/index.html?error=name");
            return;
        }

        if (email == null || !ValidationUtil.isValidEmail(email)) {
            response.sendRedirect(ctx + "/index.html?error=email");
            return;
        }
        email = email.toLowerCase(Locale.ROOT);

        if (password == null || password.length() < 6 || password.length() > 72) {
            response.sendRedirect(ctx + "/index.html?error=password");
            return;
        }

        if (confirmPassword != null && !password.equals(confirmPassword)) {
            response.sendRedirect(ctx + "/index.html?error=mismatch");
            return;
        }

        String checkSql = "SELECT user_id FROM users WHERE LOWER(email) = ?";
        String insertSql = "INSERT INTO users (full_name, email, password, role) VALUES (?, ?, ?, 'USER')";

        try (Connection con = DBConnection.openConnection()) {
            try (PreparedStatement checkPs = con.prepareStatement(checkSql)) {
                checkPs.setString(1, email);
                try (ResultSet rs = checkPs.executeQuery()) {
                    if (rs.next()) {
                        response.sendRedirect(ctx + "/index.html?error=exists");
                        return;
                    }
                }
            }

            String hashedPassword = BCrypt.hashpw(password, BCrypt.gensalt(10));

            try (PreparedStatement insertPs = con.prepareStatement(insertSql)) {
                insertPs.setString(1, fullName);
                insertPs.setString(2, email);
                insertPs.setString(3, hashedPassword);

                int rows = insertPs.executeUpdate();
                if (rows > 0) {
                    response.sendRedirect(ctx + "/login.html?registered=1");
                } else {
                    response.sendRedirect(ctx + "/index.html?error=server");
                }
            }
        } catch (SQLIntegrityConstraintViolationException e) {
            response.sendRedirect(ctx + "/index.html?error=exists");
        } catch (SQLException e) {
            getServletContext().log("ResolveIT registration error", e);
            response.sendRedirect(ctx + "/index.html?error=server");
        }
    }
}
