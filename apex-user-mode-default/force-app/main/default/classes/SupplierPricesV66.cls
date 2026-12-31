/** The same code as its twin. Only the API version is different: 66.0. */
public class SupplierPricesV66 {
    public static List<Supplier_Price__c> load() {
        return [SELECT Name, Price__c, Our_Cost__c FROM Supplier_Price__c ORDER BY Name];
    }

    public static Integer count() {
        return [SELECT COUNT() FROM Supplier_Price__c];
    }

    public static void save(List<Supplier_Price__c> prices) {
        insert prices;
    }
}
