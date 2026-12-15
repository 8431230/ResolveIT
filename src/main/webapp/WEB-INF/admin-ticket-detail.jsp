<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, java.text.SimpleDateFormat, com.resolveit.util.ValidationUtil" %>
<%
    if (session == null || session.getAttribute("role") == null ||
        !"ADMIN".equalsIgnoreCase((String) session.getAttribute("role"))) {
        response.sendRedirect(request.getContextPath() + "/login.html?error=auth");
        return;
    }

    Map<String, Object> ticket = (Map<String, Object>) request.getAttribute("ticket");
    if (ticket == null) {
        response.sendRedirect(request.getContextPath() + "/admin/tickets");
        return;
    }

    String activeNav = "admin-resolve";
    int ticketId = (Integer) ticket.get("id");
    String topbarTitle = "Ticket Resolution — #" + ticketId;

    String title = String.valueOf(ticket.get("title"));
    String description = ticket.get("description") == null ? "" : String.valueOf(ticket.get("description"));
    String category = ticket.get("category") == null ? "Other" : String.valueOf(ticket.get("category"));
    String priority = ticket.get("priority") == null ? "Medium" : String.valueOf(ticket.get("priority"));
    String status = ticket.get("status") == null ? "Pending" : String.valueOf(ticket.get("status"));
    String adminResponse = ticket.get("adminResponse") == null ? "" : String.valueOf(ticket.get("adminResponse"));
    String resolutionNotes = ticket.get("resolutionNotes") == null ? "" : String.valueOf(ticket.get("resolutionNotes"));
    String userName = String.valueOf(ticket.get("userName"));
    String userEmail = String.valueOf(ticket.get("userEmail"));
    int ownerId = (Integer) ticket.get("userId");
    Object assignedIdObj = ticket.get("assignedAdminId");
    String assignedAdminId = assignedIdObj == null ? "" : String.valueOf(assignedIdObj);
    String assignedAdminName = ticket.get("assignedAdminName") == null ? "Unassigned" : String.valueOf(ticket.get("assignedAdminName"));

    List<Map<String, Object>> admins = (List<Map<String, Object>>) request.getAttribute("admins");
    if (admins == null) admins = new ArrayList<>();
    List<Map<String, Object>> history = (List<Map<String, Object>>) request.getAttribute("history");
    if (history == null) history = new ArrayList<>();

    String flashSuccess = (String) request.getAttribute("flashSuccess");
    String flashError = (String) request.getAttribute("flashError");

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
        <p>Submitted by <strong><%= ValidationUtil.escapeHtml(userName) %></strong> (<%= ValidationUtil.escapeHtml(userEmail) %>)</p>
    </div>
    <div style="display:flex; gap:10px; flex-wrap:wrap;">
        <a href="<%= ctx %>/admin/tickets" class="btn btn-secondary">&larr; All Tickets</a>
    </div>
</div>

<% if (flashSuccess != null) { %>
    <div class="alert alert-success" role="status"><%= ValidationUtil.escapeHtml(flashSuccess) %></div>
<% } %>
<% if (flashError != null) { %>
    <div class="alert alert-error" role="alert"><%= ValidationUtil.escapeHtml(flashError) %></div>
<% } %>

