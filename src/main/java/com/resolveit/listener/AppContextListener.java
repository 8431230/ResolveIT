package com.resolveit.listener;

import com.mysql.cj.jdbc.AbandonedConnectionCleanupThread;
import com.resolveit.connection.DBConnection;
import com.resolveit.util.ValidationUtil;
import java.sql.Connection;
import java.sql.Driver;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.Enumeration;
import java.util.Locale;
import java.util.logging.Level;
import java.util.logging.Logger;
import javax.servlet.ServletContextEvent;
import javax.servlet.ServletContextListener;
import javax.servlet.annotation.WebListener;
import org.mindrot.jbcrypt.BCrypt;

/**
 * Handles application startup bootstrap (optional first-admin initialization from environment/JVM properties
 * only when no ADMIN user exists yet) and cleans up MySQL JDBC resources on shutdown.
 */
@WebListener
public class AppContextListener implements ServletContextListener {

    private static final Logger LOGGER = Logger.getLogger(AppContextListener.class.getName());

    @Override
    public void contextInitialized(ServletContextEvent sce) {
        initializeFirstAdminIfConfigured();
    }

    @Override
    public void contextDestroyed(ServletContextEvent sce) {
        ClassLoader appClassLoader = Thread.currentThread().getContextClassLoader();
        Enumeration<Driver> drivers = DriverManager.getDrivers();
        while (drivers.hasMoreElements()) {
            Driver driver = drivers.nextElement();
            if (driver.getClass().getClassLoader() == appClassLoader) {
                try {
                    DriverManager.deregisterDriver(driver);
                } catch (SQLException e) {
                    LOGGER.log(Level.WARNING, "Failed to deregister JDBC driver: " + driver, e);
                }
            }
        }
        AbandonedConnectionCleanupThread.checkedShutdown();
    }

    private void initializeFirstAdminIfConfigured() {
        String email = firstNonBlank(
            System.getProperty("resolveit.init.admin.email"),
            System.getenv("RESOLVEIT_INIT_ADMIN_EMAIL")
        );
        String password = firstNonBlank(
            System.getProperty("resolveit.init.admin.password"),
            System.getenv("RESOLVEIT_INIT_ADMIN_PASSWORD")
        );
        String fullName = firstNonBlank(
            System.getProperty("resolveit.init.admin.name"),
            System.getenv("RESOLVEIT_INIT_ADMIN_NAME")
        );

        if (email == null || password == null) {
            return;
        }
        if (!ValidationUtil.isValidEmail(email) || password.length() < 6 || password.length() > 72) {
            LOGGER.warning("Ignoring invalid RESOLVEIT_INIT_ADMIN_* configuration.");
            return;
        }
        if (fullName == null) {
            fullName = "System Administrator";
        }

        email = email.toLowerCase(Locale.ROOT);
        try (Connection con = DBConnection.openConnection()) {
            try (PreparedStatement countPs = con.prepareStatement("SELECT COUNT(*) FROM users WHERE role = 'ADMIN'");
                 ResultSet rs = countPs.executeQuery()) {
                if (rs.next() && rs.getInt(1) > 0) {
                    return; // An admin already exists; never overwrite
                }
            }

            String hash = BCrypt.hashpw(password, BCrypt.gensalt(10));
            try (PreparedStatement insertPs = con.prepareStatement(
                    "INSERT INTO users (full_name, email, password, role) VALUES (?, ?, ?, 'ADMIN')")) {
                insertPs.setString(1, fullName);
                insertPs.setString(2, email);
                insertPs.setString(3, hash);
                insertPs.executeUpdate();
                LOGGER.info("Initialized first ADMIN account from bootstrap configuration: " + email);
            }
        } catch (SQLException e) {
            LOGGER.log(Level.WARNING, "Skipping first-admin bootstrap check: " + e.getMessage());
        }
    }

    private static String firstNonBlank(String primary, String fallback) {
        String val = ValidationUtil.trimToNull(primary);
        return val != null ? val : ValidationUtil.trimToNull(fallback);
    }
}
