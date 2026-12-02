public with sharing class ToolingClient {
    @TestVisible private static final String API_VERSION = 'v68.0';

    public class ToolingException extends Exception {}

    public static List<Map<String, Object>> query(String soql) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:Tooling/services/data/' + API_VERSION
            + '/tooling/query?q=' + EncodingUtil.urlEncode(soql, 'UTF-8'));
        req.setMethod('GET');
        req.setTimeout(20000);

        HttpResponse res = new Http().send(req);
        if (res.getStatusCode() != 200) {
            throw new ToolingException('Tooling API returned '
                + res.getStatusCode() + ': ' + res.getBody());
        }

        Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        List<Map<String, Object>> records = new List<Map<String, Object>>();
        for (Object o : (List<Object>) body.get('records')) {
            records.add((Map<String, Object>) o);
        }
        return records;
    }
}