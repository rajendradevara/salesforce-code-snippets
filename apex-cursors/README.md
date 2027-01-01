# Apex cursors

The same background job written with `OFFSET` and with an Apex cursor, run on 1,200 records. One of them silently skips half.

> Generally available since Spring '26, in API version 66.0 and later.

![Each square is a record. OFFSET left half of them unchecked](images/demo.png)

Read the [LinkedIn post](https://www.linkedin.com/feed/update/urn:li:ugcPost:7544602709463797761) for the video.

## The snippets

### 1. Open the cursor once, in the constructor

```apex
public StockCheckJob(Integer chunkSize) {
    this.chunkSize = chunkSize;
    cursor = Database.getCursor(
        'SELECT Id FROM Stock_Item__c WHERE Checked__c = false ORDER BY Name',
        AccessLevel.USER_MODE
    );
}
```

The cursor is an instance variable, so it is saved with the job. Creating a new one in every job would use up the daily limits.

### 2. Fetch the next piece in each job

```apex
Integer size = Math.min(chunkSize, cursor.getNumRecords() - position);
if (size <= 0) {
    return false;
}
jobNumber++;
List<Stock_Item__c> items = (List<Stock_Item__c>) cursor.fetch(position, size);
```

### 3. Start the next job while there is more

```apex
public void execute(QueueableContext context) {
    if (checkNextChunk()) {
        System.enqueueJob(this);
    }
}
```

Full file: [StockCheckJob.cls](force-app/main/default/classes/StockCheckJob.cls)

## Why OFFSET skipped records

[StockCheckOffsetJob.cls](force-app/main/default/classes/StockCheckOffsetJob.cls) queries `WHERE Checked__c = false` with `LIMIT 300 OFFSET :position`. The first job checks records 1 to 300, so they leave the result. The second job skips 300 of the records that are left, and those are never checked.

Querying again without `OFFSET` would also avoid this bug, and Batch Apex keeps a fixed list too. A cursor lets you do it in a Queueable, and move to any position.

## What I saw

In a Developer Edition org on Winter '27, on 31 December 2026:

| Case | Result |
| --- | --- |
| 1,200 records, `OFFSET`, 300 at a time | 600 checked, 600 missed, no error |
| 1,200 records, cursor, 300 at a time | 1,200 checked, in 4 jobs |
| A record stops matching the query after the cursor opens | It stays in the cursor |
| 5 records deleted, then `Cursor.fetch(0, 20)` | 15 records |
| 5 records deleted, then `PaginationCursor.fetchPage(0, 20)` | 20 records |
| `fetch` past the last row | `InvalidParameterValueException: Fetch beyond bound detected` |
| `fetch` with a size of 3,000 | `InvalidParameterValueException: Fetch size cannot exceed 2000` |
| `OFFSET 2001` | `QueryException: Maximum SOQL offset allowed for apiName Stock_Item__c is 2000` |

## Limits to know

In my org, `Limits` and the REST limits resource reported these:

| Limit | Value |
| --- | --- |
| Rows in cursors, per transaction | 50,000,000 |
| `fetch` calls, per transaction | 100 |
| Cursors created, per day | 10,000 |
| Rows in new cursors, per day | 100,000,000 |
| Pagination cursors created, per day | 200,000 |

Each `fetch` counts as a SOQL query, and its rows count as query rows. Salesforce says a cursor lasts 48 hours.

## Try it in your org

You need the [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli) and a Developer Edition, scratch or sandbox org. From this folder:

```bash
sf org login web --alias my-org
sf project deploy start --source-dir force-app --target-org my-org
sf org assign permset --name Stock_Check --target-org my-org
sf apex run --file scripts/seed.apex --target-org my-org
sf apex run test --class-names StockCheckTest --wait 10 --result-format human --target-org my-org
```

Then open **Stock Check** from the App Launcher. The seed script adds 1,200 invented records, about half of a Developer Edition org's data storage, so delete them when you're done.

## Limits of this example

- It has no retry. Salesforce says a `System.TransientCursorException` can be retried.
- If one job fails, the chain stops. A finalizer could restart it.
- There are no Jest tests.

## Source

[Apex Developer Guide: Apex Cursors](https://developer.salesforce.com/docs/platform/apex-dev/references/apex-dev/apex-cursors.html)
