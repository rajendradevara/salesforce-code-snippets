/** Open renewal deals for the before and after components. Both get exactly the same data. */
public with sharing class RenewalDealsController {
    private static final Integer SOON_DAYS = 30;

    public class Deal {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String stage;
        @AuraEnabled public Account account;
        @AuraEnabled public Decimal amount;
        @AuraEnabled public Decimal probability;
        // Worked out here because a template expression cannot use new Date().
        @AuraEnabled public Integer daysLeft;
        @AuraEnabled public Boolean closingSoon;

        private Deal(Opportunity record) {
            id = record.Id;
            name = record.Name;
            stage = record.StageName;
            account = record.Account;
            amount = record.Amount;
            probability = record.Probability;
            daysLeft = Date.today().daysBetween(record.CloseDate);
            closingSoon = daysLeft <= SOON_DAYS;
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<Deal> getDeals() {
        List<Deal> deals = new List<Deal>();
        try {
            for (Opportunity record : [
                SELECT Id, Name, StageName, Account.Name, Amount, Probability, CloseDate
                FROM Opportunity
                WHERE Type = 'Renewal' AND IsClosed = FALSE AND CloseDate >= TODAY
                WITH USER_MODE
                ORDER BY CloseDate, Name
                LIMIT 50
            ]) {
                deals.add(new Deal(record));
            }
        } catch (QueryException e) {
            // Do not send field or object names to the browser.
            AuraHandledException shown = new AuraHandledException('Could not load the deals. Check your access.');
            shown.setMessage('Could not load the deals. Check your access.');
            throw shown;
        }
        return deals;
    }
}
