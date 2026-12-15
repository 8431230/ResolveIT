<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, java.text.SimpleDateFormat, com.resolveit.util.ValidationUtil" %>
<%
    if (session == null || session.getAttribute("user_id") == null) {
        response.sendRedirect(request.getContextPath() + "/login.html?error=auth");
        return;
    }

    Map<String, Object> ticket = (Map<String, Object>) request.getAttribute("ticket");
    if (ticket == null) {
        response.sendRedirect(request.getContextPath() + "/dashboard");
        return;
    }

    String activeNav = "dashboard";
    int ticketId = (Integer) ticket.get("id");
    String topbarTitle = "Ticket #" + ticketId + " Details";

    String title = String.valueOf(ticket.get("title"));
    String description = ticket.get("description") == null ? "" : String.valueOf(ticket.get("description"));
    String category = ticket.get("category") == null ? "Other" : String.valueOf(ticket.get("category"));
    String priority = ticket.get("priority") == null ? "Medium" : String.valueOf(ticket.get("priority"));
    String status = ticket.get("status") == null ? "Pending" : String.valueOf(ticket.get("status"));
    String adminResponse = ticket.get("adminResponse") == null ? "" : String.valueOf(ticket.get("adminResponse"));
    String resolutionNotes = ticket.get("resolutionNotes") == null ? "" : String.valueOf(ticket.get("resolutionNotes"));
    String assignedAdminName = ticket.get("assignedAdminName") == null ? "Pending Assignment" : String.valueOf(ticket.get("assignedAdminName"));

    List<Map<String, Object>> history = (List<Map<String, Object>>) request.getAttribute("history");
    if (history == null) history = new ArrayList<>();

    SimpleDateFormat dateFormat = new SimpleDateFormat("dd MMM yyyy, hh:mm a");
    String createdAt = ticket.get("createdAt") == null ? "-" : dateFormat.format(ticket.get("createdAt"));
    String updatedAt = ticket.get("updatedAt") == null ? "-" : dateFormat.format(ticket.get("updatedAt"));
    String resolvedAt = ticket.get("resolvedAt") == null ? "Not resolved yet" : dateFormat.format(ticket.get("resolvedAt"));

    String statusClass = "badge-pending";
    if ("In Progress".equalsIgnoreCase(status)) statusClass = "badge-progress";
    else if ("Resolved".equalsIgnoreCase(status)) statusClass = "badge-resolved";

    String priorityClass = "badge-medium";
    if ("High".equalsIgnoreCase(priority)) priorityClass = "badge-high";
    else if ("Low".equalsIgnoreCase(priority)) priorityClass = "badge-low";
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>ResolveIT | Ticket #<%= ticketId %></title>
    <link rel="stylesheet" href="<%= request.getContextPath() %>/assets/css/app.css">
</head>
<body>

<%@ include file="/WEB-INF/includes/shell-top.jspf" %>

<div class="page-header">
    <div>
        <div style="display:flex; align-items:center; gap:10px; flex-wrap:wrap; margin-bottom:6px;">
            <span class="ticket-id" style="font-size:16px;">Ticket #<%= ticketId %></span>
            <span class="badge <%= statusClass %>"><span class="badge-dot"></span><%= ValidationUtil.escapeHtml(status) %></span>
            <span class="badge <%= priorityClass %>"><%= ValidationUtil.escapeHtml(priority) %> Priority</span>
            <span class="badge badge-category"><%= ValidationUtil.escapeHtml(category) %></span>
        </div>
        <h1><%= ValidationUtil.escapeHtml(title) %></h1>
        <p>Read-only ticket status and administrator resolution updates.</p>
    </div>
    <a href="<%= ctx %>/dashboard" class="btn btn-secondary">&larr; Back to Dashboard</a>
</div>

