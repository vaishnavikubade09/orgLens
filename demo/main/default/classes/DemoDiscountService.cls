public with sharing class DemoDiscountService {
    public static Decimal standardDiscount(Decimal amount) {
        return amount == null ? 0 : amount * 0.05;
    }
    public static Decimal loyaltyDiscount(Decimal amount, Integer years) {
        if (amount == null || years == null) { return 0; }
        if (years > 5) { return amount * 0.15; }
        return amount * 0.10;
    }
    public static Decimal bulkDiscount(Decimal amount, Integer quantity) {
        if (amount == null || quantity == null) { return 0; }
        return quantity >= 100 ? amount * 0.20 : 0;
    }
}