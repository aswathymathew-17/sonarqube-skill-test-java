package com.example.demo;

import java.util.List;

/**
 * Order pricing helpers.
 */
public class OrderCalculator {

    private static final String STANDARD_SHIPPING = "Standard shipping";
    private static final String EXPRESS_SHIPPING = "Express shipping";

    public double discountFor(String customerType, double total, int items, boolean coupon) {
        double discount = 0;
        if ("GOLD".equals(customerType)) {
            discount = goldDiscount(total, items, coupon);
        } else if ("SILVER".equals(customerType)) {
            discount = silverDiscount(total, coupon);
        }
        return total * (1 - discount);
    }

    private static double goldDiscount(double total, int items, boolean coupon) {
        if (total <= 1000) {
            return coupon ? 0.10 : 0.05;
        }
        if (items > 10) {
            return coupon ? 0.30 : 0.25;
        }
        return coupon ? 0.20 : 0.15;
    }

    private static double silverDiscount(double total, boolean coupon) {
        if (total <= 1000) {
            return 0.02;
        }
        return coupon ? 0.12 : 0.08;
    }

    public boolean isGold(String customerType) {
        return "GOLD".equals(customerType);
    }

    public String label(int level) {
        if (level == 2) {
            return EXPRESS_SHIPPING;
        }
        return STANDARD_SHIPPING;
    }

    public double sum(List<Double> prices) {
        double total = 0;
        for (double p : prices) {
            total += p;
        }
        return total;
    }
}
