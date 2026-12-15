package com.resolveit.servlet;

import com.resolveit.connection.DBConnection;
import com.resolveit.util.AuthUtil;
import com.resolveit.util.ValidationUtil;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/dashboard")
public class DashboardServlet extends HttpServlet {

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
        String statusFilter = ValidationUtil.trimToNull(request.getParameter("status"));
        String categoryFilter = ValidationUtil.trimToNull(request.getParameter("category"));
        String searchQuery = ValidationUtil.trimToNull(request.getParameter("q"));

        String countSql =
            "SELECT COUNT(*) AS total, " +
            "COALESCE(SUM(status = 'Pending'), 0) AS pending, " +
            "COALESCE(SUM(status = 'In Progress'), 0) AS in_progress, " +
            "COALESCE(SUM(status = 'Resolved'), 0) AS resolved " +
            "FROM complaints WHERE user_id = ?";

        StringBuilder listSql = new StringBuilder(
            "SELECT c.complaint_id, c.title, c.description, c.category, c.priority, c.status, " +
            "c.admin_response, c.resolution_notes, c.created_at, c.updated_at, c.resolved_at, " +
            "a.full_name AS assigned_admin_name " +
            "FROM complaints c " +
            "LEFT JOIN users a ON c.assigned_admin_id = a.user_id " +
            "WHERE c.user_id = ?"
        );
        List<Object> params = new ArrayList<>();
        params.add(userId);

        if (statusFilter != null && !"All".equalsIgnoreCase(statusFilter)) {
            listSql.append(" AND c.status = ?");
            params.add(statusFilter);
        }
        if (categoryFilter != null && !"All".equalsIgnoreCase(categoryFilter)) {
            listSql.append(" AND c.category = ?");
            params.add(categoryFilter);
        }
        if (searchQuery != null) {
            listSql.append(" AND (c.title LIKE ? OR c.description LIKE ? OR CAST(c.complaint_id AS CHAR) LIKE ?)");
            String pattern = "%" + searchQuery + "%";
            params.add(pattern);
            params.add(pattern);
            params.add(pattern);
        }
        listSql.append(" ORDER BY c.created_at DESC, c.complaint_id DESC");

        try (Connection con = DBConnection.openConnection()) {
            try (PreparedStatement countPs = con.prepareStatement(countSql)) {
                countPs.setInt(1, userId);
                try (ResultSet countRs = countPs.executeQuery()) {
                    if (countRs.next()) {
                        request.setAttribute("total", countRs.getInt("total"));
                        request.setAttribute("pending", countRs.getInt("pending"));
                        request.setAttribute("inProgress", countRs.getInt("in_progress"));
                        request.setAttribute("resolved", countRs.getInt("resolved"));
                    }
                }
            }

            List<Map<String, Object>> complaints = new ArrayList<>();
            try (PreparedStatement complaintPs = con.prepareStatement(listSql.toString())) {
                for (int i = 0; i < params.size(); i++) {
                    complaintPs.setObject(i + 1, params.get(i));
                }
                try (ResultSet rs = complaintPs.executeQuery()) {
                    while (rs.next()) {
                        Map<String, Object> complaint = new HashMap<>();
                        complaint.put("id", rs.getInt("complaint_id"));
                        complaint.put("title", rs.getString("title"));
                        complaint.put("description", rs.getString("description"));
                        complaint.put("category", rs.getString("category"));
                        complaint.put("priority", rs.getString("priority"));
                        complaint.put("status", rs.getString("status"));
                        complaint.put("adminResponse", rs.getString("admin_response"));
                        complaint.put("resolutionNotes", rs.getString("resolution_notes"));
                        complaint.put("date", rs.getTimestamp("created_at"));
                        complaint.put("updatedAt", rs.getTimestamp("updated_at"));
                        complaint.put("resolvedAt", rs.getTimestamp("resolved_at"));
                        complaint.put("assignedAdmin", rs.getString("assigned_admin_name"));
                        complaints.add(complaint);
                    }
                }
            }

            AuthUtil.exposeFlashToRequest(request);
            request.setAttribute("complaints", complaints);
            request.setAttribute("filterStatus", statusFilter == null ? "All" : statusFilter);
            request.setAttribute("filterCategory", categoryFilter == null ? "All" : categoryFilter);
            request.setAttribute("searchQuery", searchQuery == null ? "" : searchQuery);

            request.getRequestDispatcher("/dashboard.jsp").forward(request, response);
        } catch (SQLException e) {
            getServletContext().log("ResolveIT dashboard error", e);
            request.setAttribute("loadError", "Unable to load your complaints right now. Please try again.");
            request.setAttribute("complaints", new ArrayList<>());
            request.getRequestDispatcher("/dashboard.jsp").forward(request, response);
        }
    }
}