<div class="split-grid">
    <!-- Left Column: Complete Ticket Details + History -->
    <div style="display:grid; gap:22px;">
        <section class="surface-card">
            <div class="card-header">
                <h2>Complaint Information</h2>
            </div>
            <div class="card-body">
                <div class="meta-grid">
                    <div class="meta-item">
                        <span>Ticket ID</span>
                        <strong>#<%= ticketId %></strong>
                    </div>
                    <div class="meta-item">
                        <span>User</span>
                        <strong><%= ValidationUtil.escapeHtml(userName) %> (ID #<%= ownerId %>)</strong>
                    </div>
                    <div class="meta-item">
                        <span>User Email</span>
                        <strong><%= ValidationUtil.escapeHtml(userEmail) %></strong>
                    </div>
                    <div class="meta-item">
                        <span>Category &amp; Priority</span>
                        <strong><%= ValidationUtil.escapeHtml(category) %> &bull; <%= ValidationUtil.escapeHtml(priority) %></strong>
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
                        <span>Assigned To</span>
                        <strong><%= ValidationUtil.escapeHtml(assignedAdminName) %></strong>
                    </div>
                    <div class="meta-item">
                        <span>Resolved On</span>
                        <strong><%= ValidationUtil.escapeHtml(resolvedAt) %></strong>
                    </div>
                </div>

                <div style="margin-bottom:18px;">
                    <div class="form-label">Complete Complaint Description</div>
                    <div class="modal-description"><%= ValidationUtil.escapeHtml(description) %></div>
                </div>

                <% if (!adminResponse.isEmpty()) { %>
                    <div style="margin-bottom:18px;">
                        <div class="form-label">Current Admin Response (Visible to User)</div>
                        <div class="response-box"><%= ValidationUtil.escapeHtml(adminResponse) %></div>
                    </div>
                <% } %>

                <% if (!resolutionNotes.isEmpty()) { %>
                    <div>
                        <div class="form-label">Current Resolution Notes (Visible to User)</div>
                        <div class="resolution-box"><%= ValidationUtil.escapeHtml(resolutionNotes) %></div>
                    </div>
                <% } %>
            </div>
        </section>

        <section class="surface-card">
            <div class="card-header">
                <h2>Response &amp; Resolution History (<%= history.size() %>)</h2>
            </div>
            <div class="card-body">
                <% if (history.isEmpty()) { %>
                    <p style="color:#64748b;">No admin updates or responses recorded for this ticket yet.</p>
                <% } else { %>
                    <div class="timeline">
                        <% for (Map<String, Object> h : history) {
                            String hTo = String.valueOf(h.get("statusTo"));
                            String hFrom = h.get("statusFrom") == null ? "-" : String.valueOf(h.get("statusFrom"));
                            String hPrio = String.valueOf(h.get("priorityTo"));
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
                                        &nbsp;&bull;&nbsp;
                                        Priority: <strong><%= ValidationUtil.escapeHtml(hPrio) %></strong>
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

    <!-- Right Column: Admin Triage & Resolution Form -->
    <aside class="surface-card">
        <div class="card-header">
            <h2>Update &amp; Resolve Ticket</h2>
        </div>
        <div class="card-body">
            <form id="resolveForm" action="<%= ctx %>/admin/ticket" method="post">
                <input type="hidden" name="action" value="resolve">
                <input type="hidden" name="complaintId" value="<%= ticketId %>">

                <div class="form-group">
                    <label class="form-label" for="statusSelect">Ticket Status</label>
                    <select class="form-control" id="statusSelect" name="status" required>
                        <option value="Pending" <%= "Pending".equals(status) ? "selected" : "" %>>Pending</option>
                        <option value="In Progress" <%= "In Progress".equals(status) ? "selected" : "" %>>In Progress</option>
                        <option value="Resolved" <%= "Resolved".equals(status) ? "selected" : "" %>>Resolved</option>
                    </select>
                </div>

                <div class="form-group">
                    <label class="form-label" for="prioritySelect">Priority Level</label>
                    <select class="form-control" id="prioritySelect" name="priority" required>
                        <option value="Low" <%= "Low".equals(priority) ? "selected" : "" %>>Low</option>
                        <option value="Medium" <%= "Medium".equals(priority) ? "selected" : "" %>>Medium</option>
                        <option value="High" <%= "High".equals(priority) ? "selected" : "" %>>High</option>
                    </select>
                </div>

                <div class="form-group">
                    <label class="form-label" for="assignSelect">Assign Administrator</label>
                    <select class="form-control" id="assignSelect" name="assignedAdminId">
                        <option value="">Unassigned</option>
                        <% for (Map<String, Object> adm : admins) {
                            String admId = String.valueOf(adm.get("id"));
                            String admName = String.valueOf(adm.get("name"));
                        %>
                            <option value="<%= ValidationUtil.escapeHtml(admId) %>" <%= admId.equals(assignedAdminId) ? "selected" : "" %>>
                                <%= ValidationUtil.escapeHtml(admName) %>
                            </option>
                        <% } %>
                    </select>
                </div>

                <div class="form-group">
                    <label class="form-label" for="adminResponseInput">Admin Response (Shown to User)</label>
                    <textarea class="form-control" id="adminResponseInput" name="adminResponse"
                              placeholder="Write a clear update or instructions for the user..."
                              maxlength="4000"><%= ValidationUtil.escapeHtml(adminResponse) %></textarea>
                </div>

                <div class="form-group">
                    <label class="form-label" for="resolutionNotesInput">Resolution Notes (Shown to User)</label>
                    <textarea class="form-control" id="resolutionNotesInput" name="resolutionNotes"
                              placeholder="Document root cause, steps taken, and final resolution..."
                              maxlength="4000"><%= ValidationUtil.escapeHtml(resolutionNotes) %></textarea>
                    <span class="form-hint">Required (or Admin Response) when marking a ticket Resolved.</span>
                </div>

                <div style="display:grid; gap:10px;">
                    <button type="submit" class="btn btn-primary btn-block">Save Update &amp; Response</button>

                    <% if ("Pending".equals(status)) { %>
                        <button type="button" class="btn btn-secondary btn-block"
                                onclick="document.getElementById('statusSelect').value='In Progress'; document.getElementById('resolveForm').requestSubmit();">
                            Quick Action: Move to In Progress
                        </button>
                    <% } %>

                    <% if (!"Resolved".equals(status)) { %>
                        <button type="button" class="btn btn-secondary btn-block"
                                onclick="document.getElementById('statusSelect').value='Resolved'; document.getElementById('resolveForm').requestSubmit();">
                            Mark as Resolved &amp; Save
                        </button>
                    <% } %>
                </div>
            </form>

            <div style="margin-top:22px; padding-top:18px; border-top:1px solid #e2e8f0;">
                <form action="<%= ctx %>/admin/ticket" method="post"
                      onsubmit="return confirm('Permanently delete ticket #<%= ticketId %>? This cannot be undone.');">
                    <input type="hidden" name="action" value="delete">
                    <input type="hidden" name="complaintId" value="<%= ticketId %>">
                    <button type="submit" class="btn btn-danger btn-block">Delete Ticket</button>
                </form>
            </div>
        </div>
    </aside>
</div>

<%@ include file="/WEB-INF/includes/shell-bottom.jspf" %>
<script src="<%= request.getContextPath() %>/assets/js/app.js"></script>
</body>
</html>
