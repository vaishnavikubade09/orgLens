public with sharing class FindAutomationAction {

    public class Request {
        @InvocableVariable(required=true label='Object API Name'
            description='API name of the object, such as Account, Case or Demo_Order__c. Custom objects end in __c.')
        public String objectName;
    }

    public class Response {
        @InvocableVariable(label='Automation Report'
            description='The triggers and record-triggered Flows that run on the object.')
        public String report;
    }

    @InvocableMethod(label='Find Automation'
        description='Lists the Apex triggers and record-triggered Flows that run when records of an object are saved. Use when the user asks what automation, flows or triggers run on an object.')
    public static List<Response> run(List<Request> requests) {
        List<Response> out = new List<Response>();
        for (Request req : requests) {
            Response r = new Response();
            try {
                r.report = AutomationService.describeAutomation(req.objectName);
            } catch (ToolingClient.ToolingException e) {
                r.report = 'I could not read automation from the Tooling API. Details: ' + e.getMessage();
            }
            out.add(r);
        }
        return out;
    }
}