package com.resolveit.servlet;

import com.resolveit.connection.DBConnection;
import com.resolveit.util.AuthUtil;
import com.resolveit.util.ValidationUtil;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

/**
 * Individual ticket view and resolution workspace for Admins (/admin/ticket?id=<id>).
 */
@WebServlet("/admin/ticket")
public class AdminTicketDetailServlet extends HttpServlet {

    private static final Set<String> VALID_STATUSES = Set.of("Pending", "In Progress", "Resolved");
    private static final Set<String> VALID_PRIORITIES = Set.of("Low", "Medium", "High");

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        ValidationUtil.prepareUtf8(request, response);
        ValidationUtil.setNoCacheHeaders(response);

        if (AuthUtil.requireAdmin(request, response) == null) {
            return;
        }

        String ctx = request.getContextPath();
        Integer complaintId = parsePositiveInt(request.getParameter("id"));
        if (complaintId == null) {
            AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Invalid or missing ticket ID.");
            response.sendRedirect(ctx + "/admin/tickets");
            return;
        }

        String ticketSql =
            "SELECT c.complaint_id, c.user_id, c.assigned_admin_id, c.title, c.description, " +
            "c.category, c.priority, c.status, c.admin_response, c.resolution_notes, " +
            "c.created_at, c.updated_at, c.resolved_at, " +
            "u.full_name AS user_name, u.email AS user_email, " +
            "a.full_name AS assigned_admin_name " +
            "FROM complaints c " +
            "JOIN users u ON c.user_id = u.user_id " +
            "LEFT JOIN users a ON c.assigned_admin_id = a.user_id " +
            "WHERE c.complaint_id = ?";

        String adminsSql = "SELECT user_id, full_name, email FROM users WHERE role = 'ADMIN' ORDER BY full_name";

        String historySql =
            "SELECT r.response_id, r.status_from, r.status_to, r.priority_to, " +
            "r.admin_response, r.resolution_notes, r.created_at, u.full_name AS admin_name " +
            "FROM ticket_responses r " +
            "JOIN users u ON r.admin_id = u.user_id " +
            "WHERE r.complaint_id = ? " +
            "ORDER BY r.created_at DESC, r.response_id DESC";

        try (Connection con = DBConnection.openConnection()) {
            Map<String, Object> ticket = null;
            try (PreparedStatement ps = con.prepareStatement(ticketSql)) {
                ps.setInt(1, complaintId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        ticket = new HashMap<>();
                        ticket.put("id", rs.getInt("complaint_id"));
                        ticket.put("userId", rs.getInt("user_id"));
                        ticket.put("assignedAdminId", rs.getObject("assigned_admin_id"));
                        ticket.put("assignedAdminName", rs.getString("assigned_admin_name"));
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
                        ticket.put("userName", rs.getString("user_name"));
                        ticket.put("userEmail", rs.getString("user_email"));
                    }
                }
            }

            if (ticket == null) {
                AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Ticket #" + complaintId + " was not found.");
                response.sendRedirect(ctx + "/admin/tickets");
                return;
            }

