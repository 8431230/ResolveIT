<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, java.text.SimpleDateFormat, com.resolveit.util.ValidationUtil" %>
<%
    if (session == null || session.getAttribute("user_id") == null) {
        response.sendRedirect(request.getContextPath() + "/login.html?error=auth");
        return;
    }
    if (request.getAttribute("complaints") == null && request.getAttribute("loadError") == null) {
        response.sendRedirect(request.getContextPath() + "/dashboard");
        return;
    }

    String activeNav = "dashboard";
    String topbarTitle = "My Dashboard";

    String fullName = (String) session.getAttribute("full_name");
    int total = request.getAttribute("total") instanceof Number ? ((Number) request.getAttribute("total")).intValue() : 0;
    int pending = request.getAttribute("pending") instanceof Number ? ((Number) request.getAttribute("pending")).intValue() : 0;
    int inProgress = request.getAttribute("inProgress") instanceof Number ? ((Number) request.getAttribute("inProgress")).intValue() : 0;
    int resolved = request.getAttribute("resolved") instanceof Number ? ((Number) request.getAttribute("resolved")).intValue() : 0;

    List<Map<String, Object>> complaints = (List<Map<String, Object>>) request.getAttribute("complaints");
    if (complaints == null) {
        complaints = new ArrayList<>();
    }

    String filterStatus = (String) request.getAttribute("filterStatus");
    if (filterStatus == null) filterStatus = "All";
    String filterCategory = (String) request.getAttribute("filterCategory");
    if (filterCategory == null) filterCategory = "All";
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
    <title>ResolveIT | My Dashboard</title>
    <link rel="stylesheet" href="<%= request.getContextPath() %>/assets/css/app.css">
</head>
<body>

<%@ include file="/WEB-INF/includes/shell-top.jspf" %>

<div class="page-header">
    <div>
        <h1>Welcome back, <%= ValidationUtil.escapeHtml(fullName) %></h1>
        <p>Track your IT support tickets, view admin responses, and inspect resolution updates.</p>
    </div>
    <a href="<%= ctx %>/complaint" class="btn btn-primary">+ Submit Complaint</a>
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

<section class="stats-grid">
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
            <div class="stat-label">Pending</div>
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
            <div class="stat-label">In Progress</div>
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
            <div class="stat-label">Resolved</div>
            <div class="stat-value"><%= resolved %></div>
        </div>
        <span class="stat-icon green" aria-hidden="true">
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"/>
                <polyline points="22 4 12 14.01 9 11.01"/>
            </svg>
        </span>
    </div>
</section>

