# LWC template expressions: before and after

The same list of renewals, written twice. One component prepares its rows in JavaScript getters. The other does it in the template.

> Generally available in Winter '27. Each component needs `apiVersion` 66.0 or later in its `.js-meta.xml` file.

![The demo page showing the same four deals on both sides](images/deals-to-renew.png)

Read the [LinkedIn post](https://www.linkedin.com/feed/update/urn:li:ugcPost:7543170249735434240) for the video.

## The snippets

### 1. Before: a getter prepares every row

```js
get rows() {
    return this.deals
        .filter((deal) => !this.soonOnly || deal.closingSoon)
        .map((deal) => ({
            ...deal,
            style: deal.closingSoon ? 'deal soon' : 'deal',
            accountName: deal.account?.Name ?? 'No account yet',
            // and three more
        }));
}
```

Full file: [renewalsBefore.js](force-app/main/default/lwc/renewalsBefore/renewalsBefore.js)

### 2. After: the template does it

```html
<template for:each="{deals.filter((deal) => !soonOnly || deal.closingSoon)}" for:item="deal">
    <li key={deal.id} class="{deal.closingSoon ? 'deal soon' : 'deal'}">
        <span class="account">{deal.account?.Name ?? 'No account yet'}</span>
        <span class="label">{`${deal.stage} · ${deal.probability}% likely`}</span>
        <span lwc:if="{deal.closingSoon && deal.probability < 50}" class="risk">Call first</span>
    </li>
</template>
```

Full file: [renewalsAfter.html](force-app/main/default/lwc/renewalsAfter/renewalsAfter.html)

The JavaScript went from 20 non-blank lines to 5. Both templates have 15.

### 3. Know what the deploy rejects

| Written like this | What Salesforce answered | Write this |
| --- | --- | --- |
| `class={a ? 'x' : 'y'}` | LWC1058, unexpected-character-in-attribute-name | `class="{a ? 'x' : 'y'}"` |
| `{a < b}` in text | LWC1058, invalid-first-character-of-tag-name | `{b > a}` |
| `{new Date().getFullYear()}` | LWC1196, object instantiation is disallowed | Work it out in Apex or JavaScript |
| `{this.format(a)}` | LWC1196, use of `this` is disallowed | `{format(a)}` |
| Any of this on `apiVersion` 65.0 | LWC1210, must be increased to at least 66 | 66.0 or later |

`<` is fine inside a quoted attribute, as in the `lwc:if` above.

## Try it in your org

You need the [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli) and a Developer Edition, scratch or sandbox org on Winter '27 or later. From this folder:

```bash
sf org login web --alias my-org
sf project deploy start --source-dir force-app --target-org my-org
sf org assign permset --name Renewal_Deals --target-org my-org
sf apex run --file scripts/seed.apex --target-org my-org
```

Then open **Deals to Renew** from the App Launcher. You should see four deals on each side, and three with the switch on. The page lists open opportunities with the type `Renewal`, so your own renewals show up too.

Run the tests:

```bash
sf apex run test --class-names RenewalDealsControllerTest --wait 10 --result-format human --target-org my-org
```

## What was tested

In a Developer Edition org on API version 68.0:

- Both sides showed the same text, classes, colours and sizes, with the switch on and off.
- Three Apex tests pass. They cover the order, the 30-day edge, a missing account, deals that should be left out, an empty list, and a user without access.
- A method called from the template can use `this` in its own body. If you pass the method by name, as in `items.map(format)`, `this` is lost.
- An expression runs again when a field gets a new value, or when an object marked `@track` changes inside. Changing a value inside a plain object does not refresh the page.
- `renewalsAfter` also passes a check-only deploy on `apiVersion` 66.0. There are no Jest tests.

## Limits

- Amounts are always shown as US dollars. In a real page, use `lightning-formatted-number` or the user's locale and currency.
- The page reads up to 50 renewals and leaves out any with a close date in the past.
- Keep a getter for logic that is long, or that you use in more than one place.
