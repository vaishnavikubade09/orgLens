@IsTest
public class ToolingMock implements HttpCalloutMock {
    public static String lastEndpoint;
    private Integer statusCode;
    private String body;

    public ToolingMock(Integer statusCode, String body) {
        this.statusCode = statusCode;
        this.body = body;
    }

    public HttpResponse respond(HttpRequest req) {
        lastEndpoint = req.getEndpoint();
        HttpResponse res = new HttpResponse();
        res.setStatusCode(statusCode);
        res.setBody(body);
        return res;
    }
}