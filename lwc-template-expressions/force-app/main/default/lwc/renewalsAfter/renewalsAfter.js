import { LightningElement, api } from 'lwc';

export default class RenewalsAfter extends LightningElement {
    @api deals = [];
    @api soonOnly = false;
}
