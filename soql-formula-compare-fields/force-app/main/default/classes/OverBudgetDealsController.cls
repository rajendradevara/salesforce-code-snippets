/** Finds open deals priced above the customer's budget by comparing two fields in SOQL. */
public with sharing class OverBudgetDealsController {
    public class Deal {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String accountName;
        @AuraEnabled public Decimal amount;
        @AuraEnabled public Decimal budget;
        @AuraEnabled public Decimal gap;

        private Deal(Opportunity record) {
            id = record.Id;
            name = record.Name;
            accountName = record.Account?.Name;
            amount = record.Amount;
            budget = record.Customer_Budget__c;
            // Same arithmetic as FORMULA(), which counts a blank field as zero.
            gap = (amount ?? 0) - (budget ?? 0);
        }
    }

    /** One fixed condition the page can run to show what FORMULA() accepts. */
    public class Example {
        @AuraEnabled public String key;
        @AuraEnabled public String condition;

        private Example(String key, String condition) {
            this.key = key;
            this.condition = condition;
        }
    }

    /** What Salesforce answered: a row count, or its own error text. */
    public class ExampleResult {
        @AuraEnabled public Integer rowCount;
        @AuraEnabled public String error;
    }

    private static final List<Example> EXAMPLES = new List<Example>{
        new Example('fields', 'FORMULA(\'Amount - Customer_Budget__c\') > 0'),
        new Example('multiply', 'FORMULA(\'Amount * Customer_Budget__c\') > 0'),
        new Example('number', 'FORMULA(\'Amount - 50\') > 0'),
        new Example('function', 'FORMULA(\'CloseDate - TODAY()\') > 0'),
        new Example('variable', 'FORMULA(\'Amount - Customer_Budget__c\') > :gap')
    };

    private class LargestGapFirst implements Comparator<Deal> {
        public Integer compare(Deal a, Deal b) {
            if (a.gap == b.gap) {
                return a.name.compareTo(b.name);
            }
            return a.gap > b.gap ? -1 : 1;
        }
    }

    /**
     * FORMULA() cannot be used in ORDER BY here, so rows are sorted by gap in Apex.
     * With more than 200 matches, the 200 largest deals by amount are considered.
     */
    @AuraEnabled(cacheable=true)
    public static List<Deal> getDeals(Boolean skipNoBudget) {
        // Checked first: without access, FORMULA() WITH USER_MODE fails with an internal error that
        // Apex cannot catch (seen in the Winter '27 Beta). USER_MODE still enforces record access.
        if (!canReadDeals()) {
            throw noAccess();
        }
        List<Opportunity> records;
        try {
            records = skipNoBudget == false ? includingNoBudget() : withBudgetOnly();
        } catch (QueryException e) {
            // Access was already checked, so do not blame it for a different failure.
            throw handled('Could not load these deals.');
        }
        List<Deal> deals = new List<Deal>();
        for (Opportunity record : records) {
            deals.add(new Deal(record));
        }
        deals.sort(new LargestGapFirst());
        return deals;
    }

    @AuraEnabled(cacheable=true)
    public static List<Example> getExamples() {
        return EXAMPLES;
    }

    /**
     * Runs one example in the org. Takes only a key, never SOQL text, so the browser cannot change the query.
     * Not cacheable, so every click is a real run.
     */
    @AuraEnabled
    public static ExampleResult runExample(String key) {
        if (!canReadDeals()) {
            throw noAccess();
        }
        String condition;
        for (Example example : EXAMPLES) {
            if (example.key == key) {
                condition = example.condition;
            }
        }
        if (condition == null) {
            throw handled('Unknown example.');
        }
        ExampleResult result = new ExampleResult();
        try {
            result.rowCount = Database.queryWithBinds(
                    'SELECT Id FROM Opportunity WHERE IsClosed = FALSE AND ' + condition +
                    ' AND Customer_Budget__c != NULL LIMIT 200',
                    new Map<String, Object>{ 'gap' => 0 },
                    AccessLevel.USER_MODE
                )
                .size();
        } catch (QueryException e) {
            result.error = e.getMessage();
        }
        return result;
    }

    private static Boolean canReadDeals() {
        return Schema.SObjectType.Opportunity.isAccessible()
            && Schema.SObjectType.Account.isAccessible()
            && Schema.SObjectType.Opportunity.fields.AccountId.isAccessible()
            && Schema.SObjectType.Opportunity.fields.Amount.isAccessible()
            && Schema.SObjectType.Opportunity.fields.Customer_Budget__c.isAccessible();
    }

    private static AuraHandledException noAccess() {
        return handled('You do not have access to these deals.');
    }

    private static AuraHandledException handled(String message) {
        AuraHandledException e = new AuraHandledException(message);
        e.setMessage(message);
        return e;
    }

    private static List<Opportunity> withBudgetOnly() {
        return [
            SELECT Id, Name, Account.Name, Amount, Customer_Budget__c
            FROM Opportunity
            WHERE IsClosed = FALSE
                AND FORMULA('Amount - Customer_Budget__c') > 0
                AND Customer_Budget__c != NULL
            WITH USER_MODE
            ORDER BY Amount DESC
            LIMIT 200
        ];
    }

    private static List<Opportunity> includingNoBudget() {
        return [
            SELECT Id, Name, Account.Name, Amount, Customer_Budget__c
            FROM Opportunity
            WHERE IsClosed = FALSE
                AND FORMULA('Amount - Customer_Budget__c') > 0
            WITH USER_MODE
            ORDER BY Amount DESC
            LIMIT 200
        ];
    }
}
