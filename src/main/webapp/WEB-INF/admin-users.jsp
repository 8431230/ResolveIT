<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, java.text.SimpleDateFormat, com.resolveit.util.ValidationUtil" %>
<%
    if (session == null || session.getAttribute("role") == null ||
        !"ADMIN".equalsIgnoreCase((String) session.getAttribute("role"))) {
        response.sendRedirect(request.getContextPath() + "/login.html?error=auth");
        return;
    }

    String activeNav = "admin-users";
    String topbarTitle = "Registered Users";

    int totalUsers = request.getAttribute("totalUsers") instanceof Number ? ((Number) request.getAttribute("totalUsers")).intValue() : 0;
    int standardUsers = request.getAttribute("standardUsers") instanceof Number ? ((Number) request.getAttribute("standardUsers")).intValue() : 0;
    int adminUsers = request.getAttribute("adminUsers") instanceof Number ? ((Number) request.getAttribute("adminUsers")).intValue() : 0;

    List<Map<String, Object>> users = (List<Map<String, Object>>) request.getAttribute("users");
    if (users == null) users = new ArrayList<>();

    String filterRole = (String) request.getAttribute("filterRole");
    if (filterRole == null) filterRole = "All";
    String searchQuery = (String) request.getAttribute("searchQuery");
    if (searchQuery == null) searchQuery = "";
    String loadError = (String) request.getAttribute("loadError");

    SimpleDateFormat dateFormat = new SimpleDateFormat("dd MMM yyyy, hh:mm a");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>ResolveIT | Users Directory</title>
    <link rel="stylesheet" href="<%= request.getContextPath() %>/assets/css/app.css">
</head>
<body>

<%@ include file="/WEB-INF/includes/shell-top.jspf" %>

<div class="page-header">
    <div>
        <h1>Registered Users</h1>
        <p>View all ResolveIT user and administrator accounts and their ticket activity.</p>
    </div>
    <a href="<%= ctx %>/admin" class="btn btn-secondary">&larr; Back to Dashboard</a>
</div>

<% if (loadError != null) { %>
    <div class="alert alert-error" role="alert"><%= ValidationUtil.escapeHtml(loadError) %></div>
<% } %>

<section class="stats-grid" style="grid-template-columns: repeat(auto-fit, minmax(180px, 1fr));">
    <div class="stat-card">
        <div>
            <div class="stat-label">Total Accounts</div>
            <div class="stat-value"><%= totalUsers %></div>
        </div>
        <span class="stat-icon blue" aria-hidden="true">
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/>
                <circle cx="9" cy="7" r="4"/>
            </svg>
        </span>
    </div>

    <div class="stat-card">
        <div>
            <div class="stat-label">Standard Users (USER)</div>
            <div class="stat-value"><%= standardUsers %></div>
        </div>
        <span class="stat-icon green" aria-hidden="true">
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/>
                <circle cx="12" cy="7" r="4"/>
            </svg>
        </span>
    </div>

    <div class="stat-card">
        <div>
            <div class="stat-label">Administrators (ADMIN)</div>
            <div class="stat-value"><%= adminUsers %></div>
        </div>
        <span class="stat-icon indigo" aria-hidden="true">
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/>
            </svg>
        </span>
    </div>
</section>

<section class="surface-card">
    <div class="card-header">
        <h2>Accounts Directory (<%= users.size() %>)</h2>
    </div>

    <form action="<%= ctx %>/admin/users" method="get" class="filter-bar">
        <input class="form-control search-input" type="search" name="q"
               value="<%= ValidationUtil.escapeHtml(searchQuery) %>"
               placeholder="Search by user ID, full name, or email...">

        <select class="form-control filter-select" name="role" aria-label="Filter by role">
            <option value="All" <%= "All".equals(filterRole) ? "selected" : "" %>>All Roles</option>
            <option value="USER" <%= "USER".equals(filterRole) ? "selected" : "" %>>USER</option>
            <option value="ADMIN" <%= "ADMIN".equals(filterRole) ? "selected" : "" %>>ADMIN</option>
        </select>

        <button type="submit" class="btn btn-primary btn-sm">Apply</button>
        <a href="<%= ctx %>/admin/users" class="btn btn-secondary btn-sm">Reset</a>
    </form>

    <div class="table-wrap">
        <table class="data-table">
            <thead>
                <tr>
                    <th>User ID</th>
                    <th>Full Name</th>
                    <th>Email Address</th>
                    <th>Role</th>
                    <th>Total Tickets</th>
                    <th>Open Tickets</th>
                    <th>Registered On</th>
                    <th>Tickets</th>
                </tr>
            </thead>
            <tbody>
            <% if (users.isEmpty()) { %>
                <tr>
                    <td colspan="8">
                        <div class="empty-state">
                            <h3>No matching users found</h3>
                            <p>Adjust your search or role filter.</p>
                        </div>
                    </td>
                </tr>
            <% } else {
                for (Map<String, Object> u : users) {
                    int uid = (Integer) u.get("id");
                    String uName = String.valueOf(u.get("name"));
                    String uEmail = String.valueOf(u.get("email"));
                    String uRole = String.valueOf(u.get("role"));
                    int tCount = (Integer) u.get("ticketCount");
                    int oCount = (Integer) u.get("openTickets");
                    Object createdAt = u.get("createdAt");
                    String formattedDate = createdAt == null ? "-" : dateFormat.format(createdAt);
                    boolean isAdm = "ADMIN".equalsIgnoreCase(uRole);
            %>
                <tr>
                    <td class="ticket-id">#<%= uid %></td>
                    <td style="font-weight:600; color:#0f172a;"><%= ValidationUtil.escapeHtml(uName) %></td>
                    <td><%= ValidationUtil.escapeHtml(uEmail) %></td>
                    <td>
                        <span class="badge <%= isAdm ? "badge-progress" : "badge-category" %>">
                            <%= ValidationUtil.escapeHtml(uRole) %>
                        </span>
                    </td>
                    <td><%= tCount %></td>
                    <td><%= oCount %></td>
                    <td style="white-space:nowrap;"><%= ValidationUtil.escapeHtml(formattedDate) %></td>
                    <td>
                        <a href="<%= ctx %>/admin/tickets?q=<%= ValidationUtil.escapeHtml(uEmail) %>" class="btn btn-secondary btn-sm">
                            View Tickets
                        </a>
                    </td>
                </tr>
            <%  }
               } %>
            </tbody>
        </table>
    </div>
</section>

<%@ include file="/WEB-INF/includes/shell-bottom.jspf" %>
<script src="<%= request.getContextPath() %>/assets/js/app.js"></script>
</body>
</html>
