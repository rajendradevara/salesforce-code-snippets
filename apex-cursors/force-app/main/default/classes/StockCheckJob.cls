/** Checks every unchecked item, one chunk per job. The cursor is created once and travels with the job. */
public with sharing class StockCheckJob implements Queueable {
    private final Database.Cursor cursor;
    private final Integer chunkSize;
    private Integer position = 0;
    private Integer jobNumber = 0;

    public StockCheckJob(Integer chunkSize) {
        this.chunkSize = chunkSize;
        cursor = Database.getCursor(
            'SELECT Id FROM Stock_Item__c WHERE Checked__c = false ORDER BY Name',
            AccessLevel.USER_MODE
        );
    }

    public void execute(QueueableContext context) {
        if (checkNextChunk()) {
            System.enqueueJob(this);
        }
    }

    /** Returns true while there is more to do. */
    @TestVisible
    private Boolean checkNextChunk() {
        Integer size = Math.min(chunkSize, cursor.getNumRecords() - position);
        if (size <= 0) {
            return false;
        }
        jobNumber++;
        List<Stock_Item__c> items = (List<Stock_Item__c>) cursor.fetch(position, size);
        for (Stock_Item__c item : items) {
            item.Checked__c = true;
            item.Checked_In_Job__c = jobNumber;
        }
        update as user items;
        position += size;
        return position < cursor.getNumRecords();
    }
}