            List<Map<String, Object>> admins = new ArrayList<>();
            try (PreparedStatement ps = con.prepareStatement(adminsSql);
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> admin = new HashMap<>();
                    admin.put("id", rs.getInt("user_id"));
                    admin.put("name", rs.getString("full_name"));
                    admin.put("email", rs.getString("email"));
                    admins.add(admin);
                }
            }

            List<Map<String, Object>> history = new ArrayList<>();
            try (PreparedStatement ps = con.prepareStatement(historySql)) {
                ps.setInt(1, complaintId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        Map<String, Object> entry = new HashMap<>();
                        entry.put("id", rs.getInt("response_id"));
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

            AuthUtil.exposeFlashToRequest(request);
            request.setAttribute("ticket", ticket);
            request.setAttribute("admins", admins);
            request.setAttribute("history", history);
            request.getRequestDispatcher("/WEB-INF/admin-ticket-detail.jsp").forward(request, response);
        } catch (SQLException e) {
            getServletContext().log("ResolveIT admin ticket detail error", e);
            AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Unable to load ticket #" + complaintId + ".");
            response.sendRedirect(ctx + "/admin/tickets");
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        ValidationUtil.prepareUtf8(request, response);
        ValidationUtil.setNoCacheHeaders(response);

        HttpSession session = AuthUtil.requireAdmin(request, response);
        if (session == null) {
            return;
        }
        int adminId = (Integer) session.getAttribute("user_id");
        String ctx = request.getContextPath();

        String action = ValidationUtil.trimToNull(request.getParameter("action"));
        if (action == null) {
            action = "resolve";
        }

        Integer complaintId = parsePositiveInt(request.getParameter("complaintId"));
        if (complaintId == null) {
            AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Invalid complaint ID.");
            response.sendRedirect(ctx + "/admin/tickets");
            return;
        }

        if ("delete".equalsIgnoreCase(action)) {
            try (Connection con = DBConnection.openConnection();
                 PreparedStatement ps = con.prepareStatement("DELETE FROM complaints WHERE complaint_id = ?")) {
                ps.setInt(1, complaintId);
                int rows = ps.executeUpdate();
                if (rows > 0) {
                    AuthUtil.setFlash(request, AuthUtil.FLASH_SUCCESS, "Ticket #" + complaintId + " deleted.");
                } else {
                    AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Ticket #" + complaintId + " not found.");
                }
            } catch (SQLException e) {
                getServletContext().log("ResolveIT delete ticket error", e);
                AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Unable to delete ticket #" + complaintId + ".");
            }
            response.sendRedirect(ctx + "/admin/tickets");
            return;
        }

        String status = ValidationUtil.trimToNull(request.getParameter("status"));
        String priority = ValidationUtil.trimToNull(request.getParameter("priority"));
        String assignedRaw = ValidationUtil.trimToNull(request.getParameter("assignedAdminId"));
        String adminResponse = ValidationUtil.trimToNull(request.getParameter("adminResponse"));
        String resolutionNotes = ValidationUtil.trimToNull(request.getParameter("resolutionNotes"));

        if (status == null || !VALID_STATUSES.contains(status)) {
            AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Please select a valid status.");
            response.sendRedirect(ctx + "/admin/ticket?id=" + complaintId);
            return;
        }
        if (priority == null || !VALID_PRIORITIES.contains(priority)) {
            AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Please select a valid priority.");
            response.sendRedirect(ctx + "/admin/ticket?id=" + complaintId);
            return;
        }
        if ((adminResponse != null && adminResponse.length() > 4000)
                || (resolutionNotes != null && resolutionNotes.length() > 4000)) {
            AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Response and resolution notes cannot exceed 4000 characters.");
            response.sendRedirect(ctx + "/admin/ticket?id=" + complaintId);
            return;
        }
        if ("Resolved".equals(status) && adminResponse == null && resolutionNotes == null) {
            AuthUtil.setFlash(
                request,
                AuthUtil.FLASH_ERROR,
                "Please add an admin response or resolution notes before marking the ticket Resolved."
            );
            response.sendRedirect(ctx + "/admin/ticket?id=" + complaintId);
            return;
        }

        Integer assignedAdminId = null;
        if (assignedRaw != null) {
            assignedAdminId = parsePositiveInt(assignedRaw);
            if (assignedAdminId == null) {
                AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Invalid assigned administrator.");
                response.sendRedirect(ctx + "/admin/ticket?id=" + complaintId);
                return;
            }
        }

        try (Connection con = DBConnection.openConnection()) {
            con.setAutoCommit(false);
            try {
                if (assignedAdminId != null) {
                    try (PreparedStatement checkAdmin = con.prepareStatement(
                            "SELECT 1 FROM users WHERE user_id = ? AND role = 'ADMIN'")) {
                        checkAdmin.setInt(1, assignedAdminId);
                        try (ResultSet rs = checkAdmin.executeQuery()) {
                            if (!rs.next()) {
                                con.rollback();
                                AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Selected assignee is not an administrator.");
                                response.sendRedirect(ctx + "/admin/ticket?id=" + complaintId);
                                return;
                            }
                        }
                    }
                }

                String previousStatus;
                try (PreparedStatement lockPs = con.prepareStatement(
                        "SELECT status FROM complaints WHERE complaint_id = ? FOR UPDATE")) {
                    lockPs.setInt(1, complaintId);
                    try (ResultSet rs = lockPs.executeQuery()) {
                        if (!rs.next()) {
                            con.rollback();
                            AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Ticket #" + complaintId + " was not found.");
                            response.sendRedirect(ctx + "/admin/tickets");
                            return;
                        }
                        previousStatus = rs.getString("status");
                    }
                }

                String updateSql =
                    "UPDATE complaints SET status = ?, priority = ?, assigned_admin_id = ?, " +
                    "admin_response = ?, resolution_notes = ?, " +
                    "resolved_at = CASE WHEN ? = 'Resolved' THEN COALESCE(resolved_at, CURRENT_TIMESTAMP) ELSE NULL END " +
                    "WHERE complaint_id = ?";

                try (PreparedStatement updatePs = con.prepareStatement(updateSql)) {
                    updatePs.setString(1, status);
                    updatePs.setString(2, priority);
                    if (assignedAdminId != null) {
                        updatePs.setInt(3, assignedAdminId);
                    } else {
                        updatePs.setNull(3, Types.INTEGER);
                    }
                    updatePs.setString(4, adminResponse);
                    updatePs.setString(5, resolutionNotes);
                    updatePs.setString(6, status);
                    updatePs.setInt(7, complaintId);
                    updatePs.executeUpdate();
                }

                String historyInsertSql =
                    "INSERT INTO ticket_responses " +
                    "(complaint_id, admin_id, status_from, status_to, priority_to, admin_response, resolution_notes) " +
                    "VALUES (?, ?, ?, ?, ?, ?, ?)";

                try (PreparedStatement histPs = con.prepareStatement(historyInsertSql)) {
                    histPs.setInt(1, complaintId);
                    histPs.setInt(2, adminId);
                    histPs.setString(3, previousStatus);
                    histPs.setString(4, status);
                    histPs.setString(5, priority);
                    histPs.setString(6, adminResponse);
                    histPs.setString(7, resolutionNotes);
                    histPs.executeUpdate();
                }

                con.commit();
                AuthUtil.setFlash(
                    request,
                    AuthUtil.FLASH_SUCCESS,
                    "Ticket #" + complaintId + " saved — Status: \"" + status + "\", Priority: \"" + priority + "\"."
                );
            } catch (SQLException ex) {
                con.rollback();
                throw ex;
            }
        } catch (SQLException e) {
            getServletContext().log("ResolveIT update ticket resolution error", e);
            AuthUtil.setFlash(request, AuthUtil.FLASH_ERROR, "Database error while saving ticket #" + complaintId + ".");
        }

        response.sendRedirect(ctx + "/admin/ticket?id=" + complaintId);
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
