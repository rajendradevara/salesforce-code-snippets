// Safe to run twice: replaces only the deals this script created. Its accounts are kept and reused.
Map<String, String> websites = new Map<String, String>{
    'Copper Finch Logistics' => 'https://copperfinch.example.com',
    'Maple and Tide Hotels' => 'https://mapleandtide.example.com',
    'Juniper Lane Bakery' => 'https://juniperlane.example.com',
    'Brightwater Dental Group' => 'https://brightwaterdental.example.com'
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

Date closing = Date.today().addDays(30);
List<Opportunity> deals = new List<Opportunity>{
    // Over budget
    new Opportunity(Name = 'Route planning rollout', AccountId = accounts.get('Copper Finch Logistics'), Amount = 84000, Customer_Budget__c = 60000),
    new Opportunity(Name = 'Guest app upgrade', AccountId = accounts.get('Maple and Tide Hotels'), Amount = 45000, Customer_Budget__c = 38000),
    new Opportunity(Name = 'Oven sensors', AccountId = accounts.get('Juniper Lane Bakery'), Amount = 12250, Customer_Budget__c = 12000),
    // Under budget
    new Opportunity(Name = 'Booking portal', AccountId = accounts.get('Brightwater Dental Group'), Amount = 30000, Customer_Budget__c = 35000),
    new Opportunity(Name = 'Driver training', AccountId = accounts.get('Copper Finch Logistics'), Amount = 9500, Customer_Budget__c = 15000),
    // Exactly on budget
    new Opportunity(Name = 'Lobby displays', AccountId = accounts.get('Maple and Tide Hotels'), Amount = 20000, Customer_Budget__c = 20000),
    // No budget entered
    new Opportunity(Name = 'Loyalty program', AccountId = accounts.get('Juniper Lane Bakery'), Amount = 27000),
    new Opportunity(Name = 'Imaging upgrade', AccountId = accounts.get('Brightwater Dental Group'), Amount = 52000)
};
Set<String> names = new Set<String>();
for (Opportunity o : deals) {
    names.add(o.Name);
    o.StageName = 'Prospecting';
    o.CloseDate = closing;
}
delete [SELECT Id FROM Opportunity WHERE Name IN :names AND AccountId IN :accounts.values() AND CreatedById = :UserInfo.getUserId()];
insert deals;
