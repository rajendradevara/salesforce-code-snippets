# Compare two fields in SOQL with FORMULA()

Find every open deal priced above the customer's budget with one query and no helper formula field.

> **Beta.** `FORMULA()` in a WHERE clause needs Winter '27 (API version 68.0). It works in Developer Edition, scratch and sandbox orgs, not in production.

![The demo page listing three deals priced above the customer's budget](images/over-budget-deals.png)

Read the [LinkedIn post](https://www.linkedin.com/feed/update/urn:li:ugcPost:7541831795210711041) for the video.

## The snippets

### 1. Compare two fields

```sql
SELECT Name, Amount, Customer_Budget__c
FROM Opportunity
WHERE IsClosed = FALSE
    AND FORMULA('Amount - Customer_Budget__c') > 0
```

File: [1-compare-two-fields.soql](snippets/1-compare-two-fields.soql)

### 2. Skip blank budgets

A blank field counts as zero, so the first query also returns deals with an amount and no budget. Add one condition to leave them out:

```sql
    AND Customer_Budget__c != NULL
```

File: [2-skip-blank-budgets.soql](snippets/2-skip-blank-budgets.soql)

### 3. Check access first

For a user with no access to Opportunity, the query failed in my org with an internal error that Apex could not catch. Check access before you run it:

```java
Boolean canRead = Schema.SObjectType.Opportunity.isAccessible()
    && Schema.SObjectType.Opportunity.fields.Amount.isAccessible()
    && Schema.SObjectType.Opportunity.fields.Customer_Budget__c.isAccessible();
```

File: [3-check-access-first.apex](snippets/3-check-access-first.apex)

### 4. Know what it rejects

| Condition | Result on Winter '27 |
| --- | --- |
| `FORMULA('Amount - Customer_Budget__c') > 0` | Works |
| `FORMULA('Amount * Customer_Budget__c') > 0` | Rejected: only `+` and `-` are allowed |
| `FORMULA('Amount - 50') > 0` | Rejected: a fixed number is not a field |
| `FORMULA('CloseDate - TODAY()') > 0` | Rejected: a function is not a field |
| `FORMULA('Amount - Customer_Budget__c') > :gap` | Rejected: no Apex variables yet |

File: [4-what-formula-rejects.apex](snippets/4-what-formula-rejects.apex) runs all five and prints what Salesforce answers.

## Try it in your org

You need the [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli) and a Developer Edition, scratch or sandbox org on Winter '27 or later. From this folder:

```bash
sf org login web --alias my-org
sf project deploy start --source-dir force-app --target-org my-org
sf org assign permset --name Over_Budget_Deals --target-org my-org
sf apex run --file scripts/seed.apex --target-org my-org
sf data query --file snippets/2-skip-blank-budgets.soql --target-org my-org
sf apex run --file snippets/4-what-formula-rejects.apex --target-org my-org
```

Assign the permission set before the seed script and the tests, because it grants access to the new field. With only the sample deals, the query returns three rows. Then open **Over-Budget Deals** from the App Launcher to see the page.

Run the tests:

```bash
sf apex run test --class-names OverBudgetDealsControllerTest --wait 10 --result-format human --target-org my-org
```

## What is in the demo

- [OverBudgetDealsController](force-app/main/default/classes/OverBudgetDealsController.cls) checks access, runs the query in user mode and sorts deals by the largest gap.
- [OverBudgetDealsControllerTest](force-app/main/default/classes/OverBudgetDealsControllerTest.cls) covers over, equal, under, blank and closed deals, the rejected conditions, and a user without access.
- [overBudgetDeals](force-app/main/default/lwc/overBudgetDeals) is the Lightning web component for the page.
- The rest is the `Customer_Budget__c` field, the tab and a permission set that grants read access.

## Limits

- The page reads the 200 largest matching deals by amount, then sorts them by gap. With more matches than that, a smaller deal with a large gap can be missed.
- It assumes one currency.
- People who enter budgets also need edit access to Customer Budget, which the permission set does not give.
