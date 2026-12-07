/**
 * Agent action: lists Apex classes whose test coverage is below a threshold.
 */
public with sharing class GetTestCoverageAction {

    /**
     * Input from the agent.
     */
    public class Request {
        @InvocableVariable(label='Minimum Percent'
            description='Coverage threshold in percent, from 1 to 100. Use 75 if the user does not give one.')
        public Integer minPercent;
    }

    public class Response {
        @InvocableVariable(label='Report'
            description='Classes and triggers below the threshold, lowest first, or a message that none were found.')
        public String report;
    }

    @InvocableMethod(label='Get Test Coverage'
        description='Lists Apex classes and triggers whose test coverage is below a threshold. Use when the user asks about test coverage, untested code or coverage errors during deployment.')
    public static List<Response> run(List<Request> requests) {
        List<CoverageService.ClassCoverage> all;
        String error;
        try {
            all = CoverageService.getCoverage();   // one callout for all requests
        } catch (ToolingClient.ToolingException e) {
            error = 'I could not read test coverage from the Tooling API. '
                + 'Check the Tooling named credential. Details: ' + e.getMessage();
        }

        List<Response> out = new List<Response>();
        for (Request req : requests) {
            Response r = new Response();
            Integer minPct = req.minPercent == null ? 75 : req.minPercent;
            r.report = error != null ? error : CoverageService.formatBelow(all, minPct);
            out.add(r);
        }
        return out;
    }
}