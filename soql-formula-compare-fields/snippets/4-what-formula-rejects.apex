// Runs one accepted condition and four rejected ones, and prints what Salesforce answers.
List<String> conditions = new List<String>{
    'FORMULA(\'Amount - Customer_Budget__c\') > 0',
    'FORMULA(\'Amount * Customer_Budget__c\') > 0',
    'FORMULA(\'Amount - 50\') > 0',
    'FORMULA(\'CloseDate - TODAY()\') > 0',
    'FORMULA(\'Amount - Customer_Budget__c\') > :gap'
};
for (String condition : conditions) {
    try {
        Integer found = Database.queryWithBinds(
            'SELECT Id FROM Opportunity WHERE ' + condition + ' LIMIT 200',
            new Map<String, Object>{ 'gap' => 0 },
            AccessLevel.USER_MODE
        ).size();
        System.debug('WORKS: ' + condition + ' found ' + found);
    } catch (QueryException e) {
        System.debug('REJECTED: ' + condition + ' because ' + e.getMessage());
    }
}
