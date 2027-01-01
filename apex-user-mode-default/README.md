# User mode by default in Apex

Two identical classes, one on API version 66.0 and one on 67.0, run by a user who is not allowed to see one field.

> From API version 67.0 (Summer '26), Apex database operations run in user mode by default, and a class with no sharing keyword is `with sharing`. Classes on earlier versions keep the old behavior.

![The same query fails on API version 67.0](images/demo.png)

Read the [LinkedIn post](https://www.linkedin.com/feed/update/urn:li:ugcPost:7544602571508842496) for the video.

## The snippets

### 1. The code that behaves differently

```apex
public class SupplierPricesV67 {
    public static List<Supplier_Price__c> load() {
        return [SELECT Name, Price__c, Our_Cost__c FROM Supplier_Price__c ORDER BY Name];
    }
}
```

[SupplierPricesV66.cls](force-app/main/default/classes/SupplierPricesV66.cls) and [SupplierPricesV67.cls](force-app/main/default/classes/SupplierPricesV67.cls) have the same methods. Only the version in the `-meta.xml` file differs.

### 2. Fix: ask only for what the user may see

```apex
return [SELECT Name, Price__c FROM Supplier_Price__c ORDER BY Name];
```

### 3. Fix: say so when the code needs a hidden field

```apex
for (Supplier_Price__c item : [SELECT Price__c, Our_Cost__c FROM Supplier_Price__c WITH SYSTEM_MODE]) {
    price += item.Price__c;
    cost += item.Our_Cost__c;
}
return price == 0 ? 0 : ((price - cost) / price * 100).setScale(0);
```

Return the answer, not the hidden values. Full file: [SupplierPricesFixed.cls](force-app/main/default/classes/SupplierPricesFixed.cls)

## What I saw

In a Developer Edition org on Winter '27, on 31 December 2026:

| Case | API 66.0 | API 67.0 |
| --- | --- | --- |
| Query a field the user can't see | Returns it | `QueryException: No such column 'Our_Cost__c' on entity 'Supplier_Price__c'` |
| Insert with a field the user can't see | Works | `DmlException: Operation failed due to fields being inaccessible` |
| Insert with no create access on the object | Works | `TypeException`, not `DmlException` |
| Count someone else's private records, called from a `without sharing` class | 2 | 0 |
| `WITH SECURITY_ENFORCED` | Compiles | Doesn't compile. Use `WITH USER_MODE` |

Two more things to know:

- **A helper with no sharing keyword follows its caller on 66.0.** Called from a `with sharing` class, my 66.0 class also counted 0. So upgrading a caller that has no keyword can change the older classes it calls.
- **Your tests and scripts are affected.** On 68.0, my test needed `insert as system` to create data with the hidden field. Anonymous Apex refuses `as system`, so a small class resets the demo data.

## Try it in your org

You need the [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli) and a Developer Edition, scratch or sandbox org. From this folder:

```bash
sf org login web --alias my-org
sf project deploy start --source-dir force-app --target-org my-org
sf org assign permset --name Supplier_Prices --target-org my-org
sf apex run --file scripts/seed.apex --target-org my-org
sf apex run test --class-names SupplierPricesTest --wait 10 --result-format human --target-org my-org
```

Then open **Supplier Prices** from the App Launcher. The permission set leaves out **Our Cost** on purpose, so even an administrator can't see it.

## Limits

- Don't use the demo page with real data. Its 66.0 button shows the hidden field, because that is the point.
- A trigger also runs its database operations in user mode on 67.0. I didn't test triggers here.
- There are no Jest tests.

## Source

[Summer '26 release notes: Apex](https://help.salesforce.com/s/articleView?id=release-notes.rn_apex.htm&release=262&type=5)
