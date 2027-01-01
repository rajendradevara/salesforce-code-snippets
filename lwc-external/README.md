# Third-party web components in LWC

A standard web component, a signature pad, used inside a Lightning web component with `lwc:external`.

> Generally available in Winter '27. Lightning Web Security must be on.

![A delivery page with a signature drawn on the pad](images/demo.png)

Read the [LinkedIn post](https://www.linkedin.com/feed/update/urn:li:ugcPost:7544602192754860033) for the video.

## The snippets

### 1. Put the tag in your template

```html
<template lwc:if={ready}>
    <signature-pad
        lwc:external
        lwc:ref="pad"
        class="pad"
        label="Received by"
        pen={pen}
        onsigned={handleSigned}
    ></signature-pad>
</template>
```

Full file: [deliverySignOff.html](force-app/main/default/lwc/deliverySignOff/deliverySignOff.html)

### 2. Load the library before you render the tag

```js
async connectedCallback() {
    try {
        await loadScript(this, SIGNATURE_PAD);
        // Render the tag only once it is registered, so it receives its properties.
        this.ready = true;
    } catch {
        this.error = 'The signature pad did not load. Refresh the page and try again.';
    }
}
```

### 3. Listen for an event with a hyphen in its name

```js
renderedCallback() {
    // A template can't listen for an event name with a hyphen, so listen from JavaScript.
    // Adding the same listener again does nothing.
    this.refs.pad?.addEventListener('pad-cleared', this.handleCleared);
}
```

Full file: [deliverySignOff.js](force-app/main/default/lwc/deliverySignOff/deliverySignOff.js)

## What went wrong, and why

Seen in a Developer Edition org on Winter '27, on 31 December 2026:

| What I did | What happened | What works |
| --- | --- | --- |
| Rendered the tag before the library loaded | `pen` arrived as the attribute text `[object Object]`, and the pad kept its default pen | Load first, then render |
| Styled `signature-pad { }` in the component's CSS | Deploy failed: `No MODULE named markup://signature:pad found` | Style a class |
| Left out `lwc:external` | The same deploy error | Add `lwc:external` |
| Wrote `onpad-cleared={...}` in the template | Deploy failed: `LWC1056: Invalid event type` | `addEventListener` |

If the property changes later, after the library has loaded, it does arrive as an object.

## Try it in your org

You need the [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli) and a Developer Edition, scratch or sandbox org on Winter '27. From this folder:

```bash
sf org login web --alias my-org
sf project deploy start --source-dir force-app --target-org my-org
sf org assign permset --name Delivery_Sign_Off --target-org my-org
```

Then open **Delivery Sign-Off** from the App Launcher.

## Limits

- I wrote the pad for this example, so there is no outside licence to check. A real library needs that check, and a security review.
- `loadScript` does not load ES modules. Use a build in IIFE or UMD format.
- Salesforce doesn't support third-party components, and says Experience Builder sites can't use them while Lightning Web Security is on.
- The demo saves nothing. A real one would store the signature as a file.
- There are no Jest tests.

## Source

[LWC Developer Guide: Use Third-Party Web Components in LWC](https://developer.salesforce.com/docs/platform/lwc/guide/create-use-third-party-components.html)
