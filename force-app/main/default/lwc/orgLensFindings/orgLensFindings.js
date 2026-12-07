import { LightningElement, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getOpenFindings from '@salesforce/apex/FindingController.getOpenFindings';
import markFixed from '@salesforce/apex/FindingController.markFixed';

const COLUMNS = [
    { label: 'Finding', fieldName: 'Name', initialWidth: 100 },
    { label: 'Severity', fieldName: 'Severity__c', initialWidth: 100 },
    { label: 'Type', fieldName: 'Type__c', initialWidth: 130 },
    { label: 'Item', fieldName: 'Item__c' },
    { label: 'Suggested fix', fieldName: 'Suggested_Fix__c', wrapText: true },
    {
        type: 'button',
        initialWidth: 130,
        typeAttributes: { label: 'Mark fixed', name: 'fix', variant: 'brand-outline' }
    }
];

export default class OrgLensFindings extends LightningElement {
    columns = COLUMNS;
    findings = [];
    error;
    wiredResult;

    get hasFindings() {
        return this.findings.length > 0;
    }

    @wire(getOpenFindings)
    wiredFindings(result) {
        this.wiredResult = result;
        if (result.data) {
            this.findings = result.data;
            this.error = undefined;
        } else if (result.error) {
            this.error = result.error;
            this.findings = [];
        }
    }

    async handleRowAction(event) {
        const row = event.detail.row;
        try {
            await markFixed({ findingId: row.Id });
            this.dispatchEvent(new ShowToastEvent({
                title: 'Finding fixed',
                message: row.Name + ' marked as fixed',
                variant: 'success'
            }));
            await refreshApex(this.wiredResult);
        } catch (e) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Could not update',
                message: e.body ? e.body.message : e.message,
                variant: 'error'
            }));
        }
    }
}