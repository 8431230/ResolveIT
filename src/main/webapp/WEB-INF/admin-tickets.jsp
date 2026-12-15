<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, java.text.SimpleDateFormat, com.resolveit.util.ValidationUtil" %>
<%
    if (session == null || session.getAttribute("role") == null ||
        !"ADMIN".equalsIgnoreCase((String) session.getAttribute("role"))) {
        response.sendRedirect(request.getContextPath() + "/login.html?error=auth");
        return;
    }

    String activeNav = "admin-tickets";
    String topbarTitle = "Manage All Tickets";

    List<Map<String, Object>> complaints = (List<Map<String, Object>>) request.getAttribute("complaints");
    if (complaints == null) complaints = new ArrayList<>();
    List<Map<String, Object>> admins = (List<Map<String, Object>>) request.getAttribute("admins");
    if (admins == null) admins = new ArrayList<>();

    String filterStatus = (String) request.getAttribute("filterStatus");
    if (filterStatus == null) filterStatus = "All";
    String filterPriority = (String) request.getAttribute("filterPriority");
    if (filterPriority == null) filterPriority = "All";
    String filterCategory = (String) request.getAttribute("filterCategory");
    if (filterCategory == null) filterCategory = "All";
    String filterAssigned = (String) request.getAttribute("filterAssigned");
    if (filterAssigned == null) filterAssigned = "All";
    String searchQuery = (String) request.getAttribute("searchQuery");
    if (searchQuery == null) searchQuery = "";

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
    <title>ResolveIT | Manage All Tickets</title>
    <link rel="stylesheet" href="<%= request.getContextPath() %>/assets/css/app.css">
</head>
<body>

<%@ include file="/WEB-INF/includes/shell-top.jspf" %>

<div class="page-header">
    <div>
        <h1>Manage All Tickets</h1>
        <p>Search, filter, inspect, assign, and resolve support complaints across all registered users.</p>
    </div>
    <a href="<%= ctx %>/admin" class="btn btn-secondary">&larr; Back to Admin Dashboard</a>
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

