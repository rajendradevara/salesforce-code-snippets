import { LightningElement } from 'lwc';
import build from '@salesforce/apex/OrderMessageController.build';

export default class OrderMessage extends LightningElement {
    customer = 'Ana Lee';
    forgetDate = false;
    result;
    kinds = [
        { value: 'format', label: 'String.format' },
        { value: 'template', label: 'template()' },
        { value: 'unsafeJson', label: 'JSON, not escaped' },
        { value: 'safeJson', label: 'JSON, escaped' }
    ];

    handleCustomer(event) {
        this.customer = event.detail.value;
    }

    handleForget(event) {
        this.forgetDate = event.detail.checked;
    }

    async handleBuild(event) {
        const { value, label } = event.target;
        try {
            const { ok, text, note } = await build({ kind: value, customer: this.customer, forgetDate: this.forgetDate });
            this.result = { label, text, note, style: ok ? 'result' : 'result bad' };
        } catch (error) {
            this.result = { label, note: error.body?.message ?? 'Something went wrong. Try again.', style: 'result bad' };
        }
    }
}
