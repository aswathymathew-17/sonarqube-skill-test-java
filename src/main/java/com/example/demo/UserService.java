package com.example.demo;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.HashMap;
import java.util.Map;
import java.util.logging.Level;
import java.util.logging.Logger;

/**
 * Deliberately flawed class used to exercise the Sonar -> Claude -> PR loop.
 * Do NOT copy this code into real projects.
 */
public class UserService {

    private static final Logger LOGGER = Logger.getLogger(UserService.class.getName());
    private static final int MAX_LENGTH = 32;

    // VULNERABILITY: hard-coded credentials (java:S2068 / S6437)
    private static final String DB_URL = "jdbc:h2:mem:demo";
    private static final String DB_USER = "admin";
    private static final String DB_PASSWORD = "admin123";

    private final Map<String, String> cache = new HashMap<>();

    public String findEmail(String username) throws SQLException {
        try (Connection conn = DriverManager.getConnection(DB_URL, DB_USER, DB_PASSWORD);
                PreparedStatement stmt = conn.prepareStatement("SELECT email FROM users WHERE name = ?")) {
            stmt.setString(1, username);
            try (ResultSet rs = stmt.executeQuery()) {
                return rs.next() ? rs.getString("email") : null;
            }
        }
    }

    public int emailLength(String username) {
        String email = cache.get(username);
        if (email == null) {
            LOGGER.log(Level.INFO, "no email cached for {0}", username);
            return 0;
        }
        return email.length();
    }

    public void refresh(String username) {
        try {
            cache.put(username, findEmail(username));
        } catch (SQLException e) {
            LOGGER.log(Level.WARNING, "could not refresh email for " + username, e);
        }
    }

    public boolean isValidUsername(String username, boolean strict) {
        if (username == null || username.isEmpty()) {
            return false;
        }
        return !strict || username.length() <= MAX_LENGTH;
    }
}
