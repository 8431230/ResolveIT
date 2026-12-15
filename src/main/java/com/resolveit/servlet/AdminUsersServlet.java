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

/**
 * Admin Users directory (/admin/users): lists registered USER and ADMIN accounts with ticket counts.
 */
@WebServlet("/admin/users")
public class AdminUsersServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        ValidationUtil.prepareUtf8(request, response);
        ValidationUtil.setNoCacheHeaders(response);

        if (AuthUtil.requireAdmin(request, response) == null) {
            return;
        }

        String roleFilter = ValidationUtil.trimToNull(request.getParameter("role"));
        String searchQuery = ValidationUtil.trimToNull(request.getParameter("q"));

        String statsSql =
            "SELECT COUNT(*) AS total_users, " +
            "COALESCE(SUM(role = 'USER'), 0) AS standard_users, " +
            "COALESCE(SUM(role = 'ADMIN'), 0) AS admin_users " +
            "FROM users";

        StringBuilder listSql = new StringBuilder(
            "SELECT u.user_id, u.full_name, u.email, u.role, u.created_at, " +
            "COUNT(c.complaint_id) AS ticket_count, " +
            "COALESCE(SUM(c.status <> 'Resolved' AND c.complaint_id IS NOT NULL), 0) AS open_tickets " +
            "FROM users u " +
            "LEFT JOIN complaints c ON u.user_id = c.user_id " +
            "WHERE 1=1"
        );
        List<Object> params = new ArrayList<>();

        if (roleFilter != null && !"All".equalsIgnoreCase(roleFilter)) {
            listSql.append(" AND UPPER(u.role) = ?");
            params.add(roleFilter.toUpperCase());
        }
        if (searchQuery != null) {
            listSql.append(" AND (u.full_name LIKE ? OR u.email LIKE ? OR CAST(u.user_id AS CHAR) LIKE ?)");
            String pattern = "%" + searchQuery + "%";
            params.add(pattern);
            params.add(pattern);
            params.add(pattern);
        }
        listSql.append(" GROUP BY u.user_id, u.full_name, u.email, u.role, u.created_at ORDER BY u.user_id ASC");

        try (Connection con = DBConnection.openConnection()) {
            try (PreparedStatement ps = con.prepareStatement(statsSql);
                 ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    request.setAttribute("totalUsers", rs.getInt("total_users"));
                    request.setAttribute("standardUsers", rs.getInt("standard_users"));
                    request.setAttribute("adminUsers", rs.getInt("admin_users"));
                }
            }

            List<Map<String, Object>> users = new ArrayList<>();
            try (PreparedStatement ps = con.prepareStatement(listSql.toString())) {
                for (int i = 0; i < params.size(); i++) {
                    ps.setObject(i + 1, params.get(i));
                }
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        Map<String, Object> row = new HashMap<>();
                        row.put("id", rs.getInt("user_id"));
                        row.put("name", rs.getString("full_name"));
                        row.put("email", rs.getString("email"));
                        row.put("role", rs.getString("role"));
                        row.put("createdAt", rs.getTimestamp("created_at"));
                        row.put("ticketCount", rs.getInt("ticket_count"));
                        row.put("openTickets", rs.getInt("open_tickets"));
                        users.add(row);
                    }
                }
            }

            request.setAttribute("users", users);
            request.setAttribute("filterRole", roleFilter == null ? "All" : roleFilter.toUpperCase());
            request.setAttribute("searchQuery", searchQuery == null ? "" : searchQuery);
            request.getRequestDispatcher("/WEB-INF/admin-users.jsp").forward(request, response);
        } catch (SQLException e) {
            getServletContext().log("ResolveIT admin users error", e);
            request.setAttribute("loadError", "Unable to load registered users from the database.");
            request.setAttribute("users", new ArrayList<>());
            request.getRequestDispatcher("/WEB-INF/admin-users.jsp").forward(request, response);
        }
    }
}
