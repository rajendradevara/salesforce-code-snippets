# Apex multiline strings and templates

The same order message built with `String.format` and with a multiline string and `template()`, plus what happens when a value is missing or contains a quote.

> Available since Summer '26, in all API versions.

![The demo page: template() stops and names the missing key](images/demo.png)

Read the [LinkedIn post](https://www.linkedin.com/feed/update/urn:li:ugcPost:7544602450175926272) for the video.

## The snippets

### 1. Before: quotes, plus signs and numbered gaps

```apex
public static String withFormat(List<Object> values) {
    return String.format(
        'Hi {0},\n' +
        '\n' +
        'Your order {1} is on its way.\n' +
        'Expect it on {2}.\n' +
        '\n' +
        'Harbor Street Lamps',
        values
    );
}
```

### 2. After: the text as it reads, with named gaps

```apex
public static String withTemplate(Map<String, Object> values) {
    return '''
        Hi ${customer},

        Your order ${orderNumber} is on its way.
        Expect it on ${dueDate}.

        Harbor Street Lamps'''.template(values);
}
```

### 3. JSON: escape the value yourself

```apex
public static String safeJson(String customer) {
    return '''
        {
          "customer": ${customer},
          "status": "Shipped"
        }'''.template(new Map<String, Object>{ 'customer' => JSON.serialize(customer) });
}
```

`JSON.serialize` adds the quotes, so there are none around `${customer}`.

Full file: [OrderMessage.cls](force-app/main/default/classes/OrderMessage.cls)

## What I saw

In a Developer Edition org on Winter '27, on 31 December 2026:

| Case | Result |
| --- | --- |
| A value is missing, `String.format` | No error. The text says `{2}` |
| A key is missing, `template()` | `System.StringException: No value found for key dueDate` |
| A key is there with a null value | The text says `null` |
| `${NAME}` when the key is `name` | Error. Keys are case-sensitive |
| `${ name }` with spaces | Error. The spaces count as part of the key |
| `${account.Name}` | Error. Only plain keys work |
| A `Date` value | `2027-01-08 00:00:00` |
| Text starting on the same line as the opening `'''` | Doesn't compile. Start on a new line |
| Indented lines | The indentation they share is removed |

Calling `template()` 20,000 times took 120 ms of CPU, `String.format` 78 ms and `+` 30 ms, in one run. For normal use the difference doesn't matter.

## Don't build queries this way

`template()` is not a sanitizer. With `WHERE Name = '${name}'` and the value `x' OR Name != '`, the query returned all 10 accounts in my test org. Use a bind variable instead:

```apex
List<Account> accounts = [SELECT Id FROM Account WHERE Name = :name WITH USER_MODE];
```

## Try it in your org

You need the [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli) and a Developer Edition, scratch or sandbox org. From this folder:

```bash
sf org login web --alias my-org
sf project deploy start --source-dir force-app --target-org my-org
sf org assign permset --name Order_Message --target-org my-org
sf apex run test --class-names OrderMessageTest --wait 10 --result-format human --target-org my-org
```

Then open **Order Message** from the App Launcher.

## Limits

- The page only builds sample text. It sends nothing and saves nothing.
- If the whole JSON body is dynamic, `JSON.serialize` on a map or class is still simpler.
- There are no Jest tests.

## Source

[Summer '26 release notes: Write Cleaner Code by Using Multiline Strings](https://help.salesforce.com/s/articleView?id=release-notes.rn_apex_multiline_string.htm&release=262&type=5)