<section class="surface-card">
    <div class="card-header">
        <h2>All Submitted Complaints (<%= complaints.size() %>)</h2>
    </div>

    <form action="<%= ctx %>/admin/tickets" method="get" class="filter-bar">
        <input class="form-control search-input" type="search" name="q"
               value="<%= ValidationUtil.escapeHtml(searchQuery) %>"
               placeholder="Search by ticket ID, title, description, user name, or email...">

        <select class="form-control filter-select" name="status" aria-label="Filter by status">
            <option value="All" <%= "All".equals(filterStatus) ? "selected" : "" %>>All Statuses</option>
            <option value="Pending" <%= "Pending".equals(filterStatus) ? "selected" : "" %>>Pending</option>
            <option value="In Progress" <%= "In Progress".equals(filterStatus) ? "selected" : "" %>>In Progress</option>
            <option value="Resolved" <%= "Resolved".equals(filterStatus) ? "selected" : "" %>>Resolved</option>
        </select>

        <select class="form-control filter-select" name="category" aria-label="Filter by category">
            <option value="All" <%= "All".equals(filterCategory) ? "selected" : "" %>>All Categories</option>
            <option value="Hardware" <%= "Hardware".equals(filterCategory) ? "selected" : "" %>>Hardware</option>
            <option value="Software" <%= "Software".equals(filterCategory) ? "selected" : "" %>>Software</option>
            <option value="Network" <%= "Network".equals(filterCategory) ? "selected" : "" %>>Network</option>
            <option value="Access & Account" <%= "Access & Account".equals(filterCategory) ? "selected" : "" %>>Access &amp; Account</option>
            <option value="Other" <%= "Other".equals(filterCategory) ? "selected" : "" %>>Other</option>
        </select>

        <select class="form-control filter-select" name="priority" aria-label="Filter by priority">
            <option value="All" <%= "All".equals(filterPriority) ? "selected" : "" %>>All Priorities</option>
            <option value="High" <%= "High".equals(filterPriority) ? "selected" : "" %>>High</option>
            <option value="Medium" <%= "Medium".equals(filterPriority) ? "selected" : "" %>>Medium</option>
            <option value="Low" <%= "Low".equals(filterPriority) ? "selected" : "" %>>Low</option>
        </select>

        <select class="form-control filter-select" name="assigned" aria-label="Filter by assigned administrator">
            <option value="All" <%= "All".equals(filterAssigned) ? "selected" : "" %>>All Assignees</option>
            <option value="Unassigned" <%= "Unassigned".equals(filterAssigned) ? "selected" : "" %>>Unassigned</option>
            <option value="Mine" <%= "Mine".equals(filterAssigned) ? "selected" : "" %>>Assigned to Me</option>
            <% for (Map<String, Object> adm : admins) {
                String admId = String.valueOf(adm.get("id"));
                String admName = String.valueOf(adm.get("name"));
            %>
                <option value="<%= ValidationUtil.escapeHtml(admId) %>" <%= admId.equals(filterAssigned) ? "selected" : "" %>>
                    <%= ValidationUtil.escapeHtml(admName) %>
                </option>
            <% } %>
        </select>

        <button type="submit" class="btn btn-primary btn-sm">Apply</button>
        <a href="<%= ctx %>/admin/tickets" class="btn btn-secondary btn-sm">Reset</a>
    </form>

    <div class="table-wrap">
        <table class="data-table" style="min-width: 1080px;">
            <thead>
                <tr>
                    <th>Ticket</th>
                    <th>User</th>
                    <th>Complaint Title &amp; Description</th>
                    <th>Category</th>
                    <th>Priority</th>
                    <th>Status</th>
                    <th>Assigned Admin</th>
                    <th>Submitted</th>
                    <th>Last Updated</th>
                    <th>Actions</th>
                </tr>
            </thead>
            <tbody>
            <% if (complaints.isEmpty()) { %>
                <tr>
                    <td colspan="10">
                        <div class="empty-state">
                            <h3>No matching tickets found</h3>
                            <p>Try clearing your search or changing the active filters.</p>
                            <a href="<%= ctx %>/admin/tickets" class="btn btn-secondary btn-sm">Reset Filters</a>
                        </div>
                    </td>
                </tr>
            <% } else {
                for (Map<String, Object> c : complaints) {
                    int id = (Integer) c.get("id");
                    String title = String.valueOf(c.get("title"));
                    String description = c.get("description") == null ? "" : String.valueOf(c.get("description"));
                    String category = c.get("category") == null ? "Other" : String.valueOf(c.get("category"));
                    String priority = c.get("priority") == null ? "Medium" : String.valueOf(c.get("priority"));
                    String status = c.get("status") == null ? "Pending" : String.valueOf(c.get("status"));
                    String reqName = String.valueOf(c.get("name"));
                    String reqEmail = String.valueOf(c.get("email"));
                    String assignedAdmin = c.get("assignedAdmin") == null ? "Unassigned" : String.valueOf(c.get("assignedAdmin"));
                    String adminResponse = c.get("adminResponse") == null ? "" : String.valueOf(c.get("adminResponse"));
                    String resolutionNotes = c.get("resolutionNotes") == null ? "" : String.valueOf(c.get("resolutionNotes"));
                    boolean hasResponse = !adminResponse.isBlank();

                    Object dt = c.get("date");
                    Object upd = c.get("updatedAt");
                    String formattedDate = dt == null ? "-" : dateFormat.format(dt);
                    String formattedUpdated = upd == null ? formattedDate : dateFormat.format(upd);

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
                        <% if (hasResponse) { %>
                            <span style="display:inline-block; margin-top:4px; font-size:11px; font-weight:600; color:#2563eb;">
                                &#10003; Response posted
                            </span>
                        <% } %>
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
                    <td style="white-space:nowrap; font-size:12.5px;"><%= ValidationUtil.escapeHtml(formattedDate) %></td>
                    <td style="white-space:nowrap; font-size:12.5px; color:#64748b;"><%= ValidationUtil.escapeHtml(formattedUpdated) %></td>
                    <td>
                        <div style="display:flex; gap:6px; align-items:center;">
                            <button type="button" class="btn btn-secondary btn-sm"
                                    data-ticket-view="1"
                                    data-id="<%= id %>"
                                    data-title="<%= ValidationUtil.escapeHtml(title) %>"
                                    data-category="<%= ValidationUtil.escapeHtml(category) %>"
                                    data-priority="<%= ValidationUtil.escapeHtml(priority) %>"
                                    data-status="<%= ValidationUtil.escapeHtml(status) %>"
                                    data-date="<%= ValidationUtil.escapeHtml(formattedDate) %>"
                                    data-assigned="<%= ValidationUtil.escapeHtml(assignedAdmin) %>"
                                    data-reporter="<%= ValidationUtil.escapeHtml(reqName + " (" + reqEmail + ")") %>"
                                    data-description="<%= ValidationUtil.escapeHtml(description) %>"
                                    data-response="<%= ValidationUtil.escapeHtml(adminResponse) %>"
                                    data-resolution="<%= ValidationUtil.escapeHtml(resolutionNotes) %>"
                                    data-detail-url="<%= ctx %>/admin/ticket?id=<%= id %>">
                                View Details
                            </button>
                            <a href="<%= ctx %>/admin/ticket?id=<%= id %>" class="btn btn-primary btn-sm">Open / Manage</a>
                        </div>
                    </td>
                </tr>
            <%  }
               } %>
            </tbody>
        </table>
    </div>
