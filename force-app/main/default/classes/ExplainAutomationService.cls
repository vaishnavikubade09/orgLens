/**
 * Gets the source of an Apex class, trigger or active Flow and asks AI to
 * explain it in plain English.
 */
public with sharing class ExplainAutomationService {
    // Tests replace this with a fake. For Option B use: new ModelsApiPromptClient()
   @TestVisible private static PromptClient client = new ModelsApiPromptClient();
    private static final Integer MAX_CHARS = 20000;

    /**
     * Explains one automation in plain English.
     * @param automationName API name of the class, trigger or Flow
     * @param automationType ApexClass, ApexTrigger or Flow
     * @return The explanation, or a message if the automation was not found
     */
    public static String explain(String name, String automationType) {
        if (String.isBlank(name) || !Pattern.matches('[A-Za-z0-9_]+', name)) {
            return 'Please give the API name of a Flow, Apex class or trigger, like Demo_Order_Amount_Checked.';
        }
        String type = String.isBlank(automationType) ? 'Flow' : automationType;
        String definition;

        if (type.equalsIgnoreCase('Apex') || type.equalsIgnoreCase('Trigger')) {
            String sobjectName = type.equalsIgnoreCase('Apex') ? 'ApexClass' : 'ApexTrigger';
            List<Map<String, Object>> rows = ToolingClient.query(
                'SELECT Body FROM ' + sobjectName + ' WHERE Name = \'' + name + '\'');
            if (rows.isEmpty()) {
                return 'I could not find ' + type + ' code called ' + name + '.';
            }
            definition = (String) rows[0].get('Body');
        } else {
            // Metadata can only be queried one row at a time, hence LIMIT 1
            List<Map<String, Object>> rows = ToolingClient.query(
                'SELECT Metadata FROM Flow WHERE Definition.DeveloperName = \'' + name
                + '\' AND Status = \'Active\' LIMIT 1');
            if (rows.isEmpty()) {
                return 'I could not find an active Flow called ' + name + '.';
            }
            definition = JSON.serialize(rows[0].get('Metadata'));
        }

        if (definition.length() > MAX_CHARS) {
            definition = definition.left(MAX_CHARS);
        }
        return client.generate('Explain_Automation', type + ' ' + name + ':\n' + definition);
    }
}