package com.example.demo;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;

class UserServiceTest {

    private final UserService service = new UserService();

    @Test
    void validUsernameIsAccepted() {
        assertTrue(service.isValidUsername("aswathy", false));
    }

    @Test
    void emptyUsernameIsRejected() {
        assertFalse(service.isValidUsername("", false));
    }
}
