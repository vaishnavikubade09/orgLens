/** Tests GetTestCoverageAction with fake coverage data from ToolingMock. */

@IsTest
private class GetTestCoverageActionTest {

    private static final String TWO_CLASSES =
        '{"size":2,"records":['
        + '{"ApexClassOrTrigger":{"Name":"LowClass"},"NumLinesCovered":2,"NumLinesUncovered":7},'
        + '{"ApexClassOrTrigger":{"Name":"GoodClass"},"NumLinesCovered":10,"NumLinesUncovered":0}]}';

    private static String runWith(Integer minPercent) {
        GetTestCoverageAction.Request req = new GetTestCoverageAction.Request();
        req.minPercent = minPercent;
        return GetTestCoverageAction.run(
            new List<GetTestCoverageAction.Request>{ req })[0].report;
    }

    @IsTest static void flagsLowCoverageWithDefaultThreshold() {
        Test.setMock(HttpCalloutMock.class, new ToolingMock(200, TWO_CLASSES));
        Test.startTest();
        String report = runWith(null);
        Test.stopTest();

        Assert.isTrue(report.contains('LowClass: 22% (2 of 9 lines)'), report);
        Assert.isFalse(report.contains('GoodClass'), report);
    }

    @IsTest static void reportsNothingBelowLowThreshold() {
        Test.setMock(HttpCalloutMock.class, new ToolingMock(200, TWO_CLASSES));
        Test.startTest();
        String report = runWith(10);
        Test.stopTest();

        Assert.isTrue(report.startsWith('All Apex classes'), report);
    }

    @IsTest static void returnsFriendlyMessageOnError() {
        Test.setMock(HttpCalloutMock.class, new ToolingMock(401, 'Session expired'));
        Test.startTest();
        String report = runWith(75);
        Test.stopTest();

        Assert.isTrue(report.startsWith('I could not read test coverage'), report);
    }
}