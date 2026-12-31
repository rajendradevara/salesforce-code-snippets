# Bigger Apex heap limits

The same JSON import, run under the old Apex heap limit and the new one, with every number measured in the org.

> Generally available in Winter '27. Synchronous Apex goes from 6 MB to 10 MB, and asynchronous Apex from 12 MB to 25 MB.

![The demo page: the import stopped under the old limit and finished under the new one](images/price-import.png)

Read the [LinkedIn post](https://www.linkedin.com/feed/update/urn:li:ugcPost:7544309847127773184) for the video.

## The snippets

### 1. See how much heap your code really needs

```apex
result.limitBytes = Limits.getLimitHeapSize();
result.textBytes = Limits.getHeapSize();

Integer cpuBefore = Limits.getCpuTime();
List<Row> rows = (List<Row>) JSON.deserialize(body, List<Row>.class);
result.cpuMs = Limits.getCpuTime() - cpuBefore;
result.peakBytes = Limits.getHeapSize();
```

Full file: [PriceImport.cls](force-app/main/default/classes/PriceImport.cls)

### 2. Record a heap error you can't catch

A `System.LimitException` skips your `catch` block. A finalizer runs separately, with its own limits, so it can save what went wrong.

```apex
public void execute(FinalizerContext context) {
    if (context.getResult() == ParentJobResult.SUCCESS) {
        return;
    }
    update as user new Price_Import_Run__c(
        Id = runId,
        Status__c = 'Stopped',
        Message__c = context.getException().getMessage().substringBefore('\n').left(255)
    );
}
```

Full file: [PriceImportJob.cls](force-app/main/default/classes/PriceImportJob.cls)

### 3. Keep records out of the heap with a query loop

```apex
for (List<Account> chunk : [SELECT Id, Description FROM Account WITH USER_MODE]) {
    // up to 200 records in memory at a time
}
```

## What was measured

In a Developer Edition org on API version 68.0, on 31 December 2026:

| Test | Old limit | New limit |
| --- | --- | --- |
| 40,000 rows, synchronous | Stopped: `Apex heap size too large` | Finished, 7.9 MB of 10 MB |
| 65,000 rows, Queueable | Stopped at 12 MB, recorded by the finalizer | Finished, 12.9 MB of 25 MB |
| 52,000 rows, synchronous | Not run | Stopped at 10 MB |

- **The file counts twice.** 40,000 rows were 3.9 MB of JSON. With the parsed rows beside it, heap was 7.9 MB.
- **CPU time grows faster than the rows.** Parsing 40,000 rows took 2.1 to 2.9 seconds in different runs. 65,000 rows took 7.0 to 7.9. Synchronous code gets 10 seconds in total.
- **A query loop needs less.** 600 records with about 8,400 characters of text each took 5.1 MB in one list, and 1.7 MB at most in a loop. This was one run of each, with temporary records.

## Try it in your org

You need the [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli) and a Developer Edition, scratch or sandbox org on Winter '27. From this folder:

```bash
sf org login web --alias my-org
sf project deploy start --source-dir force-app --target-org my-org
sf org assign permset --name Price_Import --target-org my-org
```

Then open **Price List Import** from the App Launcher.

To see the old limit, go to **Setup > Apex Settings** and turn on **Enforce the Summer '26 Apex heap limit**. Turn it off again afterwards. Salesforce says Spring '27 applies the new limits whatever the setting says.

Run the tests, and clear your demo runs:

```bash
sf apex run test --class-names PriceImportTest --wait 10 --result-format human --target-org my-org
sf apex run --file scripts/seed.apex --target-org my-org
```

The five tests pass under both limits, because none of them expects an exact number.

## Limits

- Don't load everything because you can. The bigger limit helps when a file really has to be read in one piece.
- The price list is invented and built in memory. A real import would read a file or a callout response, and that response has size limits of its own.
- The page has no Jest tests.

## Source

[Trailhead: Handle Larger Datasets with Increased Apex Heap Limits](https://trailhead.salesforce.com/content/learn/modules/platform-developer-certification-maintenance-winter-27/maintain-your-platform-developer-certification-for-winter-27)
