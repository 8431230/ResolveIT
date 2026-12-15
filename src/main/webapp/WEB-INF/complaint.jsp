<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="com.resolveit.util.ValidationUtil" %>
<%
    if (session == null || session.getAttribute("user_id") == null) {
        response.sendRedirect(request.getContextPath() + "/login.html?error=auth");
        return;
    }

    String activeNav = "complaint";
    String topbarTitle = "Submit Complaint";

    String errorMessage = (String) request.getAttribute("errorMessage");
    String valTitle = request.getAttribute("valTitle") != null ? (String) request.getAttribute("valTitle") : "";
    String valCategory = request.getAttribute("valCategory") != null ? (String) request.getAttribute("valCategory") : "";
    String valPriority = request.getAttribute("valPriority") != null ? (String) request.getAttribute("valPriority") : "Medium";
    String valDescription = request.getAttribute("valDescription") != null ? (String) request.getAttribute("valDescription") : "";
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>ResolveIT | Submit Complaint</title>
    <link rel="stylesheet" href="<%= request.getContextPath() %>/assets/css/app.css">
</head>
<body>

<%@ include file="/WEB-INF/includes/shell-top.jspf" %>

<div class="page-header">
    <div>
        <h1>Raise an IT Support Ticket</h1>
        <p>Describe your technical issue clearly so our support team can resolve it quickly.</p>
    </div>
    <a href="<%= ctx %>/dashboard" class="btn btn-secondary">Back to Dashboard</a>
</div>

<% if (errorMessage != null) { %>
    <div class="alert alert-error" role="alert"><%= ValidationUtil.escapeHtml(errorMessage) %></div>
<% } %>

<div class="split-grid">
    <section class="surface-card">
        <div class="card-header">
            <h2>Complaint Details</h2>
        </div>
        <div class="card-body">
            <form action="<%= ctx %>/complaint" method="post">
                <div class="form-group">
                    <label class="form-label" for="complaintTitle">Complaint Title</label>
                    <input class="form-control" type="text" id="complaintTitle" name="title"
                           value="<%= ValidationUtil.escapeHtml(valTitle) %>"
                           placeholder="e.g. Wi-Fi disconnects every 10 minutes on Floor 2"
                           minlength="3" maxlength="150" required>
                    <span class="form-hint">Keep it short and specific (3 to 150 characters).</span>
                </div>

                <div class="form-row-2">
                    <div class="form-group">
                        <label class="form-label" for="complaintCategory">Category</label>
                        <select class="form-control" id="complaintCategory" name="category" required>
                            <option value="">Select category</option>
                            <option value="Hardware" <%= "Hardware".equals(valCategory) ? "selected" : "" %>>Hardware</option>
                            <option value="Software" <%= "Software".equals(valCategory) ? "selected" : "" %>>Software</option>
                            <option value="Network" <%= "Network".equals(valCategory) ? "selected" : "" %>>Network</option>
                            <option value="Access & Account" <%= "Access & Account".equals(valCategory) ? "selected" : "" %>>Access &amp; Account</option>
                            <option value="Other" <%= "Other".equals(valCategory) ? "selected" : "" %>>Other</option>
                        </select>
                    </div>

                    <div class="form-group">
                        <label class="form-label" for="complaintPriority">Priority Level</label>
                        <select class="form-control" id="complaintPriority" name="priority" required>
                            <option value="Low" <%= "Low".equals(valPriority) ? "selected" : "" %>>Low</option>
                            <option value="Medium" <%= "Medium".equals(valPriority) ? "selected" : "" %>>Medium</option>
                            <option value="High" <%= "High".equals(valPriority) ? "selected" : "" %>>High</option>
                        </select>
                    </div>
                </div>

                <div class="form-group">
                    <label class="form-label" for="complaintDescription">Describe Your Issue</label>
                    <textarea class="form-control" id="complaintDescription" name="description"
                              placeholder="Include error messages, affected device/software, and steps to reproduce..."
                              minlength="10" maxlength="2000" required><%= ValidationUtil.escapeHtml(valDescription) %></textarea>
                    <span id="descCharCount" class="form-hint">0 / 2000 characters</span>
                </div>

                <div style="display:flex; gap:12px; flex-wrap:wrap;">
                    <button type="submit" class="btn btn-primary">Submit Complaint</button>
                    <a href="<%= ctx %>/dashboard" class="btn btn-secondary">Cancel</a>
                </div>
            </form>
        </div>
    </section>

    <aside class="surface-card">
        <div class="card-header">
            <h2>Support Guidelines</h2>
        </div>
        <div class="card-body">
            <div class="guide-list">
                <div class="guide-item">
                    <strong>Priority Guide</strong>
                    <p><strong>High:</strong> System outage, network down, or blocking work.<br>
                       <strong>Medium:</strong> Degraded performance or single-app error.<br>
                       <strong>Low:</strong> Minor requests or general inquiries.</p>
                </div>
                <div class="guide-item">
                    <strong>Helpful Details to Include</strong>
                    <p>Mention exact error codes, device/OS version, location or network name, and when the issue started.</p>
                </div>
                <div class="guide-item">
                    <strong>What Happens Next?</strong>
                    <p>Your ticket enters the queue as <em>Pending</em>. You can track status updates anytime from <em>My Dashboard</em>.</p>
                </div>
            </div>
        </div>
    </aside>
</div>

<%@ include file="/WEB-INF/includes/shell-bottom.jspf" %>
<script src="<%= request.getContextPath() %>/assets/js/app.js"></script>
</body>
</html>
