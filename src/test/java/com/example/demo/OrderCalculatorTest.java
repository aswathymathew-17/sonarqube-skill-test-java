package com.example.demo;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;
import org.junit.jupiter.api.Test;

class OrderCalculatorTest {

    private final OrderCalculator calc = new OrderCalculator();

    @Test
    void goldBigOrderWithCouponGetsThirtyPercent() {
        assertEquals(1400.0, calc.discountFor("GOLD", 2000.0, 11, true), 0.001);
    }

    @Test
    void silverSmallOrderGetsTwoPercent() {
        assertEquals(98.0, calc.discountFor("SILVER", 100.0, 1, false), 0.001);
    }

    @Test
    void unknownCustomerGetsNoDiscount() {
        assertEquals(100.0, calc.discountFor("BRONZE", 100.0, 1, false), 0.001);
    }

    @Test
    void sumAddsPrices() {
        assertEquals(6.0, calc.sum(List.of(1.0, 2.0, 3.0)), 0.001);
    }

    @Test
    void goldIsDetected() {
        assertTrue(calc.isGold("GOLD"));
        assertFalse(calc.isGold("SILVER"));
    }
}
