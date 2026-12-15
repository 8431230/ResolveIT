<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, java.text.SimpleDateFormat, com.resolveit.util.ValidationUtil" %>
<%
    if (session == null || session.getAttribute("role") == null ||
        !"ADMIN".equalsIgnoreCase((String) session.getAttribute("role"))) {
        response.sendRedirect(request.getContextPath() + "/login.html?error=auth");
        return;
    }

    String activeNav = "admin";
    String topbarTitle = "Admin Dashboard";

    String adminName = (String) session.getAttribute("full_name");
    int total = request.getAttribute("total") instanceof Number ? ((Number) request.getAttribute("total")).intValue() : 0;
    int pending = request.getAttribute("pending") instanceof Number ? ((Number) request.getAttribute("pending")).intValue() : 0;
    int inProgress = request.getAttribute("inProgress") instanceof Number ? ((Number) request.getAttribute("inProgress")).intValue() : 0;
    int resolved = request.getAttribute("resolved") instanceof Number ? ((Number) request.getAttribute("resolved")).intValue() : 0;
    int highOpen = request.getAttribute("highOpen") instanceof Number ? ((Number) request.getAttribute("highOpen")).intValue() : 0;
    int totalUsers = request.getAttribute("totalUsers") instanceof Number ? ((Number) request.getAttribute("totalUsers")).intValue() : 0;
    int standardUsers = request.getAttribute("standardUsers") instanceof Number ? ((Number) request.getAttribute("standardUsers")).intValue() : 0;
    int adminUsers = request.getAttribute("adminUsers") instanceof Number ? ((Number) request.getAttribute("adminUsers")).intValue() : 0;

    List<Map<String, Object>> activeQueue = (List<Map<String, Object>>) request.getAttribute("activeQueue");
    if (activeQueue == null) activeQueue = new ArrayList<>();
    List<Map<String, Object>> recentTickets = (List<Map<String, Object>>) request.getAttribute("recentTickets");
    if (recentTickets == null) recentTickets = new ArrayList<>();

    String flashSuccess = (String) request.getAttribute("flashSuccess");
    String flashError = (String) request.getAttribute("flashError");
    String loadError = (String) request.getAttribute("loadError");

    SimpleDateFormat dateFormat = new SimpleDateFormat("dd MMM yyyy, hh:mm a");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>ResolveIT | Admin Dashboard</title>
    <link rel="stylesheet" href="<%= request.getContextPath() %>/assets/css/app.css">
</head>
<body>

<%@ include file="/WEB-INF/includes/shell-top.jspf" %>

<div class="page-header">
    <div>
        <h1>Administrator Overview</h1>
        <p>Signed in as <strong><%= ValidationUtil.escapeHtml(adminName == null ? "Admin" : adminName) %></strong>. Monitor live support metrics and resolve open complaints.</p>
    </div>
    <div style="display:flex; gap:10px; flex-wrap:wrap;">
        <a href="<%= ctx %>/admin/tickets?priority=High" class="btn btn-secondary">High Priority Tickets</a>
        <a href="<%= ctx %>/admin/tickets" class="btn btn-primary">Manage All Tickets</a>
    </div>
</div>

<% if (flashSuccess != null) { %>
    <div class="alert alert-success" role="status"><%= ValidationUtil.escapeHtml(flashSuccess) %></div>
<% } %>
<% if (flashError != null) { %>
    <div class="alert alert-error" role="alert"><%= ValidationUtil.escapeHtml(flashError) %></div>
<% } %>
<% if (loadError != null) { %>
    <div class="alert alert-error" role="alert"><%= ValidationUtil.escapeHtml(loadError) %></div>
<% } %>

