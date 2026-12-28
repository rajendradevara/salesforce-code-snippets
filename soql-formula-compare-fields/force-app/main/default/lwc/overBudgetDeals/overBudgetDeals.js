import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getDeals from '@salesforce/apex/OverBudgetDealsController.getDeals';
import getExamples from '@salesforce/apex/OverBudgetDealsController.getExamples';
import runExample from '@salesforce/apex/OverBudgetDealsController.runExample';

// Keep in step with the two queries in OverBudgetDealsController.
const QUERY = [
    { id: 'select', text: 'SELECT Id, Name, Account.Name, Amount, Customer_Budget__c FROM Opportunity' },
    { id: 'open', text: 'WHERE IsClosed = FALSE' },
    { id: 'formula', text: "  AND FORMULA('Amount - Customer_Budget__c') > 0", style: 'line key' },
    { id: 'budget', text: '  AND Customer_Budget__c != NULL', style: 'line check' },
    { id: 'end', text: 'WITH USER_MODE ORDER BY Amount DESC LIMIT 200' }
];

export default class OverBudgetDeals extends NavigationMixin(LightningElement) {
    skipNoBudget = true;
    deals;
    error;
    examples = [];
    examplesError;
    results = {};

    @wire(getDeals, { skipNoBudget: '$skipNoBudget' })
    handleDeals({ data, error }) {
        if (data) {
            this.deals = data;
            this.error = undefined;
        } else if (error) {
            this.deals = undefined;
            this.error = error.body?.message ?? 'Could not load deals.';
        }
    }

    @wire(getExamples)
    handleExamples({ data, error }) {
        if (data) {
            this.examples = data;
            this.examplesError = undefined;
        } else if (error) {
            this.examplesError = error.body?.message ?? 'Could not load the examples.';
        }
    }

    get loading() {
        return !this.deals && !this.error;
    }

    get empty() {
        return this.deals?.length === 0;
    }

    get rows() {
        return this.deals.map((deal) => {
            const noBudget = deal.budget === undefined || deal.budget === null;
            return { ...deal, noBudget, style: noBudget ? 'no-budget' : '', url: `/lightning/r/Opportunity/${deal.id}/view` };
        });
    }

    get queryLines() {
        return QUERY.filter((line) => this.skipNoBudget || line.id !== 'budget').map((line) => ({ style: 'line', ...line }));
    }

    get exampleRows() {
        return this.examples.map((example) => {
            const { running = false, rowCount, error } = this.results[example.key] ?? {};
            let message = '';
            if (running) message = 'Running…';
            else if (error) message = error;
            else if (rowCount !== undefined) message = `Works: ${rowCount} ${rowCount === 1 ? 'deal' : 'deals'} found`;
            const outcome = running || !message ? '' : error ? 'rejected' : 'accepted';
            return { ...example, running, message, runLabel: `Run ${example.condition}`, style: `result ${outcome}` };
        });
    }

    async runExample(event) {
        const { key } = event.currentTarget.dataset;
        this.results = { ...this.results, [key]: { running: true } };
        let result;
        try {
            result = await runExample({ key });
        } catch (error) {
            result = { error: error.body?.message ?? 'Could not run this example.' };
        }
        this.results = { ...this.results, [key]: result };
    }

    handleToggle(event) {
        this.skipNoBudget = event.detail.checked;
    }

    openDeal(event) {
        event.preventDefault();
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId: event.currentTarget.dataset.id, objectApiName: 'Opportunity', actionName: 'view' }
        });
    }
}
