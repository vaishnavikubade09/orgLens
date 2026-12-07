/** Tests FindingController: open findings only, Mark fixed, and no access without permission. */
@IsTest
private class FindingControllerTest {

    @IsTest static void returnsOnlyOpenFindings() {
        insert new List<Org_Finding__c>{
            new Org_Finding__c(Item__c = 'OpenOne', Status__c = 'Open'),
            new Org_Finding__c(Item__c = 'FixedOne', Status__c = 'Fixed')
        };

        Test.startTest();
        List<Org_Finding__c> open = FindingController.getOpenFindings();
        Test.stopTest();

        Assert.areEqual(1, open.size(), 'Only open findings should be returned');
        Assert.areEqual('OpenOne', open[0].Item__c);
    }

    @IsTest static void marksFindingFixed() {
        Org_Finding__c f = new Org_Finding__c(Item__c = 'DemoDiscountService', Status__c = 'Open');
        insert f;

        Test.startTest();
        FindingController.markFixed(f.Id);
        Test.stopTest();

        Assert.areEqual('Fixed', [SELECT Status__c FROM Org_Finding__c WHERE Id = :f.Id].Status__c);
    }

    @IsTest static void markFixedFailsWithoutAccess() {
        Org_Finding__c f = new Org_Finding__c(Item__c = 'DemoDiscountService', Status__c = 'Open');
        insert f;
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1];
        User u = new User(
            Alias = 'nolwc', Email = 'nolwc@orglens.test', LastName = 'NoAccess',
            Username = 'nolwc' + System.currentTimeMillis() + '@orglens.test',
            ProfileId = p.Id, TimeZoneSidKey = 'Europe/Berlin',
            LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US');
        insert u;

        Boolean failed = false;
        System.runAs(u) {
            try {
                FindingController.markFixed(f.Id);
            } catch (AuraHandledException e) {
                failed = e.getMessage().startsWith('Could not update the finding');
            }
        }
        Assert.isTrue(failed, 'A user without access must not update findings');
    }
}