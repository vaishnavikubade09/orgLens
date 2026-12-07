/**
 * Counts how often each custom field on an object is filled in, to find
 * fields that are rarely or never used.
 */
public with sharing class FieldUsageService {
    // Each field costs one SOQL query, and Apex allows 100 per transaction
    private static final Integer MAX_FIELDS = 80;

    /**
     * Checks custom field usage on an object.
     * @param objectName API name of the object, for example Demo_Order__c
     * @param thresholdPercent Fields filled in on fewer records than this percentage are reported
     * @return A readable report of rarely used fields and fields that could not be checked
     */
    public static String checkUsage(String objectName, Integer thresholdPercent) {
        if (String.isBlank(objectName) || !Pattern.matches('[A-Za-z0-9_]+', objectName)) {
            return 'Please give an object API name, like Account or Demo_Order__c.';
        }
        Integer threshold = thresholdPercent == null ? 5 : thresholdPercent;

        Schema.DescribeSObjectResult d = describe(objectName);
        if (d == null) {
            return 'I could not find an object called ' + objectName + '.';
        }
        String obj = String.escapeSingleQuotes(d.getName());

        Integer total = Database.countQuery('SELECT COUNT() FROM ' + obj, AccessLevel.USER_MODE);
        if (total == 0) {
            return obj + ' has no records yet, so field usage cannot be measured.';
        }

        List<String> lowUsage = new List<String>();
        List<String> notChecked = new List<String>();
        Integer checked = 0;
        for (Schema.SObjectField f : d.fields.getMap().values()) {
            Schema.DescribeFieldResult fd = f.getDescribe();
            if (!isRelevant(fd)) {
                continue;
            }
            if (!isCountable(fd) || checked >= MAX_FIELDS) {
                notChecked.add(fd.getName());
                continue;
            }
            checked++;
            String line = usageLine(obj, fd.getName(), total, threshold);
            if (line != null) {
                lowUsage.add(line);
            }
        }
        return formatResult(obj, threshold, checked, lowUsage, notChecked);
    }

    // DEFERRED loads child relationships only if needed (fixes EagerlyLoadedDescribeSObjectResult)
    private static Schema.DescribeSObjectResult describe(String objectName) {
        try {
            return Schema.describeSObjects(
                new List<String>{ objectName }, SObjectDescribeOptions.DEFERRED)[0];
        } catch (InvalidParameterValueException e) {
            return null;
        }
    }

    // Only custom, non-formula fields the user can see
    private static Boolean isRelevant(Schema.DescribeFieldResult fd) {
        return fd.isCustom() && !fd.isCalculated() && fd.isAccessible();
    }

    // Long text can't be filtered in SOQL; checkboxes are never empty
    private static Boolean isCountable(Schema.DescribeFieldResult fd) {
        return fd.isFilterable() && fd.getType() != Schema.DisplayType.BOOLEAN;
    }

    // Returns a report line if the field is under the threshold, otherwise null
    private static String usageLine(String obj, String fieldName, Integer total, Integer threshold) {
        String field = String.escapeSingleQuotes(fieldName);
        Integer filled = Database.countQuery(
            'SELECT COUNT() FROM ' + obj + ' WHERE ' + field + ' != null',
            AccessLevel.USER_MODE);
        Integer pct = Math.round(100.0 * filled / total);
        return pct < threshold
            ? fieldName + ': ' + pct + '% filled (' + filled + ' of ' + total + ' records)'
            : null;
    }

    private static String formatResult(String obj, Integer threshold, Integer checked,
            List<String> lowUsage, List<String> notChecked) {
        lowUsage.sort();
        notChecked.sort();
        String result = lowUsage.isEmpty()
            ? 'All ' + checked + ' checked custom fields on ' + obj + ' are at least ' + threshold + '% filled.'
            : lowUsage.size() + ' of ' + checked + ' custom fields on ' + obj + ' are under '
                + threshold + '% filled:\n' + String.join(lowUsage, '\n');
        if (!notChecked.isEmpty()) {
            result += '\nNot checked (long text, checkbox or over the limit): ' + String.join(notChecked, ', ');
        }
        return result;
    }
}