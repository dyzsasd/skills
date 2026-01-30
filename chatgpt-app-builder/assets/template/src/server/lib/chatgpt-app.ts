import { Server } from "@modelcontextprotocol/sdk/server/index.js";
import { SSEServerTransport } from "@modelcontextprotocol/sdk/server/sse.js";
import {
  CallToolRequestSchema,
  ListResourcesRequestSchema,
  ReadResourceRequestSchema,
  ListToolsRequestSchema,
} from "@modelcontextprotocol/sdk/types.js";
import express, { Express, Request, Response } from "express";
import cors from "cors";

// =============================================================================
// Types
// =============================================================================

export interface WidgetCSP {
  /** Domains allowed for fetch/XHR requests */
  connectDomains?: string[];
  /** Domains allowed for static resources (images, scripts, fonts) */
  resourceDomains?: string[];
}

export interface WidgetConfig {
  /** Display title for the widget */
  title: string;
  /** Description shown in ChatGPT */
  description?: string;
  /** Content Security Policy for external requests */
  csp?: WidgetCSP;
  /** Loading message shown while tool executes */
  invokingMessage?: string;
  /** Completion message shown after tool finishes */
  invokedMessage?: string;
}

export interface ToolConfig<TArgs = Record<string, unknown>, TResult = unknown> {
  /** Unique tool name */
  name: string;
  /** Description shown to the model */
  description: string;
  /** JSON Schema for tool arguments */
  schema: object;
  /** Handler function */
  handler: (args: TArgs) => Promise<TResult>;
  /** Widget to display results (must be registered first) */
  widget?: string;
}

export interface ChatGPTAppConfig {
  /** App name */
  name: string;
  /** App version */
  version?: string;
  /** Widget domain for production (e.g., https://widgets.yourapp.com) */
  widgetDomain?: string;
  /** Base URL for widget assets in production */
  widgetAssetsBaseUrl?: string;
  /** Enable development mode (Vite HMR) */
  devMode?: boolean;
  /** Dev server port for widgets */
  devServerPort?: number;
}

// =============================================================================
// ChatGPT App Class
// =============================================================================

export class ChatGPTApp {
  private mcpServer: Server;
  private expressApp: Express;
  private tools: Array<{
    name: string;
    description: string;
    inputSchema: object;
    _meta: Record<string, unknown>;
  }> = [];
  private toolHandlers = new Map<string, (args: unknown) => Promise<unknown>>();
  private widgets = new Map<string, WidgetConfig & { name: string }>();
  private sessions = new Map<string, SSEServerTransport>();
  private config: Required<ChatGPTAppConfig>;

  constructor(config: ChatGPTAppConfig) {
    this.config = {
      name: config.name,
      version: config.version ?? "1.0.0",
      widgetDomain: config.widgetDomain ?? "http://localhost:3001",
      widgetAssetsBaseUrl: config.widgetAssetsBaseUrl ?? "http://localhost:3001",
      devMode: config.devMode ?? process.env.NODE_ENV !== "production",
      devServerPort: config.devServerPort ?? 3001,
    };

    this.mcpServer = new Server(
      { name: this.config.name, version: this.config.version },
      { capabilities: { resources: {}, tools: {} } }
    );

    this.expressApp = express();
    this.expressApp.use(cors());
    this.expressApp.use(express.json());
    
    this.setupCorsHeaders();
    this.setupMcpHandlers();
  }

  // ===========================================================================
  // Private Methods
  // ===========================================================================

  private setupCorsHeaders() {
    // Handle Private Network Access for local development
    this.expressApp.use((req, res, next) => {
      res.setHeader("Access-Control-Allow-Origin", "*");
      res.setHeader("Access-Control-Allow-Private-Network", "true");
      res.setHeader("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS");
      res.setHeader("Access-Control-Allow-Headers", "*");

      if (req.method === "OPTIONS") {
        res.status(204).end();
        return;
      }
      next();
    });
  }

  private setupMcpHandlers() {
    // List available widget resources
    this.mcpServer.setRequestHandler(ListResourcesRequestSchema, async () => ({
      resources: Array.from(this.widgets.values()).map((widget) => ({
        uri: this.getWidgetUri(widget.name),
        name: widget.title,
        mimeType: "text/html+skybridge",
      })),
    }));

    // Serve widget HTML
    this.mcpServer.setRequestHandler(ReadResourceRequestSchema, async (req) => {
      const widgetId = req.params.uri.split("/").pop()?.replace(".html", "");
      
      if (!widgetId || !this.widgets.has(widgetId)) {
        throw new Error(`Widget not found: ${widgetId}`);
      }

      const html = this.generateWidgetHtml(widgetId);

      return {
        contents: [{
          uri: req.params.uri,
          mimeType: "text/html+skybridge",
          text: html,
        }],
      };
    });

    // List available tools
    this.mcpServer.setRequestHandler(ListToolsRequestSchema, async () => ({
      tools: this.tools,
    }));

    // Execute tool
    this.mcpServer.setRequestHandler(CallToolRequestSchema, async (req) => {
      const handler = this.toolHandlers.get(req.params.name);
      if (!handler) {
        throw new Error(`Tool not found: ${req.params.name}`);
      }

      const result = await handler(req.params.arguments || {});
      const toolDef = this.tools.find((t) => t.name === req.params.name);

      // Return with widget metadata if configured
      if (toolDef?._meta?.["openai/outputTemplate"]) {
        return {
          content: [{ type: "text", text: "Widget displayed" }],
          structuredContent: result,
          _meta: toolDef._meta,
        };
      }

      // Return plain text for tools without widgets
      return {
        content: [{ type: "text", text: JSON.stringify(result, null, 2) }],
      };
    });
  }

