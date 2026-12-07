/** Tests ToolingClient: success response and error handling. */
@IsTest
private class ToolingClientTest {

    @IsTest static void returnsRecords() {
        Test.setMock(HttpCalloutMock.class, new ToolingMock(200,
            '{"size":1,"records":[{"Name":"MyClass"}]}'));

        Test.startTest();
        List<Map<String, Object>> rows = ToolingClient.query('SELECT Name FROM ApexClass');
        Test.stopTest();

        Assert.areEqual(1, rows.size());
        Assert.areEqual('MyClass', rows[0].get('Name'));
        Assert.isTrue(ToolingMock.lastEndpoint.startsWith('callout:Tooling/services/data/'),
            'Should call through the Tooling named credential');
    }

    @IsTest static void throwsOnError() {
        Test.setMock(HttpCalloutMock.class, new ToolingMock(500, 'Server error'));
        try {
            ToolingClient.query('SELECT Name FROM ApexClass');
            Assert.fail('Expected a ToolingException');
        } catch (ToolingClient.ToolingException e) {
            Assert.isTrue(e.getMessage().contains('500'));
        }
    }
}