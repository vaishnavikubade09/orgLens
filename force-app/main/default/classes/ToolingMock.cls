/**
 * Fake Tooling API for unit tests. Returns a fixed response, or a different
 * response depending on a keyword found in the request URL.
 */
@IsTest
public class ToolingMock implements HttpCalloutMock {
    public static String lastEndpoint;
    private Integer statusCode;
    private String body;
    private Map<String, String> bodiesByKeyword;

    // Week 1 style: the same answer for every query
   /**
     * Returns the same status code and body for every request.
     * @param statusCode HTTP status code to return, for example 200 or 500
     * @param body JSON body to return
     */
    public ToolingMock(Integer statusCode, String body) {
        this.statusCode = statusCode;
        this.body = body;
    }

    // Week 2 style: pick the answer by a word in the query, e.g. 'ApexTrigger'
    /**
     * Returns a body chosen by keyword; requests that match no keyword get an empty result.
     * @param bodiesByKeyword Map of keyword in the URL to the JSON body to return
     */
    public ToolingMock(Map<String, String> bodiesByKeyword) {
        this.statusCode = 200;
        this.bodiesByKeyword = bodiesByKeyword;
    }

    /**
     * Builds the fake HTTP response for a request.
     * @param req The request sent by the code under test
     * @return The fake response
     */
    public HttpResponse respond(HttpRequest req) {
        lastEndpoint = req.getEndpoint();
        String responseBody = body;
        if (bodiesByKeyword != null) {
            responseBody = '{"size":0,"records":[]}';   // default: no rows
            for (String keyword : bodiesByKeyword.keySet()) {
                if (lastEndpoint.contains(keyword)) {
                    responseBody = bodiesByKeyword.get(keyword);
                }
            }
        }
        HttpResponse res = new HttpResponse();
        res.setStatusCode(statusCode);
        res.setBody(responseBody);
        return res;
    }
}