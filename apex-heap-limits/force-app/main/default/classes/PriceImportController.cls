public with sharing class PriceImportController {
    @TestVisible
    private static final Integer MAX_ROWS = 100000;

    @AuraEnabled
    public static PriceImport.Result importNow(Integer rowCount) {
        checkRows(rowCount);
        return PriceImport.run(rowCount);
    }

    /** Starts the background import and returns the record that will hold its outcome. */
    @AuraEnabled
    public static Id importInBackground(Integer rowCount) {
        checkRows(rowCount);
        Price_Import_Run__c run = new Price_Import_Run__c(Row_Count__c = rowCount, Status__c = 'Running');
        insert as user run;
        System.enqueueJob(new PriceImportJob(run.Id, rowCount));
        return run.Id;
    }

    @AuraEnabled
    public static Price_Import_Run__c getRun(Id runId) {
        List<Price_Import_Run__c> runs = [
            SELECT Row_Count__c, Status__c, Message__c, Heap_Limit__c, Peak_Heap__c, CPU_Milliseconds__c
            FROM Price_Import_Run__c
            WHERE Id = :runId
            WITH USER_MODE
        ];
        if (runs.isEmpty()) {
            throw new AuraHandledException('That import could not be found.');
        }
        return runs[0];
    }

    private static void checkRows(Integer rowCount) {
        if (rowCount == null || rowCount < 1 || rowCount > MAX_ROWS) {
            AuraHandledException problem = new AuraHandledException('');
            problem.setMessage('Choose between 1 and ' + MAX_ROWS + ' rows.');
            throw problem;
        }
    }
}