  private getWidgetUri(widgetName: string): string {
    const domain = this.config.devMode
      ? `localhost:${this.config.devServerPort}`
      : this.config.widgetDomain.replace(/^https?:\/\//, "");
    
    return `ui://${domain}/${widgetName}.html`;
  }

  private generateWidgetHtml(widgetName: string): string {
    const baseUrl = this.config.devMode
      ? `http://localhost:${this.config.devServerPort}`
      : this.config.widgetAssetsBaseUrl;

    if (this.config.devMode) {
      // Development: Use Vite dev server with HMR
      return `<!doctype html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <script type="module">
    import { injectIntoGlobalHook } from "${baseUrl}/@react-refresh";
    injectIntoGlobalHook(window);
    window.$RefreshReg$ = () => {};
    window.$RefreshSig$ = () => (type) => type;
    window.__vite_plugin_react_preamble_installed__ = true;
  </script>
  <script type="module" src="${baseUrl}/@vite/client"></script>
</head>
<body>
  <div id="widget-root"></div>
  <script type="module" src="${baseUrl}/src/widgets/${widgetName}/index.tsx"></script>
</body>
</html>`;
    }

    // Production: Load from manifest or direct path
    // In production, you'd typically use a manifest to get hashed filenames
    return `<!doctype html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
</head>
<body>
  <div id="widget-root"></div>
  <script type="module" src="${baseUrl}/${widgetName}.js"></script>
  <link rel="stylesheet" href="${baseUrl}/${widgetName}.css" />
</body>
</html>`;
  }

  private createWidgetMeta(widgetName: string, widget: WidgetConfig): Record<string, unknown> {
    const meta: Record<string, unknown> = {
      "openai/outputTemplate": this.getWidgetUri(widgetName),
      "openai/widgetAccessible": true,
      "openai/resultCanProduceWidget": true,
      "openai/toolInvocation/invoking": widget.invokingMessage ?? "Loading...",
      "openai/toolInvocation/invoked": widget.invokedMessage ?? "Complete",
    };

    if (widget.description) {
      meta["openai/widgetDescription"] = widget.description;
    }

    // Add widget domain and CSP for production
    if (!this.config.devMode && this.config.widgetDomain) {
      meta["openai/widgetDomain"] = this.config.widgetDomain;
    }

    if (widget.csp) {
      meta["openai/widgetCSP"] = {
        connect_domains: widget.csp.connectDomains ?? [],
        resource_domains: widget.csp.resourceDomains ?? [],
      };
    }

    return meta;
  }

  // ===========================================================================
  // Public API
  // ===========================================================================

  /**
   * Register a widget that can be used by tools
   */
  public registerWidget(name: string, config: WidgetConfig): void {
    this.widgets.set(name, { ...config, name });
  }

  /**
   * Register a tool that can be called by ChatGPT
   */
  public registerTool<TArgs = Record<string, unknown>, TResult = unknown>(
    config: ToolConfig<TArgs, TResult>
  ): void {
    let meta: Record<string, unknown> = {};

    if (config.widget) {
      const widget = this.widgets.get(config.widget);
      if (!widget) {
        throw new Error(
          `Widget '${config.widget}' must be registered before tool '${config.name}'`
        );
      }
      meta = this.createWidgetMeta(config.widget, widget);
    }

    this.tools.push({
      name: config.name,
      description: config.description,
      inputSchema: config.schema,
      _meta: meta,
    });

    this.toolHandlers.set(config.name, config.handler as (args: unknown) => Promise<unknown>);
  }

  /**
   * Start the MCP server
   */
  public async start(port: number = 3000): Promise<void> {
    // SSE endpoint for MCP connection
    this.expressApp.get("/mcp", async (req: Request, res: Response) => {
      const transport = new SSEServerTransport("/mcp/messages", res);
      this.sessions.set(transport.sessionId, transport);

      transport.onclose = () => {
        this.sessions.delete(transport.sessionId);
      };

      await this.mcpServer.connect(transport);
    });

    // Message endpoint for MCP requests
    this.expressApp.post("/mcp/messages", async (req: Request, res: Response) => {
      const sessionId = req.query.sessionId as string;
      const transport = this.sessions.get(sessionId);

      if (!transport) {
        res.status(404).send("Session not found");
        return;
      }

      await transport.handlePostMessage(req, res);
    });

    // Health check endpoint
    this.expressApp.get("/health", (req: Request, res: Response) => {
      res.json({ status: "ok", app: this.config.name, version: this.config.version });
    });

    this.expressApp.listen(port, () => {
      console.log(`🚀 ${this.config.name} running on http://localhost:${port}`);
      console.log(`   MCP Endpoint: http://localhost:${port}/mcp`);
      console.log(`   Mode: ${this.config.devMode ? "Development" : "Production"}`);
      if (this.config.devMode) {
        console.log(`   Widget Dev Server: http://localhost:${this.config.devServerPort}`);
      }
    });
  }

  /**
   * Get the Express app for custom middleware/routes
   */
  public getExpressApp(): Express {
    return this.expressApp;
  }
}
