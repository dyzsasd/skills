import { ChatGPTApp } from './lib/chatgpt-app.js';
import { zodToJsonSchema } from 'zod-to-json-schema';
import { z } from 'zod';

const app = new ChatGPTApp({
  name: 'my-chatgpt-app',
  version: '1.0.0',
  widgetDomain: process.env.WIDGET_DOMAIN || 'http://localhost:3001',
  widgetAssetsBaseUrl: process.env.WIDGET_ASSETS_URL || 'http://localhost:3001',
  devMode: process.env.NODE_ENV !== 'production',
  devServerPort: 3001,
});

app.registerWidget('hello', {
  title: 'Hello World Widget',
  description: 'A simple greeting widget',
  invokingMessage: 'Generating greeting...',
  invokedMessage: 'Greeting ready!',
  csp: {
    connectDomains: [],
    resourceDomains: [],
  },
});

app.registerTool({
  name: 'say_hello',
  description: 'Say hello and display a greeting widget',
  schema: zodToJsonSchema(z.object({ name: z.string().describe('Name to greet') })),
  widget: 'hello',
  handler: async ({ name }: { name: string }) => {
    return {
      greeting: `Hello, ${name}!`,
      timestamp: new Date().toISOString(),
    };
  },
});

app.start(3000);
