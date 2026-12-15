<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="com.resolveit.util.ValidationUtil" %>
<%
    if (session == null || session.getAttribute("user_id") == null) {
        response.sendRedirect(request.getContextPath() + "/login.html?error=auth");
        return;
    }

    String activeNav = "profile";
    String topbarTitle = "Profile & Security";

    String profileName = request.getAttribute("profileName") != null
        ? (String) request.getAttribute("profileName")
        : (String) session.getAttribute("full_name");
    String profileEmail = request.getAttribute("profileEmail") != null
        ? (String) request.getAttribute("profileEmail")
        : (String) session.getAttribute("email");
    String profileRole = request.getAttribute("profileRole") != null
        ? (String) request.getAttribute("profileRole")
        : (String) session.getAttribute("role");

    int totalTickets = request.getAttribute("totalTickets") instanceof Number
        ? ((Number) request.getAttribute("totalTickets")).intValue() : 0;
    int resolvedTickets = request.getAttribute("resolvedTickets") instanceof Number
        ? ((Number) request.getAttribute("resolvedTickets")).intValue() : 0;

    String flashSuccess = (String) request.getAttribute("flashSuccess");
    String flashError = (String) request.getAttribute("flashError");

    String pInitials = "U";
    if (profileName != null && !profileName.isBlank()) {
        String[] parts = profileName.trim().split("\\s+");
        pInitials = parts[0].substring(0, 1);
        if (parts.length > 1) {
            pInitials += parts[parts.length - 1].substring(0, 1);
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>ResolveIT | Profile &amp; Security</title>
    <link rel="stylesheet" href="<%= request.getContextPath() %>/assets/css/app.css">
</head>
<body>

<%@ include file="/WEB-INF/includes/shell-top.jspf" %>

<div class="page-header">
    <div>
        <h1>Profile &amp; Account Security</h1>
        <p>Manage your personal information and keep your ResolveIT credentials secure.</p>
    </div>
</div>

<% if (flashSuccess != null) { %>
    <div class="alert alert-success" role="status"><%= ValidationUtil.escapeHtml(flashSuccess) %></div>
<% } %>
<% if (flashError != null) { %>
    <div class="alert alert-error" role="alert"><%= ValidationUtil.escapeHtml(flashError) %></div>
<% } %>

<div class="profile-grid">
    <section class="surface-card">
        <div class="card-body">
            <div class="profile-avatar-lg"><%= ValidationUtil.escapeHtml(pInitials) %></div>
            <h2 style="font-size:20px; font-weight:800; color:#0f172a; margin-bottom:4px;">
                <%= ValidationUtil.escapeHtml(profileName) %>
            </h2>
            <p style="color:#64748b; margin-bottom:12px;">
                <%= ValidationUtil.escapeHtml(profileEmail) %>
            </p>
            <span class="role-chip" style="font-size:11.5px; padding:4px 10px;">
                <%= ValidationUtil.escapeHtml(profileRole) %> ACCOUNT
            </span>

            <div class="mini-stats">
                <div class="mini-stat">
                    <span>My Tickets</span>
                    <strong><%= totalTickets %></strong>
                </div>
                <div class="mini-stat">
                    <span>Resolved</span>
                    <strong><%= resolvedTickets %></strong>
                </div>
            </div>
        </div>
    </section>

    <div style="display:grid; gap:22px;">
        <section class="surface-card">
            <div class="card-header">
                <h2>Personal Information</h2>
            </div>
            <div class="card-body">
                <form action="<%= ctx %>/profile" method="post">
                    <input type="hidden" name="action" value="updateProfile">

                    <div class="form-group">
                        <label class="form-label" for="profileFullName">Full Name</label>
                        <input class="form-control" type="text" id="profileFullName" name="full_name"
                               value="<%= ValidationUtil.escapeHtml(profileName) %>"
                               minlength="2" maxlength="100" required>
                    </div>

                    <div class="form-group">
                        <label class="form-label" for="profileEmailInput">Registered Email</label>
                        <input class="form-control" type="email" id="profileEmailInput"
                               value="<%= ValidationUtil.escapeHtml(profileEmail) %>" readonly>
                        <span class="form-hint">Email addresses are unique account identifiers and cannot be changed.</span>
                    </div>

                    <button type="submit" class="btn btn-primary">Save Profile</button>
                </form>
            </div>
        </section>

        <section class="surface-card">
            <div class="card-header">
                <h2>Change Password</h2>
            </div>
            <div class="card-body">
                <form action="<%= ctx %>/profile" method="post">
                    <input type="hidden" name="action" value="changePassword">

                    <div class="form-group">
                        <label class="form-label" for="currentPassword">Current Password</label>
                        <div class="password-wrap">
                            <input class="form-control" type="password" id="currentPassword"
                                   name="current_password" placeholder="Enter current password" required>
                            <button type="button" class="password-toggle" data-toggle-password="currentPassword"
                                    aria-label="Show password">Show</button>
                        </div>
                    </div>

                    <div class="form-group">
                        <label class="form-label" for="newPassword">New Password</label>
                        <div class="password-wrap">
                            <input class="form-control" type="password" id="newPassword"
                                   name="new_password" placeholder="Minimum 6 characters"
                                   minlength="6" maxlength="72" required>
                            <button type="button" class="password-toggle" data-toggle-password="newPassword"
                                    aria-label="Show password">Show</button>
                        </div>
                    </div>

                    <div class="form-group">
                        <label class="form-label" for="confirmNewPassword">Confirm New Password</label>
                        <div class="password-wrap">
                            <input class="form-control" type="password" id="confirmNewPassword"
                                   name="confirm_password" placeholder="Re-enter new password"
                                   minlength="6" maxlength="72" required>
                            <button type="button" class="password-toggle" data-toggle-password="confirmNewPassword"
                                    aria-label="Show password">Show</button>
                        </div>
                    </div>

                    <button type="submit" class="btn btn-primary">Update Password</button>
                </form>
            </div>
        </section>
    </div>
</div>

<%@ include file="/WEB-INF/includes/shell-bottom.jspf" %>
<script src="<%= request.getContextPath() %>/assets/js/app.js"></script>
</body>
</html>
