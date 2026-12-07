/**
 * Agent action: lists custom fields on an object that are rarely filled in.
 */
public with sharing class CheckFieldUsageAction {

    public class Request {
        @InvocableVariable(required=true label='Object API Name'
            description='API name of the object, such as Account or Demo_Order__c. Custom objects end in __c.')
        public String objectName;

        @InvocableVariable(label='Threshold Percent'
            description='Fields filled in on fewer records than this percent are reported. Use 5 if the user does not give one.')
        public Integer thresholdPercent;
    }

    public class Response {
        @InvocableVariable(label='Field Usage Report'
            description='Custom fields that are rarely filled in, with their fill rate.')
        public String report;
    }

    @InvocableMethod(label='Check Field Usage'
        description='Finds custom fields on an object that are rarely or never filled in. Use when the user asks about unused, empty or unnecessary fields.')
    public static List<Response> run(List<Request> requests) {
        List<Response> out = new List<Response>();
        for (Request req : requests) {
            Response r = new Response();
            r.report = FieldUsageService.checkUsage(req.objectName, req.thresholdPercent);
            out.add(r);
        }
        return out;
    }
}