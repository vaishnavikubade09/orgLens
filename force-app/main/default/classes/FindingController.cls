/**
 * Reads and updates Org Findings for the orgLensFindings component.
 */
public with sharing class FindingController {

    /**
     * Returns open findings, newest first.
     * @return Up to 200 open Org_Finding__c records
     */
    @AuraEnabled(cacheable=true)
    public static List<Org_Finding__c> getOpenFindings() {
        return [
            SELECT Id, Name, Type__c, Item__c, Severity__c, Suggested_Fix__c, CreatedDate
            FROM Org_Finding__c
            WHERE Status__c = 'Open'
            WITH USER_MODE
            ORDER BY CreatedDate DESC
            LIMIT 200
        ];
    }

    /**
     * Marks one finding as fixed.
     * @param findingId Id of the Org_Finding__c to update
     */
    @AuraEnabled
    public static void markFixed(Id findingId) {
        try {
            update as user new Org_Finding__c(Id = findingId, Status__c = 'Fixed');
        } catch (Exception e) {
            String msg = 'Could not update the finding: ' + e.getMessage();
            AuraHandledException ex = new AuraHandledException(msg);
            ex.setMessage(msg);
            throw ex;
        }
    }
}