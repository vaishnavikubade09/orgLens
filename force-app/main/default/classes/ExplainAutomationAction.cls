/**
 * Agent action: explains an Apex class, trigger or Flow in plain English using AI.
 */
public with sharing class ExplainAutomationAction {
    public class Request {
        @InvocableVariable(required=true label='Automation Name'
            description='API name of the Flow, Apex class or trigger, such as Demo_Order_Amount_Checked or DemoDiscountService.')
        public String automationName;

        @InvocableVariable(label='Automation Type'
            description='One of: Flow, Apex, Trigger. Use Flow if the user does not say.')
        public String automationType;
    }

    public class Response {
        @InvocableVariable(label='Explanation'
            description='A plain-English explanation of what the automation does.')
        public String explanation;
    }

    @InvocableMethod(label='Explain Automation'
        description='Explains in plain English what a Flow, Apex class or trigger does. Use when the user asks what an automation does or how it works.')
    public static List<Response> run(List<Request> requests) {
        List<Response> out = new List<Response>();
        for (Request req : requests) {
            Response r = new Response();
            try {
                r.explanation = ExplainAutomationService.explain(req.automationName, req.automationType);
            } catch (ToolingClient.ToolingException e) {
                r.explanation = 'I could not read the definition from the Tooling API. Details: ' + e.getMessage();
            } catch (Exception e) {
                r.explanation = 'I could not generate an explanation right now. Details: ' + e.getMessage();
            }
            out.add(r);
        }
        return out;
    }
}