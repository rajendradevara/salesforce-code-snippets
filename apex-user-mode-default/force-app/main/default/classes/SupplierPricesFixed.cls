/** Two ways to be ready for API version 67.0. */
public with sharing class SupplierPricesFixed {
    // Best: ask only for what the user is allowed to see.
    public static List<Supplier_Price__c> load() {
        return [SELECT Name, Price__c FROM Supplier_Price__c ORDER BY Name];
    }

    // When the code really needs the hidden field, say so, and return only the answer.
    public static Decimal averageMargin() {
        Decimal price = 0;
        Decimal cost = 0;
        for (Supplier_Price__c item : [SELECT Price__c, Our_Cost__c FROM Supplier_Price__c WITH SYSTEM_MODE]) {
            price += item.Price__c;
            cost += item.Our_Cost__c;
        }
        return price == 0 ? 0 : ((price - cost) / price * 100).setScale(0);
    }
}
