/**
 * Runs the import in the background and saves the outcome on a Price_Import_Run__c record.
 * A heap error can't be caught, so the finalizer, which runs separately with its own limits, records the failure.
 */
public with sharing class PriceImportJob implements Queueable, Finalizer {
    private final Id runId;
    private final Integer rowCount;

    public PriceImportJob(Id runId, Integer rowCount) {
        this.runId = runId;
        this.rowCount = rowCount;
    }

    public void execute(QueueableContext context) {
        System.attachFinalizer(this);
        PriceImport.Result result = PriceImport.run(rowCount);
        update as user new Price_Import_Run__c(
            Id = runId,
            Status__c = 'Finished',
            Heap_Limit__c = result.limitBytes,
            Peak_Heap__c = result.peakBytes,
            CPU_Milliseconds__c = result.cpuMs
        );
    }

    public void execute(FinalizerContext context) {
        if (context.getResult() == ParentJobResult.SUCCESS) {
            return;
        }
        update as user new Price_Import_Run__c(
            Id = runId,
            Status__c = 'Stopped',
            Message__c = context.getException().getMessage().substringBefore('\n').left(255)
        );
    }
}
