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
    void discountBranches() {
        assertEquals(950.0, calc.discountFor("GOLD", 1000.0, 20, false), 0.001);
        assertEquals(1700.0, calc.discountFor("GOLD", 2000.0, 5, false), 0.001);
        assertEquals(1600.0, calc.discountFor("GOLD", 2000.0, 5, true), 0.001);
        assertEquals(1840.0, calc.discountFor("SILVER", 2000.0, 1, false), 0.001);
        assertEquals(1760.0, calc.discountFor("SILVER", 2000.0, 1, true), 0.001);
    }

    @Test
    void labels() {
        assertEquals("Express shipping", calc.label(2));
        assertEquals("Standard shipping", calc.label(1));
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
