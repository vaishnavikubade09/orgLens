/** Tests SaveFindingAction: saves a finding, applies defaults, and blocks users without access. */
@IsTest
private class SaveFindingActionTest {

    private static SaveFindingAction.Request request(String type, String severity) {
        SaveFindingAction.Request req = new SaveFindingAction.Request();
        req.item = 'DemoDiscountService';
        req.findingType = type;
        req.severity = severity;
        req.suggestedFix = 'Add tests for loyaltyDiscount and bulkDiscount.';
        return req;
    }

    @IsTest static void savesFinding() {
        Test.startTest();
        String msg = SaveFindingAction.run(
            new List<SaveFindingAction.Request>{ request('Coverage', 'High') })[0].message;
        Test.stopTest();

        Assert.isTrue(msg.startsWith('Saved finding F-'), msg);
        Org_Finding__c f = [SELECT Type__c, Severity__c, Status__c FROM Org_Finding__c LIMIT 1];
        Assert.areEqual('Coverage', f.Type__c);
        Assert.areEqual('High', f.Severity__c);
        Assert.areEqual('Open', f.Status__c);
    }

    @IsTest static void usesDefaultsForUnknownValues() {
        SaveFindingAction.run(
            new List<SaveFindingAction.Request>{ request('Critical', 'Urgent') });

        Org_Finding__c f = [SELECT Type__c, Severity__c FROM Org_Finding__c LIMIT 1];
        Assert.areEqual('Other', f.Type__c);
        Assert.areEqual('Medium', f.Severity__c);
    }

    @IsTest static void blocksUserWithoutPermission() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1];
        User u = new User(
            Alias = 'nopsu', Email = 'noperm@orglens.test', LastName = 'NoPerm',
            Username = 'noperm' + System.currentTimeMillis() + '@orglens.test',
            ProfileId = p.Id, TimeZoneSidKey = 'Europe/Berlin',
            LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US');
        insert u;

        String msg;
        System.runAs(u) {
            msg = SaveFindingAction.run(
                new List<SaveFindingAction.Request>{ request('Coverage', 'High') })[0].message;
        }
        Assert.isTrue(msg.startsWith('I could not save the finding'), msg);
    }
}