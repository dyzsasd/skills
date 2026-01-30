# ChatGPT App Architecture

## Overview

A ChatGPT App is an MCP (Model Context Protocol) server that exposes **tools** to ChatGPT and optionally returns **rich UI widgets** instead of plain text.

```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│   ChatGPT UI    │────▶│   MCP Server    │────▶│   Your Backend  │
│   (OpenAI)      │◀────│   (Your App)    │◀────│   (APIs, DBs)   │
└─────────────────┘     └─────────────────┘     └─────────────────┘
        │                       │
        │                       ▼
        │              ┌─────────────────┐
        │◀─────────────│   React Widget  │
                       │   (via SSE)     │
                       └─────────────────┘
```

## Key Concepts

### 1. MCP Protocol

The Model Context Protocol defines three core capabilities:

| Capability | Description |
|------------|-------------|
| **List Tools** | Advertise what your app can do |
| **Call Tools** | Execute an action and return data |
| **Resources** | Serve HTML/widgets that ChatGPT renders inline |

### 2. SSE Transport

ChatGPT connects to your server via Server-Sent Events (SSE):

- `GET /mcp` - Establishes the SSE stream
- `POST /mcp/messages?sessionId=...` - Sends tool calls

### 3. Widget Rendering

When a tool returns data with `_meta["openai/outputTemplate"]`, ChatGPT:
1. Fetches the widget HTML from your server
2. Renders it inline in the conversation
3. Passes tool output to the widget via `window.openai.toolOutput`

## Widget URI Patterns

### Development (Local)
```
ui://localhost:3001/widget-name.html
```

### Production (CDN)
```
ui://widgets.yourapp.com/widget-name.html
```

The `ui://` scheme is a special OpenAI convention that maps to HTTPS fetching.

## The Backbone (`chatgpt-app.ts`)

The backbone class handles:

1. **MCP Server Setup**: Using `@modelcontextprotocol/sdk`
2. **SSE Transport**: Managing client sessions
3. **Widget Registration**: Mapping widget names to HTML resources
4. **Tool Registration**: Linking tools to handlers and optional widgets
5. **Widget HTML Serving**: Returns loader HTML that bootstraps React widgets
6. **CSP Configuration**: Sets Content Security Policy for widget sandboxing

### Key Methods

| Method | Purpose |
|--------|---------|
| `registerWidget(name, config)` | Register a UI widget with metadata |
| `registerTool(config)` | Register a tool with optional widget binding |
| `start(port)` | Start the HTTP server with SSE |

## OpenAI Metadata Fields

See `references/metadata.md` for complete documentation.

### Essential Fields

| Field | Purpose | Example |
|-------|---------|---------|
| `openai/outputTemplate` | Widget resource URI | `ui://widgets.app.com/my-widget.html` |
| `openai/widgetAccessible` | Widget is accessible | `true` |
| `openai/resultCanProduceWidget` | Tool can return widget | `true` |

### CSP Fields (Required for external requests)

| Field | Purpose | Example |
|-------|---------|---------|
| `openai/widgetDomain` | Widget host domain | `https://widgets.yourapp.com` |
| `openai/widgetCSP` | Content Security Policy | `{ connect_domains, resource_domains }` |

```typescript
_meta: {
  'openai/widgetCSP': {
    connect_domains: ['https://api.yourapp.com'],   // For fetch/XHR
    resource_domains: ['https://cdn.yourapp.com'],  // For images/scripts
  }
}
```

### UX Fields

| Field | Purpose | Example |
|-------|---------|---------|
| `openai/toolInvocation/invoking` | Loading message | `"Searching flights..."` |
| `openai/toolInvocation/invoked` | Completion message | `"Found 12 flights"` |
| `openai/widgetDescription` | Widget description | `"Flight search results"` |

## Data Flow

### Tool Call Flow

```
1. User types: @MyApp show weather for Paris
2. ChatGPT → GET /mcp (lists tools)
3. ChatGPT → POST /mcp/messages (calls get_weather)
4. Your handler → returns { temp: 22, city: "Paris" }
5. ChatGPT → reads _meta["openai/outputTemplate"]
6. ChatGPT → fetches widget HTML from that URI
7. Your server → returns loader HTML with <script src="widget.js">
8. Widget mounts → reads window.openai.toolOutput
9. ChatGPT → displays widget inline
```

### Widget Data Access

Widgets access tool output via the OpenAI bridge:

```typescript
// In your widget
const data = useToolOutput<WeatherData>();
// data = { temp: 22, city: "Paris" }
```

## Widget HTML Structure

### Loader Pattern (Recommended for Production)

The server returns a minimal loader that fetches the actual widget bundle:

```html
<!doctype html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
</head>
<body>
  <div id="widget-root"></div>
  <script type="module" src="https://cdn.yourapp.com/my-widget-abc123.js"></script>
  <link rel="stylesheet" href="https://cdn.yourapp.com/my-widget-abc123.css" />
</body>
</html>
```

### Direct Embed (Development)

For development, embed the Vite client directly:

```html
<!doctype html>
<html>
<head>
  <script type="module" src="http://localhost:3001/@vite/client"></script>
</head>
<body>
  <div id="widget-root"></div>
  <script type="module" src="http://localhost:3001/src/widgets/my-widget/index.tsx"></script>
</body>
</html>
```

## Development vs Production

| Aspect | Development | Production |
|--------|-------------|------------|
| Widget loading | Vite dev server (HMR) | CDN with hashed filenames |
| Server | `nodemon` + `tsx` | Compiled JS |
| Widget URI | `ui://localhost:3001/...` | `ui://widgets.yourapp.com/...` |
| CSP domains | `localhost:*` | Your actual API/CDN domains |

## Multi-Widget Architecture

For apps with multiple widgets, use a multi-entry Vite configuration:

```
src/widgets/
├── flight-carousel/
│   ├── index.tsx          # Entry point
│   └── FlightCarousel.tsx # Main component
├── hotel-detail/
│   ├── index.tsx
│   └── HotelDetail.tsx
└── ...
```

Each widget has its own entry point that:
1. Imports shared CSS
2. Mounts the widget component
3. Is built to a separate bundle with content-hashed filename

## Private Network Access

For local development with ChatGPT, your dev server must handle Private Network Access:

```typescript
// In vite.config.ts or express middleware
res.setHeader('Access-Control-Allow-Origin', '*');
res.setHeader('Access-Control-Allow-Private-Network', 'true');
res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS');
res.setHeader('Access-Control-Allow-Headers', '*');

if (req.method === 'OPTIONS') {
  res.statusCode = 204;
  res.end();
  return;
}
```

## MIME Types

| Type | MIME | Use |
|------|------|-----|
| Widget HTML | `text/html+skybridge` | MCP resource response |
| Regular HTML | `text/html; charset=utf-8` | HTTP endpoint response |

The `text/html+skybridge` MIME type is OpenAI-specific for widget resources returned via MCP.