<section class="stats-grid" style="grid-template-columns: repeat(auto-fit, minmax(175px, 1fr));">
    <div class="stat-card">
        <div>
            <div class="stat-label">Total Tickets</div>
            <div class="stat-value"><%= total %></div>
        </div>
        <span class="stat-icon blue" aria-hidden="true">
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/>
                <polyline points="14 2 14 8 20 8"/>
            </svg>
        </span>
    </div>

    <div class="stat-card">
        <div>
            <div class="stat-label">Pending Tickets</div>
            <div class="stat-value"><%= pending %></div>
        </div>
        <span class="stat-icon amber" aria-hidden="true">
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <circle cx="12" cy="12" r="10"/>
                <polyline points="12 6 12 12 16 14"/>
            </svg>
        </span>
    </div>

    <div class="stat-card">
        <div>
            <div class="stat-label">In Progress Tickets</div>
            <div class="stat-value"><%= inProgress %></div>
        </div>
        <span class="stat-icon indigo" aria-hidden="true">
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <polyline points="23 4 23 10 17 10"/>
                <path d="M20.49 15a9 9 0 1 1-2.12-9.36L23 10"/>
            </svg>
        </span>
    </div>

    <div class="stat-card">
        <div>
            <div class="stat-label">Resolved Tickets</div>
            <div class="stat-value"><%= resolved %></div>
        </div>
        <span class="stat-icon green" aria-hidden="true">
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"/>
                <polyline points="22 4 12 14.01 9 11.01"/>
            </svg>
        </span>
    </div>

    <div class="stat-card">
        <div>
            <div class="stat-label">High Priority Open</div>
            <div class="stat-value"><%= highOpen %></div>
        </div>
        <span class="stat-icon rose" aria-hidden="true">
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z"/>
                <line x1="12" y1="9" x2="12" y2="13"/>
                <line x1="12" y1="17" x2="12.01" y2="17"/>
            </svg>
        </span>
    </div>

    <div class="stat-card">
        <div>
            <div class="stat-label">Total Registered Users</div>
            <div class="stat-value"><%= totalUsers %></div>
            <div style="font-size:11.5px; color:#64748b; margin-top:4px;">
                <%= standardUsers %> users &bull; <%= adminUsers %> admins
            </div>
        </div>
        <span class="stat-icon blue" aria-hidden="true">
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/>
                <circle cx="9" cy="7" r="4"/>
                <path d="M23 21v-2a4 4 0 0 0-3-3.87"/>
                <path d="M16 3.13a4 4 0 0 1 0 7.75"/>
            </svg>
        </span>
    </div>
</section>

