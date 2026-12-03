@IsTest
public class ToolingMock implements HttpCalloutMock {
    public static String lastEndpoint;
    private Integer statusCode;
    private String body;
    private Map<String, String> bodiesByKeyword;

    // Week 1 style: the same answer for every query
    public ToolingMock(Integer statusCode, String body) {
        this.statusCode = statusCode;
        this.body = body;
    }

    // Week 2 style: pick the answer by a word in the query, e.g. 'ApexTrigger'
    public ToolingMock(Map<String, String> bodiesByKeyword) {
        this.statusCode = 200;
        this.bodiesByKeyword = bodiesByKeyword;
    }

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