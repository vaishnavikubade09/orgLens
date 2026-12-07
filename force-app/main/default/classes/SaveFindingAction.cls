/**
 * Agent action: saves a problem found by the agent as an Org_Finding__c record,
 * so the team can track and fix it.
 */
public with sharing class SaveFindingAction {
    private static final Set<String> TYPES =
        new Set<String>{ 'Automation', 'Coverage', 'Unused Field', 'Other' };
    private static final Set<String> SEVERITIES =
        new Set<String>{ 'High', 'Medium', 'Low' };

    public class Request {
        @InvocableVariable(required=true label='Item'
            description='The exact component the finding is about, such as DemoDiscountService or Demo_Order__c.Legacy_Code__c.')
        public String item;

        @InvocableVariable(label='Type'
            description='One of: Automation, Coverage, Unused Field, Other.')
        public String findingType;

        @InvocableVariable(label='Severity'
            description='One of: High, Medium, Low. Use Medium if the user does not say.')
        public String severity;

        @InvocableVariable(label='Suggested Fix'
            description='A short suggestion for how to fix the problem.')
        public String suggestedFix;
    }

    public class Response {
        @InvocableVariable(label='Result'
            description='Confirmation with the finding number, or an error message.')
        public String message;
    }

    @InvocableMethod(label='Save Finding'
        description='Saves a problem as an Org Finding record so the team can track it. Only use after the user has confirmed they want to save it.')
    public static List<Response> run(List<Request> requests) {
        List<Org_Finding__c> findings = new List<Org_Finding__c>();
        for (Request req : requests) {
            findings.add(new Org_Finding__c(
                Item__c = req.item == null ? null : req.item.left(255),
                Type__c = TYPES.contains(req.findingType) ? req.findingType : 'Other',
                Severity__c = SEVERITIES.contains(req.severity) ? req.severity : 'Medium',
                Suggested_Fix__c = req.suggestedFix,
                Status__c = 'Open'
            ));
        }

        List<Response> out = new List<Response>();
        try {
            insert as user findings;
            Map<Id, Org_Finding__c> saved = new Map<Id, Org_Finding__c>(
                [SELECT Name, Item__c, Severity__c FROM Org_Finding__c
                 WHERE Id IN :findings WITH USER_MODE]);
            for (Org_Finding__c f : findings) {
                Org_Finding__c s = saved.get(f.Id);
                Response r = new Response();
                r.message = 'Saved finding ' + s.Name + ' for ' + s.Item__c
                    + ' (' + s.Severity__c + ' severity).';
                out.add(r);
            }
        } catch (Exception e) {
            for (Request req : requests) {
                Response r = new Response();
                r.message = 'I could not save the finding. You may not have the OrgLens User '
                    + 'permission set. Details: ' + e.getMessage();
                out.add(r);
            }
        }
        return out;
    }
}