package com.example.demo;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.HashMap;
import java.util.Map;

/**
 * Deliberately flawed class used to exercise the Sonar -> Claude -> PR loop.
 * Do NOT copy this code into real projects.
 */
public class UserService {

    // VULNERABILITY: hard-coded credentials (java:S2068 / S6437)
    private static final String DB_URL = "jdbc:h2:mem:demo";
    private static final String DB_USER = "admin";
    private static final String DB_PASSWORD = "admin123";

    private final Map<String, String> cache = new HashMap<>();

    // VULNERABILITY: SQL injection via string concatenation (java:S3649)
    public String findEmail(String username) throws SQLException {
        Connection conn = DriverManager.getConnection(DB_URL, DB_USER, DB_PASSWORD);
        Statement stmt = conn.createStatement();
        ResultSet rs = stmt.executeQuery(
                "SELECT email FROM users WHERE name = '" + username + "'");
        String email = null;
        if (rs.next()) {
            email = rs.getString("email");
        }
        // BUG: resources (rs, stmt, conn) are never closed (java:S2095)
        return email;
    }

    // BUG: possible NullPointerException - cache.get may return null (java:S2259)
    public int emailLength(String username) {
        String email = cache.get(username);
        if (email == null) {
            System.out.println("no email cached for " + username);
        }
        return email.length();
    }

    // CODE SMELL: empty catch block + generic exception (java:S108, S2221)
    public void refresh(String username) {
        try {
            cache.put(username, findEmail(username));
        } catch (Exception e) {
        }
    }

    // CODE SMELL: unused private method (java:S1144)
    private void legacyCleanup() {
        cache.clear();
    }

    // CODE SMELL: unused local variable + unused parameter (java:S1481, S1172)
    public boolean isValidUsername(String username, boolean strict) {
        int maxLength = 32;
        return username != null && !username.isEmpty();
    }
}
