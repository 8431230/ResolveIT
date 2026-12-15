package com.resolveit.connection;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

/**
 * Simple CLI utility to verify MySQL database connectivity and schema availability.
 */
public class TestConnection {

    public static void main(String[] args) {
        System.out.println("Testing ResolveIT database connection...");
        System.out.println("Config: " + DBConnection.getResolvedConfigSummary());

        try (Connection con = DBConnection.openConnection();
             PreparedStatement ps = con.prepareStatement("SELECT COUNT(*) FROM users");
             ResultSet rs = ps.executeQuery()) {

            int userCount = rs.next() ? rs.getInt(1) : 0;
            System.out.println("Connected to ResolveIT database! Users table rows: " + userCount);
        } catch (SQLException e) {
            System.err.println("Connection failed: " + e.getMessage());
            System.exit(1);
        }
    }
}
