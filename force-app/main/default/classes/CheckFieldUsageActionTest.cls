/** Tests CheckFieldUsageAction on Org_Finding__c: unused fields and fields that cannot be checked. */
@IsTest
private class CheckFieldUsageActionTest {

    private static String runWith(String objectName, Integer threshold) {
        CheckFieldUsageAction.Request req = new CheckFieldUsageAction.Request();
        req.objectName = objectName;
        req.thresholdPercent = threshold;
        return CheckFieldUsageAction.run(
            new List<CheckFieldUsageAction.Request>{ req })[0].report;
    }

    @IsTest static void flagsEmptyField() {
        List<Org_Finding__c> findings = new List<Org_Finding__c>();
        for (Integer i = 0; i < 20; i++) {
            findings.add(new Org_Finding__c(Item__c = 'Item ' + i, Severity__c = 'High'));
        }
        insert findings;

        Test.startTest();
        String report = runWith('Org_Finding__c', null);
        Test.stopTest();

        Assert.isTrue(report.contains('Type__c: 0% filled'), report);
        Assert.isFalse(report.contains('Severity__c:'), report);
        Assert.isTrue(report.contains('Suggested_Fix__c'), 'Long text should be listed as not checked');
    }

    @IsTest static void reportsNoRecords() {
        String report = runWith('Org_Finding__c', null);
        Assert.isTrue(report.contains('has no records yet'), report);
    }

    @IsTest static void reportsUnknownObject() {
        String report = runWith('Not_Real__c', null);
        Assert.isTrue(report.startsWith('I could not find an object'), report);
    }

    @IsTest static void rejectsUnsafeName() {
        String report = runWith('Account WHERE Id != null', null);
        Assert.isTrue(report.startsWith('Please give an object API name'), report);
    }
}