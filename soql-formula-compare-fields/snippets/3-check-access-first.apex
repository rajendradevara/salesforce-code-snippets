// For a user without access, FORMULA() WITH USER_MODE failed with an internal error that
// Apex could not catch (Winter '27 Beta). Check access before running the query.
Boolean canRead = Schema.SObjectType.Opportunity.isAccessible()
    && Schema.SObjectType.Opportunity.fields.Amount.isAccessible()
    && Schema.SObjectType.Opportunity.fields.Customer_Budget__c.isAccessible();

if (!canRead) {
    System.debug('You do not have access to these deals.');
} else {
    List<Opportunity> deals = [
        SELECT Name, Amount, Customer_Budget__c
        FROM Opportunity
        WHERE IsClosed = FALSE
            AND FORMULA('Amount - Customer_Budget__c') > 0
            AND Customer_Budget__c != NULL
        WITH USER_MODE
        LIMIT 200
    ];
    System.debug(deals.size() + ' deals over budget');
}
