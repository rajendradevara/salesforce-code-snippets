import { LightningElement, wire } from 'lwc';
import getDeals from '@salesforce/apex/RenewalDealsController.getDeals';

export default class RenewalDeals extends LightningElement {
    soonOnly = false;

    @wire(getDeals)
    deals;

    handleToggle(event) {
        this.soonOnly = event.detail.checked;
    }
}
