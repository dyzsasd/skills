# OpenAI Apps SDK Hooks

React hooks for building interactive ChatGPT widgets. These hooks interface with the `window.openai` bridge that ChatGPT injects into widget iframes.

## Core Hooks

### `useToolOutput<T>()`

Access structured data from the MCP tool execution. This is the primary way widgets receive data.

```tsx
import { useToolOutput } from '@/lib/openai/useToolOutput';

interface FlightData {
  flights: Flight[];
  hasMore: boolean;
  destination: { city_name: string };
}

function FlightCarousel() {
  const data = useToolOutput<FlightData>();
  
  // Loading state
  if (!data) {
    return <LoadingSkeleton />;
  }
  
  // Empty state
  if (!data.flights || data.flights.length === 0) {
    return <EmptyState message="No flights found" />;
  }
  
  return <FlightList flights={data.flights} />;
}
```

**Implementation**: Uses `useSyncExternalStore` to reactively listen to `openai:set_globals` events.

---

### `useCallTool()`

Call MCP tools from within a widget. Returns a tuple of `[callTool, state]`.

```tsx
import { useCallTool } from '@/lib/openai/useCallTool';

function FlightCard({ flightId }: { flightId: string }) {
  const [callTool, { loading, error }] = useCallTool();
  
  const handleViewDetails = async () => {
    try {
      const result = await callTool('get_flight_details', { flightId });
      console.log('Flight details:', result);
    } catch (err) {
      console.error('Failed to get details:', err);
    }
  };
  
  return (
    <button onClick={handleViewDetails} disabled={loading}>
      {loading ? 'Loading...' : 'View Details'}
    </button>
  );
}
```

**State shape**:
```typescript
interface CallToolState {
  loading: boolean;
  error: Error | null;
}
```

---

### `useWidgetState<T>(initialState)`

Persist widget UI state across renders. State is synced with ChatGPT's persistence layer.

```tsx
import { useWidgetState } from '@/lib/openai/useWidgetState';

interface CarouselState {
  selectedIndex: number;
  viewMode: 'grid' | 'list';
}

function HotelCarousel() {
  const [state, setState] = useWidgetState<CarouselState>({
    selectedIndex: 0,
    viewMode: 'grid',
  });
  
  return (
    <div>
      <select
        value={state.viewMode}
        onChange={(e) => setState({ viewMode: e.target.value as 'grid' | 'list' })}
      >
        <option value="grid">Grid</option>
        <option value="list">List</option>
      </select>
      
      <HotelList 
        hotels={hotels} 
        selectedIndex={state.selectedIndex}
        onSelect={(idx) => setState({ selectedIndex: idx })}
      />
    </div>
  );
}
```

**Note**: `setState` accepts partial updates that are merged with existing state.

---

### `useSendMessage()`

Send follow-up messages to ChatGPT from within a widget.

```tsx
import { useSendMessage } from '@/lib/openai/useSendMessage';

function FlightCard({ flight }: { flight: Flight }) {
  const [sendMessage, { sending }] = useSendMessage();
  
  const handleAskAbout = async () => {
    await sendMessage(`Tell me more about the ${flight.airline} flight to ${flight.destination}`);
  };
  
  return (
    <button onClick={handleAskAbout} disabled={sending}>
      {sending ? 'Sending...' : 'Ask About This Flight'}
    </button>
  );
}
```

---

### `useOpenAiGlobal<K>(key)`

Access any global value from the OpenAI bridge. Low-level hook for custom needs.

```tsx
import { useOpenAiGlobal } from '@/lib/openai/useOpenAiGlobal';

function AdaptiveWidget() {
  const theme = useOpenAiGlobal('theme');         // 'light' | 'dark'
  const displayMode = useOpenAiGlobal('displayMode'); // 'pip' | 'inline' | 'fullscreen'
  const maxHeight = useOpenAiGlobal('maxHeight');     // number
  
  return (
    <div className={theme === 'dark' ? 'dark-mode' : 'light-mode'}>
      {displayMode === 'fullscreen' ? <FullView /> : <CompactView />}
    </div>
  );
}
```

