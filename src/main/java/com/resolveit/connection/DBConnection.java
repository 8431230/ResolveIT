package com.resolveit.connection;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import java.util.Properties;
import java.util.logging.Level;
import java.util.logging.Logger;

/**
 * Provides JDBC connections to the ResolveIT MySQL database using externalized configuration.
 *
 * <p>Configuration resolution order (highest precedence wins):
 * <ol>
 *   <li>JVM system properties: {@code resolveit.db.url}, {@code resolveit.db.user}, {@code resolveit.db.password}</li>
 *   <li>Environment variables: {@code RESOLVEIT_DB_URL}, {@code RESOLVEIT_DB_USER}, {@code RESOLVEIT_DB_PASSWORD}</li>
 *   <li>Tomcat configuration file: {@code ${catalina.base}/conf/resolveit-db.properties}</li>
 *   <li>User home configuration file: {@code ${user.home}/.resolveit/db.properties}</li>
 *   <li>Classpath resource: {@code /db.properties}</li>
 * </ol>
 */
public final class DBConnection {

    private static final Logger LOGGER = Logger.getLogger(DBConnection.class.getName());

    private static final String DEFAULT_URL =
        "jdbc:mysql://localhost:3306/resolveit?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Kolkata";
    private static final String DEFAULT_USER = "resolveit_app";

    static {
        try {
            Class.forName("com.mysql.cj.jdbc.Driver");
        } catch (ClassNotFoundException e) {
            LOGGER.log(Level.SEVERE, "MySQL JDBC Driver (com.mysql.cj.jdbc.Driver) not found on classpath.", e);
        }
    }

    private DBConnection() {
    }

    /**
     * Opens a new JDBC connection and throws {@link SQLException} if configuration or connection fails.
     */
    public static Connection openConnection() throws SQLException {
        DbConfig config = loadConfig();
        if (config.password == null || config.password.isBlank() || "CHANGE_ME".equals(config.password)) {
            throw new SQLException(
                "ResolveIT database password is not configured. Configure RESOLVEIT_DB_PASSWORD, "
                + "${catalina.base}/conf/resolveit-db.properties, or ${user.home}/.resolveit/db.properties."
            );
        }
        return DriverManager.getConnection(config.url, config.user, config.password);
    }

    /**
     * Convenience wrapper that returns {@code null} and logs an error if a connection cannot be established.
     */
    public static Connection getConnection() {
        try {
            return openConnection();
        } catch (SQLException e) {
            LOGGER.log(Level.SEVERE, "Database connection failed: " + e.getMessage(), e);
            return null;
        }
    }

    /**
     * Returns the resolved configuration source description (without exposing credentials).
     */
    public static String getResolvedConfigSummary() {
        DbConfig config = loadConfig();
        return "source=" + config.source + ", url=" + config.url + ", user=" + config.user;
    }

    private static DbConfig loadConfig() {
        Properties merged = new Properties();
        List<String> sources = new ArrayList<>();

        // 5. Classpath /db.properties (lowest file precedence)
        try (InputStream in = DBConnection.class.getClassLoader().getResourceAsStream("db.properties")) {
            if (in != null) {
                merged.load(in);
                sources.add("classpath:db.properties");
            }
        } catch (IOException e) {
            LOGGER.log(Level.WARNING, "Unable to read classpath db.properties", e);
        }

        // 4. User home ~/.resolveit/db.properties
        String userHome = System.getProperty("user.home");
        if (userHome != null && !userHome.isBlank()) {
            loadFromPath(Paths.get(userHome, ".resolveit", "db.properties"), merged, sources);
        }

        // 3. Tomcat ${catalina.base}/conf/resolveit-db.properties (or catalina.home)
        String catalinaBase = System.getProperty("catalina.base");
        if (catalinaBase == null || catalinaBase.isBlank()) {
            catalinaBase = System.getProperty("catalina.home");
        }
        if (catalinaBase != null && !catalinaBase.isBlank()) {
            loadFromPath(Paths.get(catalinaBase, "conf", "resolveit-db.properties"), merged, sources);
        }

        // 2. Environment variables
        applyOverride(merged, "db.url", System.getenv("RESOLVEIT_DB_URL"), "env:RESOLVEIT_DB_URL", sources);
        applyOverride(merged, "db.user", System.getenv("RESOLVEIT_DB_USER"), "env:RESOLVEIT_DB_USER", sources);
        applyOverride(merged, "db.password", System.getenv("RESOLVEIT_DB_PASSWORD"), "env:RESOLVEIT_DB_PASSWORD", sources);

        // 1. JVM System properties
        applyOverride(merged, "db.url", System.getProperty("resolveit.db.url"), "sys:resolveit.db.url", sources);
        applyOverride(merged, "db.user", System.getProperty("resolveit.db.user"), "sys:resolveit.db.user", sources);
        applyOverride(merged, "db.password", System.getProperty("resolveit.db.password"), "sys:resolveit.db.password", sources);

        String url = trimToNull(merged.getProperty("db.url"));
        String user = trimToNull(merged.getProperty("db.user"));
        String password = merged.getProperty("db.password");

        if (url == null) {
            url = DEFAULT_URL;
        }
        if (user == null) {
            user = DEFAULT_USER;
        }
        if (password != null) {
            password = password.trim();
        }

        String sourceSummary = sources.isEmpty() ? "defaults-only" : String.join(" -> ", sources);
        return new DbConfig(url, user, password, sourceSummary);
    }

    private static void loadFromPath(Path path, Properties target, List<String> sources) {
        if (Files.isRegularFile(path)) {
            try (InputStream in = Files.newInputStream(path)) {
                Properties fileProps = new Properties();
                fileProps.load(in);
                for (String key : fileProps.stringPropertyNames()) {
                    String val = trimToNull(fileProps.getProperty(key));
                    if (val != null) {
                        target.setProperty(key, val);
                    }
                }
                sources.add(path.toString());
            } catch (IOException e) {
                LOGGER.log(Level.WARNING, "Unable to read DB config file: " + path, e);
            }
        }
    }

    private static void applyOverride(Properties target, String key, String value, String label, List<String> sources) {
        if (value != null && !value.isBlank()) {
            target.setProperty(key, value.trim());
            if (!sources.contains(label)) {
                sources.add(label);
            }
        }
    }

    private static String trimToNull(String value) {
        if (value == null) {
            return null;
        }
        String trimmed = value.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }

    private static final class DbConfig {
        private final String url;
        private final String user;
        private final String password;
        private final String source;

        private DbConfig(String url, String user, String password, String source) {
            this.url = url;
            this.user = user;
            this.password = password;
            this.source = source;
        }
    }
}
