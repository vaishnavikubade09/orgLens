trigger DemoOrderTrigger on Demo_Order__c (before insert, before update) {
    for (Demo_Order__c o : Trigger.new) {
        if (o.Amount__c != null && o.Discount__c == null) {
            o.Discount__c = DemoDiscountService.standardDiscount(o.Amount__c);
        }
    }
}