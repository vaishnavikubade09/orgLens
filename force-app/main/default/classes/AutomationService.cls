public with sharing class AutomationService {

    // Test hook: FlowDefinitionView uses normal SOQL, which ToolingMock can't fake.
    // Tests put fake Flow rows here; real runs leave it null.
    @TestVisible private static List<Map<String, Object>> mockFlows;

    public static String describeAutomation(String objectName) {
        // 1. Only allow safe API names (blocks SOQL injection)
        if (String.isBlank(objectName) || !Pattern.matches('[A-Za-z0-9_]+', objectName)) {
            return 'Please give an object API name, like Account or Demo_Order__c.';
        }

        // 2. Check the object exists (Tooling API)
        List<Map<String, Object>> entity = ToolingClient.query(
            'SELECT DurableId, QualifiedApiName FROM EntityDefinition '
            + 'WHERE QualifiedApiName = \'' + objectName + '\'');
        if (entity.isEmpty()) {
            return 'I could not find an object called ' + objectName + '.';
        }
          String durableId = (String) entity[0].get('DurableId');

        // 3. Triggers on the object (Tooling API). Task 1 showed TableEnumOrId holds the name.
        List<String> lines = new List<String>();
        for (Map<String, Object> t : ToolingClient.query(
                'SELECT Name, Status FROM ApexTrigger WHERE TableEnumOrId = \'' + objectName + '\'')) {
            lines.add('Trigger: ' + t.get('Name') + ' (' + t.get('Status') + ')');
        }

        // 4. Record-triggered Flows on the object (normal SOQL, see Task 1 Q3)
        for (Map<String, Object> f : queryFlows(objectName, durableId)) {
            String state = (Boolean) f.get('IsActive') ? 'active' : 'inactive';
            lines.add('Flow: ' + f.get('ApiName') + ' (' + state + ', ' + f.get('TriggerType') + ')');
        }

        if (lines.isEmpty()) {
            return 'No triggers or record-triggered Flows run on ' + objectName + '.';
        }
        return lines.size() + ' automations run on ' + objectName + ':\n' + String.join(lines, '\n');
    }

    private static List<Map<String, Object>> queryFlows(String objectName, String durableId) {
        if (mockFlows != null) {
            return mockFlows;
        }
        // Match by name OR by object ID (first 15 characters), case-insensitive
        Set<String> keys = new Set<String>{ objectName.toLowerCase() };
        if (durableId != null) {
            keys.add(durableId.left(15).toLowerCase());
        }

        List<Map<String, Object>> rows = new List<Map<String, Object>>();
        for (FlowDefinitionView f : [
                SELECT ApiName, IsActive, TriggerType, TriggerObjectOrEventId
                FROM FlowDefinitionView
                WHERE ProcessType = 'AutoLaunchedFlow'
                WITH USER_MODE
                LIMIT 2000]) {
            if (f.TriggerType == null || f.TriggerObjectOrEventId == null) {
                continue;   // not a record-triggered Flow
            }
            String target = String.valueOf(f.TriggerObjectOrEventId);
            if (target.length() == 18) {
                target = target.left(15);   // compare IDs in 15-character form
            }
            if (keys.contains(target.toLowerCase())) {
                rows.add(new Map<String, Object>{
                    'ApiName' => f.ApiName,
                    'IsActive' => f.IsActive,
                    'TriggerType' => f.TriggerType
                });
            }
        }
        return rows;
    }
}