package com.resolveit.servlet;

import com.resolveit.connection.DBConnection;
import com.resolveit.util.AuthUtil;
import com.resolveit.util.ValidationUtil;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.Set;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/complaint")
public class ComplaintServlet extends HttpServlet {

    private static final Set<String> VALID_CATEGORIES = Set.of(
        "Hardware", "Software", "Network", "Access & Account", "Other"
    );

    private static final Set<String> VALID_PRIORITIES = Set.of(
        "Low", "Medium", "High"
    );

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        ValidationUtil.prepareUtf8(request, response);
        ValidationUtil.setNoCacheHeaders(response);

        if (AuthUtil.requireAuthenticatedUser(request, response) == null) {
            return;
        }
        request.getRequestDispatcher("/WEB-INF/complaint.jsp").forward(request, response);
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
        String title = ValidationUtil.trimToNull(request.getParameter("title"));
        String category = ValidationUtil.trimToNull(request.getParameter("category"));
        String priority = ValidationUtil.trimToNull(request.getParameter("priority"));
        String description = ValidationUtil.trimToNull(request.getParameter("description"));

        if (priority == null) {
            priority = "Medium";
        }

        String error = null;
        if (title == null || title.length() < 3 || title.length() > 150) {
            error = "Please enter a complaint title between 3 and 150 characters.";
        } else if (category == null || !VALID_CATEGORIES.contains(category)) {
            error = "Please select a valid complaint category.";
        } else if (!VALID_PRIORITIES.contains(priority)) {
            error = "Please select a valid priority level.";
        } else if (description == null || description.length() < 10 || description.length() > 2000) {
            error = "Please describe your issue in detail (10 to 2000 characters).";
        }

        if (error != null) {
            request.setAttribute("errorMessage", error);
            request.setAttribute("valTitle", title == null ? "" : title);
            request.setAttribute("valCategory", category == null ? "" : category);
            request.setAttribute("valPriority", priority);
            request.setAttribute("valDescription", description == null ? "" : description);
            request.getRequestDispatcher("/WEB-INF/complaint.jsp").forward(request, response);
            return;
        }

        String sql = "INSERT INTO complaints (user_id, title, description, category, priority, status) "
                   + "VALUES (?, ?, ?, ?, ?, 'Pending')";

        try (Connection con = DBConnection.openConnection();
             PreparedStatement ps = con.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {

            ps.setInt(1, userId);
            ps.setString(2, title);
            ps.setString(3, description);
            ps.setString(4, category);
            ps.setString(5, priority);

            int result = ps.executeUpdate();
            int complaintId = 0;
            if (result > 0) {
                try (ResultSet rs = ps.getGeneratedKeys()) {
                    if (rs.next()) {
                        complaintId = rs.getInt(1);
                    }
                }
            }

            AuthUtil.setFlash(
                request,
                AuthUtil.FLASH_SUCCESS,
                "Ticket #" + complaintId + " submitted successfully! Our IT support team will review it shortly."
            );
            response.sendRedirect(request.getContextPath() + "/dashboard");
        } catch (SQLException e) {
            getServletContext().log("ResolveIT complaint submission error", e);
            request.setAttribute("errorMessage", "Unable to submit your complaint right now. Please try again.");
            request.setAttribute("valTitle", title);
            request.setAttribute("valCategory", category);
            request.setAttribute("valPriority", priority);
            request.setAttribute("valDescription", description);
            request.getRequestDispatcher("/WEB-INF/complaint.jsp").forward(request, response);
        }
    }
}
