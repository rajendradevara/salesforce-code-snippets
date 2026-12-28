// Safe to run twice: replaces only the deals this script created, found by their Next Step text.
// To remove the sample data, run only the delete line below and then delete the two accounts.
String tag = 'Sample: lwc-template-expressions';
delete [SELECT Id FROM Opportunity WHERE NextStep = :tag AND CreatedById = :UserInfo.getUserId()];

Map<String, String> websites = new Map<String, String>{
    'Harbor Lane Cafe' => 'https://harborlane.example.com',
    'Quiet Pine Clinics' => 'https://quietpine.example.com'
};
Map<String, Id> accounts = new Map<String, Id>();
for (Account a : [SELECT Id, Name FROM Account WHERE Website IN :websites.values() AND CreatedById = :UserInfo.getUserId()]) {
    accounts.put(a.Name, a.Id);
}
List<Account> missing = new List<Account>();
for (String name : websites.keySet()) {
    if (!accounts.containsKey(name)) missing.add(new Account(Name = name, Website = websites.get(name)));
}
insert missing;
for (Account a : missing) accounts.put(a.Name, a.Id);

List<Opportunity> deals = new List<Opportunity>{
    new Opportunity(Name = 'Support plan', AccountId = accounts.get('Harbor Lane Cafe'), Amount = 18500, CloseDate = Date.today().addDays(9), Probability = 40),
    new Opportunity(Name = 'Booking licences', AccountId = accounts.get('Quiet Pine Clinics'), Amount = 64000, CloseDate = Date.today().addDays(21), Probability = 80),
    new Opportunity(Name = 'Loyalty app', Amount = 7200, CloseDate = Date.today().addDays(27), Probability = 20),
    new Opportunity(Name = 'Records storage', AccountId = accounts.get('Quiet Pine Clinics'), Amount = 31000, CloseDate = Date.today().addDays(75), Probability = 30)
};
for (Opportunity o : deals) {
    o.Type = 'Renewal';
    o.StageName = 'Prospecting';
    o.NextStep = tag;
}
insert deals;
