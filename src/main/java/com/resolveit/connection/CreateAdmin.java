package com.resolveit.connection;

import java.io.Console;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.util.Arrays;
import java.util.Locale;
import org.mindrot.jbcrypt.BCrypt;

public class CreateAdmin {

    public static void main(String[] args) {

        if (args.length != 1) {
            System.out.println("Usage: CreateAdmin <admin-email>");
            return;
        }

        String email = args[0].trim().toLowerCase(Locale.ROOT);
        Console console = System.console();

        if (console == null) {
            System.out.println("Please run directly in PowerShell.");
            return;
        }

        char[] password = console.readPassword("Enter new admin password: ");
        if (password == null) return;

        char[] confirm = null;

        try {
            if (password.length < 8 || password.length > 72) {
                System.out.println("Password must be 8 to 72 characters.");
                return;
            }

            confirm = console.readPassword("Confirm new admin password: ");

            if (confirm == null || !Arrays.equals(password, confirm)) {
                System.out.println("Passwords do not match.");
                return;
            }

            String hashed = BCrypt.hashpw(
                new String(password), BCrypt.gensalt(10)
            );

            String sql = "UPDATE users SET password = ? " +
                "WHERE LOWER(email) = ? AND UPPER(role) = 'ADMIN'";

            try (Connection con = DBConnection.openConnection();
                 PreparedStatement ps = con.prepareStatement(sql)) {

                ps.setString(1, hashed);
                ps.setString(2, email);

                int updated = ps.executeUpdate();

                if (updated == 1) {
                    System.out.println("Admin password updated successfully.");
                } else {
                    System.out.println("Reset not confirmed. Rows updated: " + updated);
                }
            }

        } catch (Exception e) {
            System.out.println("Reset failed: " + e.getMessage());
        } finally {
            Arrays.fill(password, '\0');
            if (confirm != null) Arrays.fill(confirm, '\0');
        }
    }
}
