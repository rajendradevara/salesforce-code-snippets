@IsTest
private class StockCheckTest {
    @TestSetup
    static void setup() {
        List<Stock_Item__c> items = new List<Stock_Item__c>();
        for (Integer i = 1; i <= 12; i++) {
            items.add(new Stock_Item__c(Name = 'Item ' + String.valueOf(i).leftPad(2, '0')));
        }
        insert as system items;
    }

    private static Integer unchecked() {
        return [SELECT COUNT() FROM Stock_Item__c WHERE Checked__c = false WITH SYSTEM_MODE];
    }

    @IsTest
    static void theCursorChecksEveryItem() {
        StockCheckJob job = new StockCheckJob(3);
        Integer chunks = 1;
        while (job.checkNextChunk()) {
            chunks++;
        }
        Assert.areEqual(4, chunks);
        Assert.areEqual(0, unchecked());
    }

    @IsTest
    static void offsetSkipsHalfOfThem() {
        StockCheckOffsetJob job = new StockCheckOffsetJob(3);
        while (job.checkNextChunk()) {
            continue;
        }
        Assert.areEqual(6, unchecked());
    }

    @IsTest
    static void aRecordThatNoLongerMatchesStaysInTheCursor() {
        Database.Cursor cursor = Database.getCursor('SELECT Id FROM Stock_Item__c WHERE Checked__c = false', AccessLevel.USER_MODE);
        update as system new Stock_Item__c(Id = cursor.fetch(0, 1)[0].Id, Checked__c = true);
        Assert.areEqual(12, cursor.getNumRecords());
        Assert.areEqual(12, cursor.fetch(0, 12).size());
    }

    @IsTest
    static void deletedRowsLeaveAShortChunkButAFullPage() {
        String query = 'SELECT Id FROM Stock_Item__c ORDER BY Name';
        Database.Cursor cursor = Database.getCursor(query, AccessLevel.USER_MODE);
        Database.PaginationCursor pages = Database.getPaginationCursor(query, AccessLevel.USER_MODE);
        delete as system cursor.fetch(0, 2);
        Assert.areEqual(3, cursor.fetch(0, 5).size());
        Assert.areEqual(5, pages.fetchPage(0, 5).getRecords().size());
    }

    @IsTest
    static void thePageStartsAJobAndReadsProgress() {
        Test.startTest();
        StockCheckController.start(true);
        Assert.isTrue(StockCheckController.getProgress().running);
        Test.stopTest();
        StockCheckController.Progress progress = StockCheckController.getProgress();
        Assert.isFalse(progress.running);
        Assert.areEqual(12, progress.jobs.size());
        Assert.areEqual(0, unchecked());
    }
}
