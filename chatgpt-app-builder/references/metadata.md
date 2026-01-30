# OpenAI Widget Metadata Reference

Complete reference for `_meta` fields recognized by ChatGPT when rendering MCP tool responses.

## Overview

When an MCP tool returns structured content, the `_meta` object controls how ChatGPT displays the result. These fields are set during tool registration and included in every tool response.

## Essential Fields

### `openai/outputTemplate`

**Type**: `string`  
**Required for widgets**: Yes

The URI pointing to the widget resource. ChatGPT fetches this URI to get the widget HTML.

```typescript
_meta: {
  'openai/outputTemplate': 'ui://widgets.yourapp.com/flight-carousel.html'
}
```

**URI Patterns**:
- Development: `ui://localhost:3001/widget-name.html`
- Production: `ui://widgets.yourapp.com/widget-name.html`

The `ui://` scheme is an OpenAI convention that maps to HTTPS fetching.

---

### `openai/widgetAccessible`

**Type**: `boolean`  
**Default**: `false`

Whether the widget should be accessible (ARIA-compliant).

```typescript
_meta: {
  'openai/widgetAccessible': true
}
```

---

### `openai/resultCanProduceWidget`

**Type**: `boolean`  
**Default**: `false`

Indicates that this tool can return a widget. Should be `true` for all widget-producing tools.

```typescript
_meta: {
  'openai/resultCanProduceWidget': true
}
```

---

## CSP (Content Security Policy) Fields

These fields are **required** when your widget needs to make external requests (API calls, load images, etc.).

### `openai/widgetDomain`

**Type**: `string`

The domain where your widget is hosted.

```typescript
_meta: {
  'openai/widgetDomain': 'https://widgets.yourapp.com'
}
```

---

### `openai/widgetCSP`

**Type**: `object`

Content Security Policy configuration. Controls what external resources the widget can access.

```typescript
_meta: {
  'openai/widgetCSP': {
    // Domains for fetch/XHR requests (APIs)
    connect_domains: [
      'https://api.yourapp.com',
      'https://analytics.yourapp.com'
    ],
    // Domains for static resources (images, scripts, fonts)
    resource_domains: [
      'https://cdn.yourapp.com',
      'https://images.yourapp.com'
    ]
  }
}
```

**Important**: Without proper CSP configuration, your widget cannot:
- Call your backend APIs
- Load images from your CDN
- Fetch external resources

---

## UX Fields

### `openai/toolInvocation/invoking`

**Type**: `string`

Message shown while the tool is executing (loading state).

```typescript
_meta: {
  'openai/toolInvocation/invoking': 'Searching for flights...'
}
```

---

### `openai/toolInvocation/invoked`

**Type**: `string`

Message shown after the tool completes.

```typescript
_meta: {
  'openai/toolInvocation/invoked': 'Found 12 flights'
}
```

**Tip**: Make this message dynamic based on results count.

---

### `openai/widgetDescription`

**Type**: `string`

Description of what the widget displays. Used for accessibility and context.

```typescript
_meta: {
  'openai/widgetDescription': 'Interactive flight search results carousel'
}
```

---

## Complete Example

```typescript
// Tool registration with all metadata
app.registerTool({
  name: 'search_flights',
  description: 'Search for flights between cities',
  widget: 'flight-carousel',
  handler: async (args) => {
    const flights = await flightAPI.search(args);
    return {
      flights,
      hasMore: flights.length > 10,
      destination: args.destination
    };
  }
});

// Widget registration with full metadata
app.registerWidget('flight-carousel', {
  title: 'Flight Search Results',
  description: 'Interactive carousel showing flight options',
  csp: {
    connectDomains: ['https://api.yourapp.com'],
    resourceDomains: ['https://cdn.yourapp.com', 'https://images.yourapp.com']
  }
});
```

This produces metadata:

```typescript
_meta: {
  'openai/outputTemplate': 'ui://widgets.yourapp.com/flight-carousel.html',
  'openai/widgetAccessible': true,
  'openai/resultCanProduceWidget': true,
  'openai/widgetDomain': 'https://widgets.yourapp.com',
  'openai/widgetCSP': {
    connect_domains: ['https://api.yourapp.com'],
    resource_domains: ['https://cdn.yourapp.com', 'https://images.yourapp.com']
  },
  'openai/toolInvocation/invoking': 'Running search_flights',
  'openai/toolInvocation/invoked': 'Finished search_flights',
  'openai/widgetDescription': 'Interactive carousel showing flight options'
}
```

---

## Summary Table

| Field | Type | Required | Purpose |
|-------|------|----------|---------|
| `openai/outputTemplate` | string | Yes (for widgets) | Widget resource URI |
| `openai/widgetAccessible` | boolean | No | Accessibility flag |
| `openai/resultCanProduceWidget` | boolean | No | Widget capability flag |
| `openai/widgetDomain` | string | For external requests | Widget host domain |
| `openai/widgetCSP` | object | For external requests | CSP configuration |
| `openai/toolInvocation/invoking` | string | No | Loading message |
| `openai/toolInvocation/invoked` | string | No | Completion message |
| `openai/widgetDescription` | string | No | Widget description |

---

## Debugging Tips

1. **Widget not loading?** Check `openai/outputTemplate` URI is correct
2. **API calls failing?** Add your API domain to `openai/widgetCSP.connect_domains`
3. **Images not loading?** Add your CDN to `openai/widgetCSP.resource_domains`
4. **Console errors about CSP?** ChatGPT sandbox is blocking the request - update CSP fields