**Available globals**:
```typescript
type OpenAiGlobals = {
  theme: 'light' | 'dark';
  userAgent: { device: { type: DeviceType }; capabilities: { hover: boolean; touch: boolean } };
  locale: string;
  maxHeight: number;
  displayMode: 'pip' | 'inline' | 'fullscreen';
  safeArea: { insets: { top: number; bottom: number; left: number; right: number } };
  toolInput: Record<string, unknown>;
  toolOutput: Record<string, unknown> | null;
  toolResponseMetadata: Record<string, unknown> | null;
  widgetState: Record<string, unknown> | null;
};
```

---

### `useMaxHeight()`

Get the maximum height available for the widget. Useful for fullscreen layouts.

```tsx
import { useMaxHeight } from '@/lib/openai/useMaxHeight';

function FullscreenWidget() {
  const maxHeight = useMaxHeight();
  
  return (
    <div style={{ height: maxHeight, overflow: 'auto' }}>
      <LongContent />
    </div>
  );
}
```

---

### `useRequestDisplayMode()`

Request a different display mode for the widget.

```tsx
import { useRequestDisplayMode } from '@/lib/openai/useRequestDisplayMode';

function ExpandableWidget() {
  const { requestDisplayMode } = useRequestDisplayMode();
  
  const handleExpand = async () => {
    const { mode } = await requestDisplayMode('fullscreen');
    console.log('Granted mode:', mode); // May differ from requested
  };
  
  return <button onClick={handleExpand}>Expand</button>;
}
```

**Modes**: `'pip'`, `'inline'`, `'fullscreen'`

**Note**: The host may reject or coerce your request (e.g., mobile always uses fullscreen instead of PiP).

---

## Widget Entry Point Pattern

Each widget should follow this entry point pattern:

```tsx
// src/widgets/my-widget/index.tsx
import '../../main.css';
import { createRoot } from 'react-dom/client';
import App from './MyWidget.widget';

createRoot(document.getElementById('widget-root')!).render(<App />);

export { App };
export default App;
```

---

## AppsSDKUIProvider

Wrap your widget with `AppsSDKUIProvider` for OpenAI UI components:

```tsx
import { AppsSDKUIProvider } from '@openai/apps-sdk-ui/components/AppsSDKUIProvider';
import { Link, BrowserRouter, Routes, Route } from 'react-router';

function App() {
  return (
    <BrowserRouter>
      <AppsSDKUIProvider linkComponent={Link}>
        <Routes>
          <Route path="/" element={<MainView />} />
          <Route path="/details/:id" element={<DetailView />} />
        </Routes>
      </AppsSDKUIProvider>
    </BrowserRouter>
  );
}
```

---

## Handling Display Modes

Widgets should adapt to different display modes:

```tsx
function ResponsiveWidget() {
  const displayMode = useOpenAiGlobal('displayMode');
  const maxHeight = useMaxHeight();
  
  const containerStyle = displayMode === 'fullscreen'
    ? { height: maxHeight, maxHeight }
    : undefined;
  
  return (
    <div style={containerStyle}>
      {displayMode === 'fullscreen' ? (
        <FullscreenLayout />
      ) : (
        <InlineLayout />
      )}
    </div>
  );
}
```

---

## Color Scheme Initialization

Match ChatGPT's theme:

```tsx
// src/lib/useInitColorScheme.tsx
import { useEffect } from 'react';
import { useOpenAiGlobal } from './openai/useOpenAiGlobal';

export default function useInitColorScheme() {
  const theme = useOpenAiGlobal('theme');
  
  useEffect(() => {
    if (theme) {
      document.documentElement.classList.toggle('dark', theme === 'dark');
    }
  }, [theme]);
}

// Usage in widget:
function MyWidget() {
  useInitColorScheme();
  // ...
}
```

---

## TypeScript Declarations

Add these to your `types/openai.types.ts`:

```typescript
declare global {
  interface Window {
    openai?: {
      // Globals
      theme: 'light' | 'dark';
      displayMode: 'pip' | 'inline' | 'fullscreen';
      maxHeight: number;
      toolOutput: Record<string, unknown> | null;
      widgetState: Record<string, unknown> | null;
      
      // Methods
      callTool: (name: string, args: Record<string, unknown>) => Promise<{ result: string }>;
      sendFollowUpMessage: (args: { prompt: string }) => Promise<void>;
      setWidgetState: (state: Record<string, unknown>) => Promise<void>;
      requestDisplayMode: (args: { mode: DisplayMode }) => Promise<{ mode: DisplayMode }>;
      openExternal: (payload: { href: string }) => void;
    };
  }
}
```
