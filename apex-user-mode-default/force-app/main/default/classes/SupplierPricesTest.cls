@IsTest
private class SupplierPricesTest {
    @TestSetup
    static void setup() {
        // This class is on API version 68.0, so even test data needs "as system" for the hidden field.
        insert as system new List<Supplier_Price__c>{
            new Supplier_Price__c(Name = 'Desk lamp', Price__c = 40, Our_Cost__c = 25),
            new Supplier_Price__c(Name = 'Floor lamp', Price__c = 60, Our_Cost__c = 40)
        };
    }

    private static User clerk() {
        String unique = Crypto.getRandomInteger() + '@example.com';
        User clerk = new User(
            LastName = 'Clerk', Alias = 'clerk', Email = unique, Username = unique,
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User'].Id,
            TimeZoneSidKey = 'GMT', LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US'
        );
        insert as system clerk;
        insert as system new PermissionSetAssignment(
            AssigneeId = clerk.Id,
            PermissionSetId = [SELECT Id FROM PermissionSet WHERE Name = 'Supplier_Prices'].Id
        );
        return clerk;
    }

    @IsTest
    static void version66ReturnsAFieldTheUserCannotSee() {
        System.runAs(clerk()) {
            // The clerk owns this record, so only the field is hidden.
            insert as system new Supplier_Price__c(Name = 'Clerk lamp', Price__c = 30, Our_Cost__c = 21);
            SupplierPricesController.Result result = SupplierPricesController.load('66');
            Assert.isNull(result.error);
            Assert.areEqual(21, result.rows[0].cost);
        }
    }

    @IsTest
    static void version67RefusesTheSameQuery() {
        System.runAs(clerk()) {
            SupplierPricesController.Result result = SupplierPricesController.load('67');
            Assert.isTrue(result.error.contains('Our_Cost__c'), result.error);
            Assert.areEqual(0, result.rows.size());
        }
    }

    // On 66.0, a class with no sharing keyword follows its caller. On 67.0, it is "with sharing" by itself.
    private without sharing class OldCaller {
        Integer count66() { return SupplierPricesV66.count(); }
        Integer count67() { return SupplierPricesV67.count(); }
    }

    private with sharing class NewCaller {
        Integer count66() { return SupplierPricesV66.count(); }
    }

    @IsTest
    static void version67AlsoAppliesSharing() {
        // The clerk owns none of the records, and the object is private.
        System.runAs(clerk()) {
            Assert.areEqual(2, new OldCaller().count66());
            Assert.areEqual(0, new OldCaller().count67());
            Assert.areEqual(0, new NewCaller().count66());
        }
    }

    @IsTest
    static void version67RefusesTheSameInsert() {
        List<Supplier_Price__c> prices = new List<Supplier_Price__c>{ new Supplier_Price__c(Name = 'Bulb', Price__c = 5, Our_Cost__c = 2) };
        System.runAs(clerk()) {
            SupplierPricesV66.save(prices.deepClone());
            String problem;
            try {
                SupplierPricesV67.save(prices);
            } catch (Exception error) {
                problem = error.getTypeName() + ': ' + error.getMessage();
            }
            Assert.isNotNull(problem, 'Expected an error.');
            // It is not a DmlException, so "catch (DmlException e)" would miss it.
            Assert.isFalse(problem.startsWith('System.DmlException'), problem);
        }
    }

    @IsTest
    static void theFixedVersionWorksForEveryone() {
        SupplierPricesController.Result result = SupplierPricesController.load('fixed');
        Assert.isNull(result.error);
        Assert.areEqual(2, result.rows.size());
        Assert.isNull(result.rows[0].cost);
        Assert.areEqual(35, result.margin);
    }
}
