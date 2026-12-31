public with sharing class StockCheckController {
    private static final Integer CHUNK_SIZE = 300;
    private static final Set<String> JOBS = new Set<String>{ 'StockCheckJob', 'StockCheckOffsetJob' };

    public class Progress {
        /** For each item in order, the job that checked it, or 0. */
        @AuraEnabled public List<Integer> jobs = new List<Integer>();
        @AuraEnabled public Boolean running;
    }

    @AuraEnabled
    public static void start(Boolean useCursor) {
        if (isRunning()) {
            throw new AuraHandledException('A stock check is already running.');
        }
        List<Stock_Item__c> items = [SELECT Id FROM Stock_Item__c WHERE Checked__c = true WITH USER_MODE];
        for (Stock_Item__c item : items) {
            item.Checked__c = false;
            item.Checked_In_Job__c = null;
        }
        update as user items;
        System.enqueueJob(useCursor == true ? (Queueable) new StockCheckJob(CHUNK_SIZE) : new StockCheckOffsetJob(CHUNK_SIZE));
    }

    @AuraEnabled
    public static Progress getProgress() {
        Progress progress = new Progress();
        // Ask this first, so a job that ends in between is not reported as finished too early.
        progress.running = isRunning();
        for (Stock_Item__c item : [SELECT Checked_In_Job__c FROM Stock_Item__c WITH USER_MODE ORDER BY Name LIMIT 2000]) {
            progress.jobs.add(item.Checked_In_Job__c == null ? 0 : item.Checked_In_Job__c.intValue());
        }
        return progress;
    }

    private static Boolean isRunning() {
        return [
            SELECT COUNT() FROM AsyncApexJob
            WHERE JobType = 'Queueable' AND ApexClass.Name IN :JOBS AND CreatedById = :UserInfo.getUserId()
                AND Status IN ('Holding', 'Queued', 'Preparing', 'Processing')
        ] > 0;
    }
}
