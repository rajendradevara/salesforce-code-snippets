public with sharing class SupplierPricesController {
    public class Row {
        @AuraEnabled public String name;
        @AuraEnabled public Decimal price;
        @AuraEnabled public Decimal cost;
    }

    public class Result {
        @AuraEnabled public List<Row> rows = new List<Row>();
        @AuraEnabled public String error;
        @AuraEnabled public Decimal margin;
    }

    /** V66 shows the hidden cost on purpose, so you can see what the old default allowed. */
    @AuraEnabled
    public static Result load(String version) {
        Result result = new Result();
        try {
            List<Supplier_Price__c> prices;
            switch on version {
                when '66' { prices = SupplierPricesV66.load(); }
                when '67' { prices = SupplierPricesV67.load(); }
                when else {
                    prices = SupplierPricesFixed.load();
                    result.margin = SupplierPricesFixed.averageMargin();
                }
            }
            for (Supplier_Price__c price : prices) {
                Row row = new Row();
                row.name = price.Name;
                row.price = price.Price__c;
                row.cost = price.isSet('Our_Cost__c') ? price.Our_Cost__c : null;
                result.rows.add(row);
            }
        } catch (QueryException error) {
            result.error = error.getMessage();
        }
        return result;
    }
}