<section class="surface-card">
    <div class="card-header">
        <h2>My Support Tickets (<%= complaints.size() %>)</h2>
    </div>

    <form action="<%= ctx %>/dashboard" method="get" class="filter-bar">
        <input class="form-control search-input" type="search" name="q"
               value="<%= ValidationUtil.escapeHtml(searchQuery) %>"
               placeholder="Search by ticket ID, title, or description...">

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

        <button type="submit" class="btn btn-primary btn-sm">Apply</button>
        <a href="<%= ctx %>/dashboard" class="btn btn-secondary btn-sm">Reset</a>
    </form>

    <div class="table-wrap">
        <table class="data-table">
            <thead>
                <tr>
                    <th>Ticket</th>
                    <th>Issue Summary</th>
                    <th>Category</th>
                    <th>Priority</th>
                    <th>Status</th>
                    <th>Submitted</th>
                    <th>Details</th>
                </tr>
            </thead>
            <tbody>
            <% if (complaints.isEmpty()) { %>
                <tr>
                    <td colspan="7">
                        <div class="empty-state">
                            <h3>No support tickets found</h3>
                            <p>Submit a new complaint or adjust your active filters.</p>
                            <a href="<%= ctx %>/complaint" class="btn btn-primary btn-sm">+ Submit Complaint</a>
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
                    String adminResponse = c.get("adminResponse") == null ? "" : String.valueOf(c.get("adminResponse"));
                    String resolutionNotes = c.get("resolutionNotes") == null ? "" : String.valueOf(c.get("resolutionNotes"));
                    String assignedAdmin = c.get("assignedAdmin") == null ? "" : String.valueOf(c.get("assignedAdmin"));
                    boolean hasUpdate = !adminResponse.isBlank() || !resolutionNotes.isBlank();

                    Object complaintDate = c.get("date");
                    String formattedDate = complaintDate == null ? "-" : dateFormat.format(complaintDate);

                    String statusClass = "badge-pending";
                    if ("In Progress".equalsIgnoreCase(status)) statusClass = "badge-progress";
                    else if ("Resolved".equalsIgnoreCase(status)) statusClass = "badge-resolved";

                    String priorityClass = "badge-medium";
                    if ("High".equalsIgnoreCase(priority)) priorityClass = "badge-high";
                    else if ("Low".equalsIgnoreCase(priority)) priorityClass = "badge-low";
            %>
                <tr>
                    <td class="ticket-id">#<%= id %></td>
                    <td class="ticket-title-cell">
                        <span class="ticket-title"><%= ValidationUtil.escapeHtml(title) %></span>
                        <span class="ticket-snippet"><%= ValidationUtil.escapeHtml(description) %></span>
                        <% if (!adminResponse.isBlank()) { %>
                            <span class="ticket-snippet" style="color:#15803d; font-weight:600; margin-top:4px;">
                                Admin Response: <%= ValidationUtil.escapeHtml(adminResponse) %>
                            </span>
                        <% } else if (!resolutionNotes.isBlank()) { %>
                            <span style="display:inline-block; margin-top:4px; font-size:11.5px; font-weight:600; color:#15803d;">
                                &#10003; Resolution details available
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
                    <td><%= ValidationUtil.escapeHtml(formattedDate) %></td>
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
                                    data-description="<%= ValidationUtil.escapeHtml(description) %>"
                                    data-response="<%= ValidationUtil.escapeHtml(adminResponse) %>"
                                    data-resolution="<%= ValidationUtil.escapeHtml(resolutionNotes) %>"
                                    data-detail-url="<%= ctx %>/ticket?id=<%= id %>">
                                View
                            </button>
                            <a href="<%= ctx %>/ticket?id=<%= id %>" class="btn btn-primary btn-sm">Open</a>
                        </div>
                    </td>
                </tr>
            <%  }
               } %>
            </tbody>
        </table>
    </div>
</section>

<!-- Ticket Details Modal -->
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
            <div style="font-size:13px; color:#64748b;">
                Submitted on <strong id="modalTicketDate" style="color:#0f172a;"></strong>
            </div>
            <div id="modalAssignedRow" style="display:none; font-size:13px; color:#64748b;">
                Handled by <strong id="modalTicketAssigned" style="color:#0f172a;"></strong>
            </div>
            <div>
                <div class="form-label" style="margin-bottom:6px;">Issue Description</div>
                <div id="modalTicketDescription" class="modal-description"></div>
            </div>
            <div id="modalResponseSection" style="display:none;">
                <div class="form-label" style="margin-bottom:6px;">Admin Response</div>
                <div id="modalTicketResponse" class="response-box"></div>
            </div>
            <div id="modalResolutionSection" style="display:none;">
                <div class="form-label" style="margin-bottom:6px;">Resolution Details</div>
                <div id="modalTicketResolution" class="resolution-box"></div>
            </div>
        </div>
        <div class="modal-footer">
            <a id="modalFullTicketLink" href="#" class="btn btn-primary btn-sm">View Full Timeline</a>
            <button type="button" id="modalCloseFooterBtn" class="btn btn-secondary btn-sm">Close</button>
        </div>
    </div>
</div>

<%@ include file="/WEB-INF/includes/shell-bottom.jspf" %>
<script src="<%= request.getContextPath() %>/assets/js/app.js"></script>
</body>
</html>
