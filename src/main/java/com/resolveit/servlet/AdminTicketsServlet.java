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

/**
 * Admin Manage All Tickets console (/admin/tickets): searchable and filterable queue of all complaints.
 */
@WebServlet("/admin/tickets")
public class AdminTicketsServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        ValidationUtil.prepareUtf8(request, response);
        ValidationUtil.setNoCacheHeaders(response);

        HttpSession session = AuthUtil.requireAdmin(request, response);
        if (session == null) {
            return;
        }
        int currentAdminId = (Integer) session.getAttribute("user_id");

        String statusFilter = ValidationUtil.trimToNull(request.getParameter("status"));
        String priorityFilter = ValidationUtil.trimToNull(request.getParameter("priority"));
        String categoryFilter = ValidationUtil.trimToNull(request.getParameter("category"));
        String assignedFilter = ValidationUtil.trimToNull(request.getParameter("assigned"));
        String searchQuery = ValidationUtil.trimToNull(request.getParameter("q"));

        StringBuilder listSql = new StringBuilder(
            "SELECT c.complaint_id, c.title, c.description, c.category, c.priority, " +
            "c.status, c.admin_response, c.resolution_notes, c.created_at, c.updated_at, " +
            "u.full_name, u.email, a.full_name AS assigned_admin_name " +
            "FROM complaints c " +
            "JOIN users u ON c.user_id = u.user_id " +
            "LEFT JOIN users a ON c.assigned_admin_id = a.user_id " +
            "WHERE 1=1"
        );
        List<Object> params = new ArrayList<>();

        if (statusFilter != null && !"All".equalsIgnoreCase(statusFilter)) {
            listSql.append(" AND c.status = ?");
            params.add(statusFilter);
        }
        if (priorityFilter != null && !"All".equalsIgnoreCase(priorityFilter)) {
            listSql.append(" AND c.priority = ?");
            params.add(priorityFilter);
        }
        if (categoryFilter != null && !"All".equalsIgnoreCase(categoryFilter)) {
            listSql.append(" AND c.category = ?");
            params.add(categoryFilter);
        }
        if ("Unassigned".equalsIgnoreCase(assignedFilter)) {
            listSql.append(" AND c.assigned_admin_id IS NULL");
        } else if ("Mine".equalsIgnoreCase(assignedFilter)) {
            listSql.append(" AND c.assigned_admin_id = ?");
            params.add(currentAdminId);
        } else if (assignedFilter != null && !"All".equalsIgnoreCase(assignedFilter)) {
            try {
                int targetAdminId = Integer.parseInt(assignedFilter);
                listSql.append(" AND c.assigned_admin_id = ?");
                params.add(targetAdminId);
            } catch (NumberFormatException ignored) {
                assignedFilter = "All";
            }
        }
        if (searchQuery != null) {
            listSql.append(
                " AND (c.title LIKE ? OR c.description LIKE ? OR u.full_name LIKE ? " +
                "OR u.email LIKE ? OR CAST(c.complaint_id AS CHAR) LIKE ?)"
            );
            String pattern = "%" + searchQuery + "%";
            params.add(pattern);
            params.add(pattern);
            params.add(pattern);
            params.add(pattern);
            params.add(pattern);
        }
        listSql.append(" ORDER BY c.created_at DESC, c.complaint_id DESC");

        try (Connection con = DBConnection.openConnection()) {
            List<Map<String, Object>> admins = new ArrayList<>();
            try (PreparedStatement admPs = con.prepareStatement(
                    "SELECT user_id, full_name FROM users WHERE role = 'ADMIN' ORDER BY full_name");
                 ResultSet admRs = admPs.executeQuery()) {
                while (admRs.next()) {
                    Map<String, Object> adm = new HashMap<>();
                    adm.put("id", admRs.getInt("user_id"));
                    adm.put("name", admRs.getString("full_name"));
                    admins.add(adm);
                }
            }

            List<Map<String, Object>> complaints = new ArrayList<>();
            try (PreparedStatement ps = con.prepareStatement(listSql.toString())) {
                for (int i = 0; i < params.size(); i++) {
                    ps.setObject(i + 1, params.get(i));
                }
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        Map<String, Object> row = new HashMap<>();
                        row.put("id", rs.getInt("complaint_id"));
                        row.put("title", rs.getString("title"));
                        row.put("description", rs.getString("description"));
                        row.put("category", rs.getString("category"));
                        row.put("priority", rs.getString("priority"));
                        row.put("status", rs.getString("status"));
                        row.put("adminResponse", rs.getString("admin_response"));
                        row.put("resolutionNotes", rs.getString("resolution_notes"));
                        row.put("date", rs.getTimestamp("created_at"));
                        row.put("updatedAt", rs.getTimestamp("updated_at"));
                        row.put("name", rs.getString("full_name"));
                        row.put("email", rs.getString("email"));
                        row.put("assignedAdmin", rs.getString("assigned_admin_name"));
                        complaints.add(row);
                    }
                }
            }

            AuthUtil.exposeFlashToRequest(request);
            request.setAttribute("admins", admins);
            request.setAttribute("complaints", complaints);
            request.setAttribute("filterStatus", statusFilter == null ? "All" : statusFilter);
            request.setAttribute("filterPriority", priorityFilter == null ? "All" : priorityFilter);
            request.setAttribute("filterCategory", categoryFilter == null ? "All" : categoryFilter);
            request.setAttribute("filterAssigned", assignedFilter == null ? "All" : assignedFilter);
            request.setAttribute("searchQuery", searchQuery == null ? "" : searchQuery);

            request.getRequestDispatcher("/WEB-INF/admin-tickets.jsp").forward(request, response);
        } catch (SQLException e) {
            getServletContext().log("ResolveIT admin tickets error", e);
            request.setAttribute("loadError", "Unable to load tickets from the database.");
            request.setAttribute("admins", new ArrayList<>());
            request.setAttribute("complaints", new ArrayList<>());
            request.getRequestDispatcher("/WEB-INF/admin-tickets.jsp").forward(request, response);
        }
    }
}
