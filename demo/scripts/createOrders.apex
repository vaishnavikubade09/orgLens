// Creates 50 Demo Orders for OrgLens testing.
// Legacy_Code__c, Old_Region__c and Notes_2__c stay empty on purpose.
List<Demo_Order__c> orders = new List<Demo_Order__c>();
for (Integer i = 1; i <= 50; i++) {
    orders.add(new Demo_Order__c(Amount__c = 100 * i));
}
insert orders;

// Flow 1 sets every new order to 'New', so update some afterwards
// to get realistic, mixed statuses. Amount doesn't change, so Flow 2 won't run.
for (Integer i = 0; i < orders.size(); i++) {
    if (Math.mod(i, 3) == 1) {
        orders[i].Status__c = 'Approved';
    } else if (Math.mod(i, 3) == 2) {
        orders[i].Status__c = 'Shipped';
    }
}
update orders;