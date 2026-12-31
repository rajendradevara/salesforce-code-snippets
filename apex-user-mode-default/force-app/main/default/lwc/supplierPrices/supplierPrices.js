import { LightningElement } from 'lwc';
import load from '@salesforce/apex/SupplierPricesController.load';

const money = (value) => value.toLocaleString('en-US', { style: 'currency', currency: 'USD' });

export default class SupplierPrices extends LightningElement {
    shown;
    versions = [
        { value: '66', label: 'API version 66.0' },
        { value: '67', label: 'API version 67.0' },
        { value: 'fixed', label: '67.0, fixed' }
    ];

    async handleLoad(event) {
        const { value, label } = event.target;
        try {
            const { rows, error, margin } = await load({ version: value });
            this.shown = {
                label,
                error,
                margin,
                rows: rows.map(({ name, price, cost }) => ({
                    name,
                    price: money(price),
                    cost: cost === undefined ? 'Not loaded' : money(cost),
                    style: cost === undefined ? 'safe' : 'leak'
                }))
            };
        } catch (error) {
            this.shown = { label, error: error.body?.message ?? 'Something went wrong. Try again.' };
        }
    }
}
