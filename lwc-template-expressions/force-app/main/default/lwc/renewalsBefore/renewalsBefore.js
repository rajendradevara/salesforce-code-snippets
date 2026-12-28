import { LightningElement, api } from 'lwc';

export default class RenewalsBefore extends LightningElement {
    @api deals = [];
    @api soonOnly = false;

    get rows() {
        return this.deals
            .filter((deal) => !this.soonOnly || deal.closingSoon)
            .map((deal) => ({
                ...deal,
                style: deal.closingSoon ? 'deal soon' : 'deal',
                accountName: deal.account?.Name ?? 'No account yet',
                label: `${deal.stage} · ${deal.probability}% likely`,
                price: deal.amount?.toLocaleString('en-US', { style: 'currency', currency: 'USD' }) ?? 'No amount',
                atRisk: deal.closingSoon && deal.probability < 50
            }));
    }

    get atRiskCount() {
        return this.rows.filter((row) => row.atRisk).length;
    }
}
