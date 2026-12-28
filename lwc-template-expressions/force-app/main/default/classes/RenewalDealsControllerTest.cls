@IsTest
private class RenewalDealsControllerTest {
    private static Opportunity deal(String name, Integer days, String type, Id accountId) {
        String open = [SELECT ApiName FROM OpportunityStage WHERE IsActive = TRUE AND IsClosed = FALSE LIMIT 1].ApiName;
        return new Opportunity(
            Name = name,
            StageName = open,
            CloseDate = Date.today().addDays(days),
            Type = type,
            Amount = 1000,
            Probability = 40,
            AccountId = accountId
        );
    }

    @IsTest
    static void returnsOpenRenewalsSoonestFirst() {
        Account customer = new Account(Name = 'Renewal Test Customer');
        insert customer;
        String won = [SELECT ApiName FROM OpportunityStage WHERE IsActive = TRUE AND IsWon = TRUE LIMIT 1].ApiName;
        Opportunity closed = deal('Closed', 5, 'Renewal', customer.Id);
        closed.StageName = won;
        insert new List<Opportunity>{
            deal('Later', 31, 'Renewal', customer.Id),
            deal('Edge of soon', 30, 'Renewal', null),
            deal('Today', 0, 'Renewal', customer.Id),
            deal('Past date', -1, 'Renewal', customer.Id),
            deal('Not a renewal', 5, null, customer.Id),
            closed
        };

        Test.startTest();
        List<RenewalDealsController.Deal> deals = RenewalDealsController.getDeals();
        Test.stopTest();

        Assert.areEqual(3, deals.size());
        Assert.areEqual('Today', deals[0].name);
        Assert.areEqual(0, deals[0].daysLeft);
        Assert.areEqual('Renewal Test Customer', deals[0].account.Name);
        Assert.areEqual(1000, deals[0].amount);
        Assert.areEqual(40, deals[0].probability);
        Assert.areEqual('Edge of soon', deals[1].name);
        Assert.isTrue(deals[1].closingSoon, '30 days left counts as soon');
        Assert.isNull(deals[1].account, 'The page has to cope with a missing account');
        Assert.areEqual('Later', deals[2].name);
        Assert.isFalse(deals[2].closingSoon, '31 days left does not');
    }

    @IsTest
    static void returnsAnEmptyListWhenThereIsNothingToRenew() {
        Assert.areEqual(0, RenewalDealsController.getDeals().size());
    }

    @IsTest
    static void givesAPlainMessageToAUserWithoutAccess() {
        Profile minimum = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1];
        String unique = 'renewals' + Crypto.getRandomLong() + '@example.com';
        User outsider = new User(
            ProfileId = minimum.Id,
            LastName = 'Outsider',
            Alias = 'outsider',
            Email = 'outsider@example.com',
            Username = unique,
            TimeZoneSidKey = 'GMT',
            LocaleSidKey = 'en_US',
            LanguageLocaleKey = 'en_US',
            EmailEncodingKey = 'UTF-8'
        );
        System.runAs(outsider) {
            try {
                RenewalDealsController.getDeals();
                Assert.fail('Expected an error');
            } catch (AuraHandledException e) {
                Assert.areEqual('Could not load the deals. Check your access.', e.getMessage());
            }
        }
    }
}
