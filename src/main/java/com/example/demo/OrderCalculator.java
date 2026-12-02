package com.example.demo;

import java.util.List;

/**
 * Deliberately flawed class (cognitive complexity, duplication, magic values).
 */
public class OrderCalculator {

    // CODE SMELL: high cognitive complexity from nested branching (java:S3776)
    public double discountFor(String customerType, double total, int items, boolean coupon) {
        double discount = 0;
        if (customerType.equals("GOLD")) {
            if (total > 1000) {
                if (items > 10) {
                    if (coupon) {
                        discount = 0.30;
                    } else {
                        discount = 0.25;
                    }
                } else {
                    if (coupon) {
                        discount = 0.20;
                    } else {
                        discount = 0.15;
                    }
                }
            } else {
                if (coupon) {
                    discount = 0.10;
                } else {
                    discount = 0.05;
                }
            }
        } else if (customerType.equals("SILVER")) {
            if (total > 1000) {
                if (coupon) {
                    discount = 0.12;
                } else {
                    discount = 0.08;
                }
            } else {
                discount = 0.02;
            }
        }
        return total * (1 - discount);
    }

    // BUG: comparing strings with == (java:S4973)
    public boolean isGold(String customerType) {
        return customerType == "GOLD";
    }

    // CODE SMELL: duplicated string literal repeated 4+ times (java:S1192)
    public String label(int level) {
        if (level == 1) {
            return "Standard shipping";
        } else if (level == 2) {
            return "Express shipping";
        } else if (level == 3) {
            return "Standard shipping";
        } else if (level == 4) {
            return "Standard shipping";
        }
        return "Standard shipping";
    }

    // CODE SMELL: commented-out code (java:S125)
    public double sum(List<Double> prices) {
        double total = 0;
        for (double p : prices) {
            total += p;
        }
        // double tax = total * 0.18;
        // total = total + tax;
        return total;
    }
}