<div style="display:grid; gap:22px;">
    <section class="surface-card">
        <div class="card-header">
            <h2>Ticket Summary &amp; Resolution</h2>
        </div>
        <div class="card-body">
            <div class="meta-grid">
                <div class="meta-item">
                    <span>Ticket ID</span>
                    <strong>#<%= ticketId %></strong>
                </div>
                <div class="meta-item">
                    <span>Current Status</span>
                    <strong><%= ValidationUtil.escapeHtml(status) %></strong>
                </div>
                <div class="meta-item">
                    <span>Category &amp; Priority</span>
                    <strong><%= ValidationUtil.escapeHtml(category) %> &bull; <%= ValidationUtil.escapeHtml(priority) %></strong>
                </div>
                <div class="meta-item">
                    <span>Assigned Support Admin</span>
                    <strong><%= ValidationUtil.escapeHtml(assignedAdminName) %></strong>
                </div>
                <div class="meta-item">
                    <span>Submitted On</span>
                    <strong><%= ValidationUtil.escapeHtml(createdAt) %></strong>
                </div>
                <div class="meta-item">
                    <span>Last Updated</span>
                    <strong><%= ValidationUtil.escapeHtml(updatedAt) %></strong>
                </div>
                <div class="meta-item">
                    <span>Resolved On</span>
                    <strong><%= ValidationUtil.escapeHtml(resolvedAt) %></strong>
                </div>
            </div>

            <div style="margin-bottom:18px;">
                <div class="form-label">Your Complaint Description</div>
                <div class="modal-description"><%= ValidationUtil.escapeHtml(description) %></div>
            </div>

            <div style="margin-bottom:18px;">
                <div class="form-label">Admin Response</div>
                <% if (adminResponse.isEmpty()) { %>
                    <div class="modal-description" style="color:#64748b;">
                        Our support team has not posted a response yet. Please check back soon.
                    </div>
                <% } else { %>
                    <div class="response-box"><%= ValidationUtil.escapeHtml(adminResponse) %></div>
                <% } %>
            </div>

            <% if (!resolutionNotes.isEmpty()) { %>
                <div>
                    <div class="form-label">Resolution Details</div>
                    <div class="resolution-box"><%= ValidationUtil.escapeHtml(resolutionNotes) %></div>
                </div>
            <% } %>
        </div>
    </section>

    <section class="surface-card">
        <div class="card-header">
            <h2>Support Update History (<%= history.size() %>)</h2>
        </div>
        <div class="card-body">
            <% if (history.isEmpty()) { %>
                <p style="color:#64748b;">No status changes or admin responses have been recorded yet.</p>
            <% } else { %>
                <div class="timeline">
                    <% for (Map<String, Object> h : history) {
                        String hTo = String.valueOf(h.get("statusTo"));
                        String hFrom = h.get("statusFrom") == null ? "-" : String.valueOf(h.get("statusFrom"));
                        String hAdmin = String.valueOf(h.get("adminName"));
                        String hDate = h.get("createdAt") == null ? "-" : dateFormat.format(h.get("createdAt"));
                        String hResp = h.get("adminResponse") == null ? "" : String.valueOf(h.get("adminResponse"));
                        String hNotes = h.get("resolutionNotes") == null ? "" : String.valueOf(h.get("resolutionNotes"));
                    %>
                        <div class="timeline-item <%= "Resolved".equalsIgnoreCase(hTo) ? "resolved-entry" : "" %>">
                            <div class="timeline-header">
                                <div>
                                    <strong><%= ValidationUtil.escapeHtml(hAdmin) %></strong>
                                    &nbsp;&bull;&nbsp;
                                    Status: <strong><%= ValidationUtil.escapeHtml(hFrom) %> &rarr; <%= ValidationUtil.escapeHtml(hTo) %></strong>
                                </div>
                                <span><%= ValidationUtil.escapeHtml(hDate) %></span>
                            </div>
                            <% if (!hResp.isEmpty()) { %>
                                <div style="margin-top:6px;">
                                    <span style="font-size:12px; font-weight:700; color:#1e3a8a;">Admin Response:</span>
                                    <div style="font-size:13.5px; color:#1e293b; white-space:pre-wrap; margin-top:2px;"><%= ValidationUtil.escapeHtml(hResp) %></div>
                                </div>
                            <% } %>
                            <% if (!hNotes.isEmpty()) { %>
                                <div style="margin-top:8px;">
                                    <span style="font-size:12px; font-weight:700; color:#15803d;">Resolution Notes:</span>
                                    <div style="font-size:13.5px; color:#1e293b; white-space:pre-wrap; margin-top:2px;"><%= ValidationUtil.escapeHtml(hNotes) %></div>
                                </div>
                            <% } %>
                        </div>
                    <% } %>
                </div>
            <% } %>
        </div>
    </section>
</div>

<%@ include file="/WEB-INF/includes/shell-bottom.jspf" %>
<script src="<%= request.getContextPath() %>/assets/js/app.js"></script>
</body>
</html>