</section>

<!-- Ticket Quick Details Modal -->
<div id="ticketModal" class="modal-backdrop" role="dialog" aria-modal="true" aria-labelledby="modalTicketTitle">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3>Ticket <span id="modalTicketId"></span></h3>
            <button type="button" id="modalCloseBtn" class="modal-close" aria-label="Close modal">&times;</button>
        </div>
        <div class="modal-body">
            <div>
                <h4 id="modalTicketTitle" style="font-size:18px; color:#0f172a; margin-bottom:10px;"></h4>
                <div class="modal-meta">
                    <span id="modalTicketStatus" class="badge badge-progress"></span>
                    <span id="modalTicketPriority" class="badge badge-medium"></span>
                    <span id="modalTicketCategory" class="badge badge-category"></span>
                </div>
            </div>
            <div id="modalReporterRow" style="display:none; font-size:13px; color:#64748b;">
                Reported by <strong id="modalTicketReporter" style="color:#0f172a;"></strong>
            </div>
            <div style="font-size:13px; color:#64748b;">
                Submitted on <strong id="modalTicketDate" style="color:#0f172a;"></strong>
            </div>
            <div id="modalAssignedRow" style="display:none; font-size:13px; color:#64748b;">
                Assigned to <strong id="modalTicketAssigned" style="color:#0f172a;"></strong>
            </div>
            <div>
                <div class="form-label" style="margin-bottom:6px;">Complaint Description</div>
                <div id="modalTicketDescription" class="modal-description"></div>
            </div>
            <div id="modalResponseSection" style="display:none;">
                <div class="form-label" style="margin-bottom:6px;">Current Admin Response</div>
                <div id="modalTicketResponse" class="response-box"></div>
            </div>
            <div id="modalResolutionSection" style="display:none;">
                <div class="form-label" style="margin-bottom:6px;">Resolution Notes</div>
                <div id="modalTicketResolution" class="resolution-box"></div>
            </div>
        </div>
        <div class="modal-footer">
            <a id="modalFullTicketLink" href="#" class="btn btn-primary btn-sm">Open Resolution Workspace</a>
            <button type="button" id="modalCloseFooterBtn" class="btn btn-secondary btn-sm">Close</button>
        </div>
    </div>
</div>

<%@ include file="/WEB-INF/includes/shell-bottom.jspf" %>
<script src="<%= request.getContextPath() %>/assets/js/app.js"></script>
</body>
</html>
