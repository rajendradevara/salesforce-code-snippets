import { LightningElement } from 'lwc';
import { loadScript } from 'lightning/platformResourceLoader';
import SIGNATURE_PAD from '@salesforce/resourceUrl/signaturePad';

export default class DeliverySignOff extends LightningElement {
    pen = { color: '#0b5cab', width: 4 };
    strokes = 0;
    ready = false;
    error;
    status = 'Waiting for a signature';

    get unsigned() {
        return this.strokes === 0;
    }

    async connectedCallback() {
        try {
            await loadScript(this, SIGNATURE_PAD);
            // Render the tag only once it is registered, so it receives its properties.
            this.ready = true;
        } catch {
            this.error = 'The signature pad did not load. Refresh the page and try again.';
        }
    }

    renderedCallback() {
        // A template can't listen for an event name with a hyphen, so listen from JavaScript.
        // Adding the same listener again does nothing.
        this.refs.pad?.addEventListener('pad-cleared', this.handleCleared);
    }

    handleSigned(event) {
        this.strokes = event.detail.strokes;
        this.status = `Signed, ${this.strokes} ${this.strokes === 1 ? 'stroke' : 'strokes'}`;
    }

    handleClear() {
        this.refs.pad.clear();
    }

    handleCleared = () => {
        this.strokes = 0;
        this.status = 'Waiting for a signature';
    };

    handleConfirm() {
        this.status = 'Delivery confirmed';
    }
}
