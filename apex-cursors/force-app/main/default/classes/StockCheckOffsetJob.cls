/** The same check with OFFSET. Don't copy this one: it skips rows, because each job changes what the next query finds. */
public with sharing class StockCheckOffsetJob implements Queueable {
    private final Integer chunkSize;
    private Integer position = 0;
    private Integer jobNumber = 0;

    public StockCheckOffsetJob(Integer chunkSize) {
        this.chunkSize = chunkSize;
    }

    public void execute(QueueableContext context) {
        if (checkNextChunk()) {
            System.enqueueJob(this);
        }
    }

    /** Returns true while there is more to do. */
    @TestVisible
    private Boolean checkNextChunk() {
        jobNumber++;
        List<Stock_Item__c> items = [
            SELECT Id FROM Stock_Item__c WHERE Checked__c = false
            ORDER BY Name LIMIT :chunkSize OFFSET :position
        ];
        for (Stock_Item__c item : items) {
            item.Checked__c = true;
            item.Checked_In_Job__c = jobNumber;
        }
        update as user items;
        position += chunkSize;
        return items.size() == chunkSize;
    }
}
