// 1,200 invented stock items, about 2.4 MB of data storage. Run again to reset.
delete [SELECT Id FROM Stock_Item__c];
List<Stock_Item__c> items = new List<Stock_Item__c>();
for (Integer i = 1; i <= 1200; i++) {
    items.add(new Stock_Item__c(Name = 'Item ' + String.valueOf(i).leftPad(4, '0')));
}
insert items;