<div style="display:grid; gap:24px;">
    <!-- Active Support Queue -->
    <section class="surface-card">
        <div class="card-header">
            <h2>Active Support Queue (Prioritized Open Tickets)</h2>
            <a href="<%= ctx %>/admin/tickets" class="btn btn-secondary btn-sm">Manage All Tickets &rarr;</a>
        </div>

        <div class="table-wrap">
            <table class="data-table">
                <thead>
                    <tr>
                        <th>Ticket</th>
                        <th>Requester</th>
                        <th>Issue Summary</th>
                        <th>Category</th>
                        <th>Priority</th>
                        <th>Status</th>
                        <th>Assigned</th>
                        <th>Submitted</th>
                        <th>Action</th>
                    </tr>
                </thead>
                <tbody>
                <% if (activeQueue.isEmpty()) { %>
                    <tr>
                        <td colspan="9">
                            <div class="empty-state">
                                <h3>All tickets are resolved!</h3>
                                <p>There are currently no pending or in-progress complaints.</p>
                            </div>
                        </td>
                    </tr>
                <% } else {
                    for (Map<String, Object> c : activeQueue) {
                        int id = (Integer) c.get("id");
                        String title = String.valueOf(c.get("title"));
                        String description = c.get("description") == null ? "" : String.valueOf(c.get("description"));
                        String category = c.get("category") == null ? "Other" : String.valueOf(c.get("category"));
                        String priority = c.get("priority") == null ? "Medium" : String.valueOf(c.get("priority"));
                        String status = c.get("status") == null ? "Pending" : String.valueOf(c.get("status"));
                        String reqName = String.valueOf(c.get("name"));
                        String reqEmail = String.valueOf(c.get("email"));
                        String assignedAdmin = c.get("assignedAdmin") == null ? "Unassigned" : String.valueOf(c.get("assignedAdmin"));
                        Object dt = c.get("date");
                        String formattedDate = dt == null ? "-" : dateFormat.format(dt);

                        String statusClass = "In Progress".equalsIgnoreCase(status) ? "badge-progress" : "badge-pending";
                        String priorityClass = "badge-medium";
                        if ("High".equalsIgnoreCase(priority)) priorityClass = "badge-high";
                        else if ("Low".equalsIgnoreCase(priority)) priorityClass = "badge-low";
                %>
                    <tr>
                        <td class="ticket-id">#<%= id %></td>
                        <td>
                            <div style="font-weight:600; color:#0f172a;"><%= ValidationUtil.escapeHtml(reqName) %></div>
                            <div style="font-size:12px; color:#64748b;"><%= ValidationUtil.escapeHtml(reqEmail) %></div>
                        </td>
                        <td class="ticket-title-cell">
                            <span class="ticket-title"><%= ValidationUtil.escapeHtml(title) %></span>
                            <span class="ticket-snippet"><%= ValidationUtil.escapeHtml(description) %></span>
                        </td>
                        <td><span class="badge badge-category"><%= ValidationUtil.escapeHtml(category) %></span></td>
                        <td><span class="badge <%= priorityClass %>"><%= ValidationUtil.escapeHtml(priority) %></span></td>
                        <td>
                            <span class="badge <%= statusClass %>">
                                <span class="badge-dot"></span>
                                <%= ValidationUtil.escapeHtml(status) %>
                            </span>
                        </td>
                        <td style="font-size:12.5px; color:#475569;"><%= ValidationUtil.escapeHtml(assignedAdmin) %></td>
                        <td style="white-space:nowrap;"><%= ValidationUtil.escapeHtml(formattedDate) %></td>
                        <td>
                            <a href="<%= ctx %>/admin/ticket?id=<%= id %>" class="btn btn-primary btn-sm">Open &amp; Resolve</a>
                        </td>
                    </tr>
                <%  }
                   } %>
                </tbody>
            </table>
        </div>
    </section>

    <!-- Recent Complaints -->
    <section class="surface-card">
        <div class="card-header">
            <h2>Recent Complaints</h2>
            <a href="<%= ctx %>/admin/tickets" class="btn btn-secondary btn-sm">View Full History &rarr;</a>
        </div>

        <div class="table-wrap">
            <table class="data-table">
                <thead>
                    <tr>
                        <th>Ticket</th>
                        <th>Requester</th>
                        <th>Issue Summary</th>
                        <th>Category</th>
                        <th>Priority</th>
                        <th>Status</th>
                        <th>Submitted</th>
                        <th>Action</th>
                    </tr>
                </thead>
                <tbody>
                <% if (recentTickets.isEmpty()) { %>
                    <tr>
                        <td colspan="8">
                            <div class="empty-state">
                                <h3>No complaints submitted yet</h3>
                                <p>New complaints submitted by users will appear here.</p>
                            </div>
                        </td>
                    </tr>
                <% } else {
                    for (Map<String, Object> c : recentTickets) {
                        int id = (Integer) c.get("id");
                        String title = String.valueOf(c.get("title"));
                        String description = c.get("description") == null ? "" : String.valueOf(c.get("description"));
                        String category = c.get("category") == null ? "Other" : String.valueOf(c.get("category"));
                        String priority = c.get("priority") == null ? "Medium" : String.valueOf(c.get("priority"));
                        String status = c.get("status") == null ? "Pending" : String.valueOf(c.get("status"));
                        String reqName = String.valueOf(c.get("name"));
                        String reqEmail = String.valueOf(c.get("email"));
                        Object dt = c.get("date");
                        String formattedDate = dt == null ? "-" : dateFormat.format(dt);

                        String statusClass = "badge-pending";
                        if ("In Progress".equalsIgnoreCase(status)) statusClass = "badge-progress";
                        else if ("Resolved".equalsIgnoreCase(status)) statusClass = "badge-resolved";

                        String priorityClass = "badge-medium";
                        if ("High".equalsIgnoreCase(priority)) priorityClass = "badge-high";
                        else if ("Low".equalsIgnoreCase(priority)) priorityClass = "badge-low";
                %>
                    <tr>
                        <td class="ticket-id">#<%= id %></td>
                        <td>
                            <div style="font-weight:600; color:#0f172a;"><%= ValidationUtil.escapeHtml(reqName) %></div>
                            <div style="font-size:12px; color:#64748b;"><%= ValidationUtil.escapeHtml(reqEmail) %></div>
                        </td>
                        <td class="ticket-title-cell">
                            <span class="ticket-title"><%= ValidationUtil.escapeHtml(title) %></span>
                            <span class="ticket-snippet"><%= ValidationUtil.escapeHtml(description) %></span>
                        </td>
                        <td><span class="badge badge-category"><%= ValidationUtil.escapeHtml(category) %></span></td>
                        <td><span class="badge <%= priorityClass %>"><%= ValidationUtil.escapeHtml(priority) %></span></td>
                        <td>
                            <span class="badge <%= statusClass %>">
                                <span class="badge-dot"></span>
                                <%= ValidationUtil.escapeHtml(status) %>
                            </span>
                        </td>
                        <td style="white-space:nowrap;"><%= ValidationUtil.escapeHtml(formattedDate) %></td>
                        <td>
                            <a href="<%= ctx %>/admin/ticket?id=<%= id %>" class="btn btn-secondary btn-sm">Open</a>
                        </td>
                    </tr>
                <%  }
                   } %>
                </tbody>
            </table>
        </div>
    </section>
</div>

<%@ include file="/WEB-INF/includes/shell-bottom.jspf" %>
<script src="<%= request.getContextPath() %>/assets/js/app.js"></script>
</body>
</html>
