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

/**
 * Admin Dashboard overview (/admin): displays real-time ticket & user KPIs,
 * high-priority open queue, and recent complaints.
 */
@WebServlet("/admin")
public class AdminServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        ValidationUtil.prepareUtf8(request, response);
        ValidationUtil.setNoCacheHeaders(response);

        if (AuthUtil.requireAdmin(request, response) == null) {
            return;
        }

        String ticketStatsSql =
            "SELECT COUNT(*) AS total, " +
            "COALESCE(SUM(status = 'Pending'), 0) AS pending, " +
            "COALESCE(SUM(status = 'In Progress'), 0) AS in_progress, " +
            "COALESCE(SUM(status = 'Resolved'), 0) AS resolved, " +
            "COALESCE(SUM(priority = 'High' AND status <> 'Resolved'), 0) AS high_open " +
            "FROM complaints";

        String userStatsSql =
            "SELECT COUNT(*) AS total_users, " +
            "COALESCE(SUM(role = 'USER'), 0) AS standard_users, " +
            "COALESCE(SUM(role = 'ADMIN'), 0) AS admin_users " +
            "FROM users";

        String activeQueueSql =
            "SELECT c.complaint_id, c.title, c.description, c.category, c.priority, " +
            "c.status, c.created_at, c.updated_at, u.full_name, u.email, " +
            "a.full_name AS assigned_admin_name " +
            "FROM complaints c " +
            "JOIN users u ON c.user_id = u.user_id " +
            "LEFT JOIN users a ON c.assigned_admin_id = a.user_id " +
            "WHERE c.status <> 'Resolved' " +
            "ORDER BY CASE c.priority WHEN 'High' THEN 0 WHEN 'Medium' THEN 1 ELSE 2 END, " +
            "CASE c.status WHEN 'Pending' THEN 0 ELSE 1 END, c.created_at DESC " +
            "LIMIT 8";

        String recentSql =
            "SELECT c.complaint_id, c.title, c.description, c.category, c.priority, " +
            "c.status, c.created_at, c.updated_at, u.full_name, u.email, " +
            "a.full_name AS assigned_admin_name " +
            "FROM complaints c " +
            "JOIN users u ON c.user_id = u.user_id " +
            "LEFT JOIN users a ON c.assigned_admin_id = a.user_id " +
            "ORDER BY c.created_at DESC, c.complaint_id DESC " +
            "LIMIT 8";

        try (Connection con = DBConnection.openConnection()) {
            try (PreparedStatement ps = con.prepareStatement(ticketStatsSql);
                 ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    request.setAttribute("total", rs.getInt("total"));
                    request.setAttribute("pending", rs.getInt("pending"));
                    request.setAttribute("inProgress", rs.getInt("in_progress"));
                    request.setAttribute("resolved", rs.getInt("resolved"));
                    request.setAttribute("highOpen", rs.getInt("high_open"));
                }
            }

            try (PreparedStatement ps = con.prepareStatement(userStatsSql);
                 ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    request.setAttribute("totalUsers", rs.getInt("total_users"));
                    request.setAttribute("standardUsers", rs.getInt("standard_users"));
                    request.setAttribute("adminUsers", rs.getInt("admin_users"));
                }
            }

            request.setAttribute("activeQueue", fetchTicketRows(con, activeQueueSql));
            request.setAttribute("recentTickets", fetchTicketRows(con, recentSql));

            AuthUtil.exposeFlashToRequest(request);
            request.getRequestDispatcher("/WEB-INF/admin-dashboard.jsp").forward(request, response);
        } catch (SQLException e) {
            getServletContext().log("ResolveIT admin dashboard error", e);
            request.setAttribute("loadError", "Unable to load admin statistics from the database.");
            request.setAttribute("activeQueue", new ArrayList<>());
            request.setAttribute("recentTickets", new ArrayList<>());
            request.getRequestDispatcher("/WEB-INF/admin-dashboard.jsp").forward(request, response);
        }
    }

    private List<Map<String, Object>> fetchTicketRows(Connection con, String sql) throws SQLException {
        List<Map<String, Object>> rows = new ArrayList<>();
        try (PreparedStatement ps = con.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                Map<String, Object> row = new HashMap<>();
                row.put("id", rs.getInt("complaint_id"));
                row.put("title", rs.getString("title"));
                row.put("description", rs.getString("description"));
                row.put("category", rs.getString("category"));
                row.put("priority", rs.getString("priority"));
                row.put("status", rs.getString("status"));
                row.put("date", rs.getTimestamp("created_at"));
                row.put("updatedAt", rs.getTimestamp("updated_at"));
                row.put("name", rs.getString("full_name"));
                row.put("email", rs.getString("email"));
                row.put("assignedAdmin", rs.getString("assigned_admin_name"));
                rows.add(row);
            }
        }
        return rows;
    }
}
