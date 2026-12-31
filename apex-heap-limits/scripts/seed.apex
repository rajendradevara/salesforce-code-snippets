// Clears the outcomes of your earlier demo runs. The import itself stores no price records.
delete [SELECT Id FROM Price_Import_Run__c WHERE OwnerId = :UserInfo.getUserId() LIMIT 1000];
