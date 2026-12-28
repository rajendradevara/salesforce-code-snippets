/** The running user needs the Over_Budget_Deals permission set, which grants the custom field. */
@IsTest
private class OverBudgetDealsControllerTest {
    @TestSetup
    static void createDeals() {
        Account customer = new Account(Name = 'Over Budget Test Customer');
        insert customer;
        String open = [SELECT ApiName FROM OpportunityStage WHERE IsActive = TRUE AND IsClosed = FALSE LIMIT 1].ApiName;
        String closed = [SELECT ApiName FROM OpportunityStage WHERE IsActive = TRUE AND IsClosed = TRUE LIMIT 1].ApiName;
        insert new List<Opportunity>{
            deal(customer, 'Slightly over', open, 1001, 1000),
            deal(customer, 'Far over', open, 9000, 1000),
            deal(customer, 'Equal', open, 1000, 1000),
            deal(customer, 'Under', open, 500, 1000),
            deal(customer, 'No budget', open, 5000, null),
            deal(customer, 'No amount', open, null, 1000),
            deal(customer, 'Closed and over', closed, 9000, 1000)
        };
    }

    private static Opportunity deal(Account customer, String name, String stage, Decimal amount, Decimal budget) {
        return new Opportunity(
            AccountId = customer.Id,
            Name = name,
            StageName = stage,
            CloseDate = Date.today().addDays(30),
            Amount = amount,
            Customer_Budget__c = budget
        );
    }

    private static List<String> namesOf(List<OverBudgetDealsController.Deal> deals) {
        List<String> names = new List<String>();
        for (OverBudgetDealsController.Deal deal : deals) {
            names.add(deal.name);
        }
        return names;
    }

    @IsTest
    static void returnsOnlyOpenDealsOverBudgetLargestGapFirst() {
        Test.startTest();
        List<OverBudgetDealsController.Deal> deals = OverBudgetDealsController.getDeals(true);
        Test.stopTest();

        Assert.areEqual(new List<String>{ 'Far over', 'Slightly over' }, namesOf(deals));
        Assert.areEqual(8000, deals[0].gap);
        Assert.areEqual(1, deals[1].gap);
        Assert.areEqual('Over Budget Test Customer', deals[0].accountName);
    }

    @IsTest
    static void countsABlankBudgetAsZeroWhenTheCheckIsOff() {
        Test.startTest();
        List<OverBudgetDealsController.Deal> deals = OverBudgetDealsController.getDeals(false);
        Test.stopTest();

        Assert.areEqual(new List<String>{ 'Far over', 'No budget', 'Slightly over' }, namesOf(deals));
        Assert.isNull(deals[1].budget, 'The page needs to tell a blank budget from a zero one');
        Assert.areEqual(5000, deals[1].gap);
    }

    @IsTest
    static void skipsBlankBudgetsWhenTheSettingIsMissing() {
        Assert.areEqual(2, OverBudgetDealsController.getDeals(null).size());
    }

    @IsTest
    static void runsTheAcceptedExample() {
        OverBudgetDealsController.ExampleResult result = OverBudgetDealsController.runExample('fields');

        Assert.areEqual(2, result.rowCount);
        Assert.isNull(result.error);
    }

    @IsTest
    static void returnsTheSalesforceErrorForEachRejectedExample() {
        Integer rejected = 0;
        for (OverBudgetDealsController.Example example : OverBudgetDealsController.getExamples()) {
            if (example.key == 'fields') {
                continue;
            }
            OverBudgetDealsController.ExampleResult result = OverBudgetDealsController.runExample(example.key);
            Assert.isNull(result.rowCount, example.condition);
            Assert.isTrue(String.isNotBlank(result.error), example.condition);
            Assert.isTrue(result.error.contains('FORMULA') || result.error.contains('formula'), result.error);
            rejected++;
        }
        Assert.areEqual(4, rejected);
    }

    @IsTest
    static void refusesUnknownExamples() {
        for (String key : new List<String>{ null, '', 'other', 'FORMULA(\'Amount - Customer_Budget__c\') > 0' }) {
            try {
                OverBudgetDealsController.runExample(key);
                Assert.fail('Only known keys should run');
            } catch (AuraHandledException e) {
                Assert.areEqual('Unknown example.', e.getMessage());
            }
        }
    }

    @IsTest
    static void refusesAUserWithoutAccess() {
        System.runAs(outsider()) {
            try {
                OverBudgetDealsController.getDeals(true);
                Assert.fail('A user without access should get an error');
            } catch (AuraHandledException e) {
                Assert.areEqual('You do not have access to these deals.', e.getMessage());
            }
        }
    }

    @IsTest
    static void refusesToRunAnExampleWithoutAccess() {
        System.runAs(outsider()) {
            try {
                OverBudgetDealsController.runExample('fields');
                Assert.fail('A user without access should get an error');
            } catch (AuraHandledException e) {
                Assert.areEqual('You do not have access to these deals.', e.getMessage());
            }
        }
    }

    private static User outsider() {
        return new User(
            Alias = 'outsider',
            Email = 'outsider@example.com',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LastName = 'Outsider',
            LocaleSidKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce'].Id,
            TimeZoneSidKey = 'GMT',
            Username = 'outsider.' + UserInfo.getOrganizationId() + '@example.com'
        );
    }
}
