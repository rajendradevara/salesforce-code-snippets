import { LightningElement } from 'lwc';
import importNow from '@salesforce/apex/PriceImportController.importNow';
import importInBackground from '@salesforce/apex/PriceImportController.importInBackground';
import getRun from '@salesforce/apex/PriceImportController.getRun';

const NOW_ROWS = 40000;
const BACKGROUND_ROWS = 65000;
const POLL_MS = 1500;
const MAX_POLLS = 80;

const megabytes = (bytes) => `${(bytes / 1000000).toFixed(1)} MB`;
const wait = (ms) => new Promise((resolve) => {
    // eslint-disable-next-line @lwc/lwc/no-async-operation
    setTimeout(resolve, ms);
});

export default class PriceImport extends LightningElement {
    runs = [];
    busy = false;

    get noRuns() {
        return this.runs.length === 0;
    }

    importNow() {
        return this.start('Import now', NOW_ROWS, () => importNow({ rowCount: NOW_ROWS }));
    }

    importInBackground() {
        return this.start('In the background', BACKGROUND_ROWS, async () => {
            const runId = await importInBackground({ rowCount: BACKGROUND_ROWS });
            for (let poll = 0; poll < MAX_POLLS; poll++) {
                // eslint-disable-next-line no-await-in-loop
                await wait(POLL_MS);
                // eslint-disable-next-line no-await-in-loop
                const run = await getRun({ runId });
                if (run.Status__c === 'Stopped') {
                    throw new Error(run.Message__c);
                }
                if (run.Status__c === 'Finished') {
                    return { limitBytes: run.Heap_Limit__c, peakBytes: run.Peak_Heap__c, cpuMs: run.CPU_Milliseconds__c };
                }
            }
            throw new Error('The import is still running. Check again later.');
        });
    }

    async start(name, rows, work) {
        this.busy = true;
        const id = this.runs.length + 1;
        this.runs = [{ id, title: `${name}: ${rows.toLocaleString('en-US')} prices`, detail: 'Working…', style: 'width:0', card: 'run' }, ...this.runs];
        try {
            const { limitBytes, peakBytes, cpuMs } = await work();
            this.finish(id, {
                card: 'run good',
                style: `width:${Math.min(100, (peakBytes / limitBytes) * 100)}%`,
                detail: `Finished. Used ${megabytes(peakBytes)} of ${megabytes(limitBytes)}, ${(cpuMs / 1000).toFixed(1)} s of CPU to parse`
            });
        } catch (error) {
            this.finish(id, { card: 'run bad', style: 'width:100%', detail: `Stopped. ${error.body?.message ?? error.message}` });
        } finally {
            this.busy = false;
        }
    }

    finish(id, change) {
        this.runs = this.runs.map((run) => (run.id === id ? { ...run, ...change } : run));
    }
}
