/** Tests ExplainAutomationAction with a fake PromptClient, so no real AI is called. */
@IsTest
private class ExplainAutomationActionTest {

    private class FakePromptClient implements PromptClient {
        public String lastSource;
        public String generate(String templateApiName, String sourceText) {
            lastSource = sourceText;
            return 'FAKE SUMMARY';
        }
    }

    private static String runWith(String name, String type) {
        ExplainAutomationAction.Request req = new ExplainAutomationAction.Request();
        req.automationName = name;
        req.automationType = type;
        return ExplainAutomationAction.run(
            new List<ExplainAutomationAction.Request>{ req })[0].explanation;
    }

    @IsTest static void explainsFlow() {
        FakePromptClient fake = new FakePromptClient();
        ExplainAutomationService.client = fake;
        Test.setMock(HttpCalloutMock.class, new ToolingMock(new Map<String, String>{
            'Metadata' => '{"size":1,"records":[{"Metadata":{"label":"Demo Order Amount Checked","processType":"AutoLaunchedFlow"}}]}'
        }));

        Test.startTest();
        String result = runWith('Demo_Order_Amount_Checked', 'Flow');
        Test.stopTest();

        Assert.areEqual('FAKE SUMMARY', result);
        Assert.isTrue(fake.lastSource.contains('Demo_Order_Amount_Checked'), fake.lastSource);
        Assert.isTrue(fake.lastSource.contains('AutoLaunchedFlow'), fake.lastSource);
    }

    @IsTest static void explainsApexClass() {
        FakePromptClient fake = new FakePromptClient();
        ExplainAutomationService.client = fake;
        Test.setMock(HttpCalloutMock.class, new ToolingMock(new Map<String, String>{
            'ApexClass' => '{"size":1,"records":[{"Body":"public class DemoDiscountService {}"}]}'
        }));

        Test.startTest();
        runWith('DemoDiscountService', 'Apex');
        Test.stopTest();

        Assert.isTrue(fake.lastSource.contains('public class DemoDiscountService'), fake.lastSource);
    }

    @IsTest static void reportsMissingFlow() {
        ExplainAutomationService.client = new FakePromptClient();
        Test.setMock(HttpCalloutMock.class, new ToolingMock(new Map<String, String>()));
        Test.startTest();
        String result = runWith('No_Such_Flow', 'Flow');
        Test.stopTest();

        Assert.isTrue(result.startsWith('I could not find an active Flow'), result);
    }

    @IsTest static void rejectsUnsafeName() {
        String result = runWith('X\' OR Name != \'', 'Apex');
        Assert.isTrue(result.startsWith('Please give the API name'), result);
    }

    @IsTest static void handlesToolingError() {
        ExplainAutomationService.client = new FakePromptClient();
        Test.setMock(HttpCalloutMock.class, new ToolingMock(500, 'Server error'));
        Test.startTest();
        String result = runWith('Demo_Order_Amount_Checked', 'Flow');
        Test.stopTest();

        Assert.isTrue(result.startsWith('I could not read the definition'), result);
    }
    @IsTest
    static void returnsMessageOnToolingError() {
        // Tooling API fails with 500, so the catch block (lines 31-32) runs
        Test.setMock(HttpCalloutMock.class, new ToolingMock(500, '{"error":"Server error"}'));
        ExplainAutomationService.client = new FakePromptClient();

        ExplainAutomationAction.Request req = new ExplainAutomationAction.Request();
        req.automationName = 'Demo_Order_Amount_Checked';
        req.automationType = 'Flow';

        Test.startTest();
        List<ExplainAutomationAction.Response> results = 
            ExplainAutomationAction.run(new List<ExplainAutomationAction.Request>{ req });
        Test.stopTest();

        Assert.isNotNull(results[0].explanation, 'An error message should be returned');
    }
}