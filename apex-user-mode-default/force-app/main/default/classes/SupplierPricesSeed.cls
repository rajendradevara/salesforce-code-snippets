/** Resets the invented demo prices. A class does it because anonymous Apex refuses "as system". */
public with sharing class SupplierPricesSeed {
    public static void reset() {
        delete as system [SELECT Id FROM Supplier_Price__c WITH SYSTEM_MODE];
        insert as system new List<Supplier_Price__c>{
            new Supplier_Price__c(Name = 'Desk lamp', Price__c = 40, Our_Cost__c = 24),
            new Supplier_Price__c(Name = 'Floor lamp', Price__c = 120, Our_Cost__c = 78),
            new Supplier_Price__c(Name = 'Wall light', Price__c = 60, Our_Cost__c = 30)
        };
    }
}
