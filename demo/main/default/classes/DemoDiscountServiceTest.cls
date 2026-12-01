@IsTest
private class DemoDiscountServiceTest {
    // Tests only standardDiscount, on purpose, so coverage stays low
    @IsTest static void setsStandardDiscount() {
        Demo_Order__c o = new Demo_Order__c(Amount__c = 100);
        insert o;
        o = [SELECT Discount__c FROM Demo_Order__c WHERE Id = :o.Id];
        Assert.areEqual(5, o.Discount__c);
    }
}