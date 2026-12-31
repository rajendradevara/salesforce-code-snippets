import { LightningElement } from 'lwc';
import start from '@salesforce/apex/StockCheckController.start';
import getProgress from '@salesforce/apex/StockCheckController.getProgress';

const POLL_MS = 1200;
const MAX_POLLS = 100;
const count = (value) => value.toLocaleString('en-US');

export default class StockCheck extends LightningElement {
    jobs = [];
    busy = false;
    message = 'Loading…';

    get cells() {
        return this.jobs.map((job, id) => ({ id, style: `cell job${Math.min(job, 4)}` }));
    }

    async connectedCallback() {
        try {
            const { jobs } = await getProgress();
            this.jobs = jobs;
            this.message = `${count(jobs.length)} items`;
        } catch (error) {
            this.fail(error);
        }
    }

    async handleStart(event) {
        const useCursor = event.target.value === 'cursor';
        this.busy = true;
        this.message = 'Starting…';
        this.jobs = this.jobs.map(() => 0);
        try {
            await start({ useCursor });
            for (let poll = 0; poll < MAX_POLLS; poll++) {
                // eslint-disable-next-line no-await-in-loop
                const { jobs, running } = await getProgress();
                this.jobs = jobs;
                const checked = jobs.filter((job) => job > 0).length;
                const missed = jobs.length - checked;
                if (!running) {
                    this.message = `Finished. Checked ${count(checked)} of ${count(jobs.length)}` + (missed ? `, missed ${count(missed)}` : '');
                    return;
                }
                this.message = `Checking… ${count(checked)} of ${count(jobs.length)}`;
                // eslint-disable-next-line no-await-in-loop, @lwc/lwc/no-async-operation
                await new Promise((resolve) => setTimeout(resolve, POLL_MS));
            }
            this.message = 'Still running. Refresh the page later.';
        } catch (error) {
            this.fail(error);
        } finally {
            this.busy = false;
        }
    }

    fail(error) {
        this.message = error.body?.message ?? 'Something went wrong. Try again.';
    }
}
