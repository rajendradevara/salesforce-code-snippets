/*
 * <signature-pad> is a standard web component with no framework and no dependencies.
 * It knows nothing about LWC or Salesforce, and stands in for any library you load as a script.
 *
 *   label  attribute  the text under the line
 *   pen    property   { color, width }
 *   signed        event  detail.strokes, after each stroke
 *   pad-cleared   event  after clear()
 */
(() => {
    if (customElements.get('signature-pad')) {
        return;
    }

    class SignaturePad extends HTMLElement {
        static observedAttributes = ['label'];

        #pen = { color: '#747474', width: 2 };
        #strokes = 0;
        #drawing = false;
        #canvas = document.createElement('canvas');
        #label = document.createElement('p');

        constructor() {
            super();
            const style = document.createElement('style');
            style.textContent = `
                :host { display: block; position: relative; height: 220px; background: #fff; border: 1px solid #747474; }
                canvas { width: 100%; height: 100%; display: block; touch-action: none; cursor: crosshair; }
                p { position: absolute; left: 24px; right: 24px; bottom: 10px; margin: 0; padding-top: 6px;
                    border-top: 1px solid #aeaeae; color: #5c5c5c; pointer-events: none; }`;
            this.#canvas.setAttribute('role', 'img');
            this.attachShadow({ mode: 'open' }).append(style, this.#canvas, this.#label);
            this.#canvas.addEventListener('pointerdown', (event) => this.#start(event));
            this.#canvas.addEventListener('pointermove', (event) => this.#draw(event));
            this.#canvas.addEventListener('pointerup', () => this.#stop());
            this.#canvas.addEventListener('pointercancel', () => this.#stop());
        }

        attributeChangedCallback(name, before, value) {
            this.#label.textContent = value;
            this.#canvas.setAttribute('aria-label', value);
        }

        get pen() {
            return this.#pen;
        }

        set pen(value) {
            this.#pen = { ...this.#pen, ...value };
        }

        get strokes() {
            return this.#strokes;
        }

        clear() {
            this.#canvas.getContext('2d').clearRect(0, 0, this.#canvas.width, this.#canvas.height);
            this.#strokes = 0;
            this.dispatchEvent(new CustomEvent('pad-cleared'));
        }

        #start(event) {
            if (!this.#strokes) {
                // Sizing a canvas also clears it, so do it only on an empty pad.
                this.#canvas.width = this.#canvas.clientWidth;
                this.#canvas.height = this.#canvas.clientHeight;
            }
            this.#drawing = true;
            const context = this.#canvas.getContext('2d');
            context.strokeStyle = this.#pen.color;
            context.lineWidth = this.#pen.width;
            context.lineCap = 'round';
            context.lineJoin = 'round';
            context.beginPath();
            context.moveTo(event.offsetX, event.offsetY);
        }

        #draw(event) {
            if (this.#drawing) {
                const context = this.#canvas.getContext('2d');
                context.lineTo(event.offsetX, event.offsetY);
                context.stroke();
            }
        }

        #stop() {
            if (this.#drawing) {
                this.#drawing = false;
                this.#strokes += 1;
                this.dispatchEvent(new CustomEvent('signed', { detail: { strokes: this.#strokes } }));
            }
        }
    }

    customElements.define('signature-pad', SignaturePad);
})();
