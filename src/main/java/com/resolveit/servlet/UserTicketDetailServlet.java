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
 * Read-only individual ticket detail & admin response timeline for the ticket owner (/ticket?id=<id>).
 * Enforces strict ownership checks so users cannot view or modify other users' private tickets.
 */
@WebServlet("/ticket")
public class UserTicketDetailServlet extends HttpServlet {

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
        String ctx = request.getContextPath();

        Integer complaintId = parsePositiveInt(request.getParameter("id"));
        if (complaintId == null) {
            AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Invalid ticket ID.");
            response.sendRedirect(ctx + "/dashboard");
            return;
        }

        // Strict ownership enforcement: c.user_id = ?
        String ticketSql =
            "SELECT c.complaint_id, c.title, c.description, c.category, c.priority, c.status, " +
            "c.admin_response, c.resolution_notes, c.created_at, c.updated_at, c.resolved_at, " +
            "a.full_name AS assigned_admin_name " +
            "FROM complaints c " +
            "LEFT JOIN users a ON c.assigned_admin_id = a.user_id " +
            "WHERE c.complaint_id = ? AND c.user_id = ?";

        String historySql =
            "SELECT r.status_from, r.status_to, r.priority_to, r.admin_response, r.resolution_notes, " +
            "r.created_at, u.full_name AS admin_name " +
            "FROM ticket_responses r " +
            "JOIN users u ON r.admin_id = u.user_id " +
            "WHERE r.complaint_id = ? " +
            "ORDER BY r.created_at DESC, r.response_id DESC";

        try (Connection con = DBConnection.openConnection()) {
            Map<String, Object> ticket = null;
            try (PreparedStatement ps = con.prepareStatement(ticketSql)) {
                ps.setInt(1, complaintId);
                ps.setInt(2, userId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        ticket = new HashMap<>();
                        ticket.put("id", rs.getInt("complaint_id"));
                        ticket.put("title", rs.getString("title"));
                        ticket.put("description", rs.getString("description"));
                        ticket.put("category", rs.getString("category"));
                        ticket.put("priority", rs.getString("priority"));
                        ticket.put("status", rs.getString("status"));
                        ticket.put("adminResponse", rs.getString("admin_response"));
                        ticket.put("resolutionNotes", rs.getString("resolution_notes"));
                        ticket.put("createdAt", rs.getTimestamp("created_at"));
                        ticket.put("updatedAt", rs.getTimestamp("updated_at"));
                        ticket.put("resolvedAt", rs.getTimestamp("resolved_at"));
                        ticket.put("assignedAdminName", rs.getString("assigned_admin_name"));
                    }
                }
            }

            if (ticket == null) {
                AuthUtil.setFlash(
                    request,
                    AuthUtil.FLASH_ERROR,
                    "Ticket #" + complaintId + " was not found or you do not have permission to view it."
                );
                response.sendRedirect(ctx + "/dashboard");
                return;
            }

            List<Map<String, Object>> history = new ArrayList<>();
            try (PreparedStatement ps = con.prepareStatement(historySql)) {
                ps.setInt(1, complaintId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        Map<String, Object> entry = new HashMap<>();
                        entry.put("statusFrom", rs.getString("status_from"));
                        entry.put("statusTo", rs.getString("status_to"));
                        entry.put("priorityTo", rs.getString("priority_to"));
                        entry.put("adminResponse", rs.getString("admin_response"));
                        entry.put("resolutionNotes", rs.getString("resolution_notes"));
                        entry.put("createdAt", rs.getTimestamp("created_at"));
                        entry.put("adminName", rs.getString("admin_name"));
                        history.add(entry);
                    }
                }
            }

            request.setAttribute("ticket", ticket);
            request.setAttribute("history", history);
            request.getRequestDispatcher("/WEB-INF/user-ticket-detail.jsp").forward(request, response);
        } catch (SQLException e) {
            getServletContext().log("ResolveIT user ticket detail error", e);
            AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Unable to load ticket #" + complaintId + ".");
            response.sendRedirect(ctx + "/dashboard");
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws IOException {
        // Users cannot modify ticket status or resolution
        response.sendError(HttpServletResponse.SC_METHOD_NOT_ALLOWED, "Users cannot modify ticket status.");
    }

    private static Integer parsePositiveInt(String raw) {
        String val = ValidationUtil.trimToNull(raw);
        if (val == null) {
            return null;
        }
        try {
            int parsed = Integer.parseInt(val);
            return parsed > 0 ? parsed : null;
        } catch (NumberFormatException e) {
            return null;
        }
    }
}
