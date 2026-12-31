@IsTest
private class PriceImportTest {
    /** A user with only the permission set, to prove it grants enough. */
    private static User importer() {
        Profile profile = [SELECT Id FROM Profile WHERE UserType = 'Standard' AND Name = 'Minimum Access - Salesforce'];
        String unique = 'price' + System.now().getTime() + '@example.com';
        User person = new User(
            LastName = 'Importer', Alias = 'importer', Email = unique, Username = unique, ProfileId = profile.Id,
            TimeZoneSidKey = 'GMT', LocaleSidKey = 'en_US', LanguageLocaleKey = 'en_US', EmailEncodingKey = 'UTF-8'
        );
        insert person;
        PermissionSet access = [SELECT Id FROM PermissionSet WHERE Name = 'Price_Import' AND NamespacePrefix = NULL];
        insert new PermissionSetAssignment(AssigneeId = person.Id, PermissionSetId = access.Id);
        return person;
    }

    @IsTest
    static void importsEveryRowAndMeasuresHeap() {
        System.runAs(importer()) {
            PriceImport.Result result = PriceImportController.importNow(200);
            Assert.areEqual(200, result.rowCount);
            Assert.areEqual(Limits.getLimitHeapSize(), result.limitBytes, 'The limit must be read from the org');
            Assert.isTrue(result.peakBytes > result.textBytes, 'The parsed rows need heap as well as the text');
        }
    }

    @IsTest
    static void refusesUnreasonableSizes() {
        for (Integer rows : new List<Integer>{ null, 0, PriceImportController.MAX_ROWS + 1 }) {
            try {
                PriceImportController.importNow(rows);
                Assert.fail('Accepted ' + rows + ' rows');
            } catch (AuraHandledException error) {
                Assert.isTrue(error.getMessage().contains('Choose between 1'), error.getMessage());
            }
        }
    }

    @IsTest
    static void backgroundImportSavesTheResult() {
        System.runAs(importer()) {
            Test.startTest();
            Id runId = PriceImportController.importInBackground(200);
            Assert.areEqual('Running', PriceImportController.getRun(runId).Status__c);
            Test.stopTest();
            Price_Import_Run__c run = PriceImportController.getRun(runId);
            Assert.areEqual('Finished', run.Status__c);
            Assert.isTrue(run.Peak_Heap__c > 0 && run.Peak_Heap__c < run.Heap_Limit__c);
        }
    }

    @IsTest
    static void finalizerRecordsAFailure() {
        System.runAs(importer()) {
            Price_Import_Run__c run = new Price_Import_Run__c(Row_Count__c = 0, Status__c = 'Running');
            insert as user run;
            Test.startTest();
            System.enqueueJob(new PriceImportJob(run.Id, 0));
            try {
                Test.stopTest();
                Assert.fail('The job should have failed');
            } catch (IllegalArgumentException expected) {
                Assert.isTrue(expected.getMessage().contains('1 or more'));
            }
            run = PriceImportController.getRun(run.Id);
            Assert.areEqual('Stopped', run.Status__c);
            Assert.isTrue(run.Message__c.contains('1 or more'), run.Message__c);
        }
    }

    @IsTest
    static void unknownRunIsReported() {
        try {
            PriceImportController.getRun(null);
            Assert.fail('Expected an error');
        } catch (AuraHandledException expected) {
            Assert.isNotNull(expected);
        }
    }
}
