@IsTest
private class FindAutomationActionTest {

    private static String runWith(String objectName) {
        FindAutomationAction.Request req = new FindAutomationAction.Request();
        req.objectName = objectName;
        return FindAutomationAction.run(
            new List<FindAutomationAction.Request>{ req })[0].report;
    }

    @IsTest static void listsTriggersAndFlows() {
        Test.setMock(HttpCalloutMock.class, new ToolingMock(new Map<String, String>{
            'EntityDefinition' => '{"size":1,"records":[{"DurableId":"01I000000000001","QualifiedApiName":"Demo_Order__c"}]}',
            'ApexTrigger' => '{"size":1,"records":[{"Name":"DemoOrderTrigger","Status":"Active"}]}'
        }));
        AutomationService.mockFlows = new List<Map<String, Object>>{
            new Map<String, Object>{ 'ApiName' => 'Demo_Order_Set_Status', 'IsActive' => true, 'TriggerType' => 'RecordBeforeSave' },
            new Map<String, Object>{ 'ApiName' => 'Demo_Order_Amount_Checked', 'IsActive' => true, 'TriggerType' => 'RecordBeforeSave' }
        };

        Test.startTest();
        String report = runWith('Demo_Order__c');
        Test.stopTest();

        Assert.isTrue(report.startsWith('3 automations run on Demo_Order__c'), report);
        Assert.isTrue(report.contains('Trigger: DemoOrderTrigger'), report);
        Assert.isTrue(report.contains('Flow: Demo_Order_Amount_Checked'), report);
    }

    @IsTest static void reportsNoAutomation() {
        Test.setMock(HttpCalloutMock.class, new ToolingMock(new Map<String, String>{
            'EntityDefinition' => '{"size":1,"records":[{"DurableId":"01I000000000001","QualifiedApiName":"Quiet__c"}]}'
        }));
        AutomationService.mockFlows = new List<Map<String, Object>>();

        Test.startTest();
        String report = runWith('Quiet__c');
        Test.stopTest();

        Assert.isTrue(report.startsWith('No triggers or record-triggered Flows'), report);
    }

    @IsTest static void reportsUnknownObject() {
        Test.setMock(HttpCalloutMock.class, new ToolingMock(new Map<String, String>()));
        Test.startTest();
        String report = runWith('Not_Real__c');
        Test.stopTest();

        Assert.isTrue(report.startsWith('I could not find an object'), report);
    }

    @IsTest static void rejectsUnsafeName() {
        String report = runWith('Account\' OR Name != \'');
        Assert.isTrue(report.startsWith('Please give an object API name'), report);
    }

    @IsTest static void returnsFriendlyMessageOnError() {
        Test.setMock(HttpCalloutMock.class, new ToolingMock(500, 'Server error'));
        Test.startTest();
        String report = runWith('Account');
        Test.stopTest();

        Assert.isTrue(report.startsWith('I could not read automation'), report);
    }
}