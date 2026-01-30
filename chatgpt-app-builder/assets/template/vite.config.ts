import { defineConfig, type Plugin } from 'vite';
import react from '@vitejs/plugin-react';
import tailwindcss from '@tailwindcss/vite';
import { resolve } from 'path';
import fg from 'fast-glob';
import path from 'node:path';
import fs from 'node:fs';

const BASE_URL = 'http://localhost:3001';

function buildInputs(): Record<string, string> {
  const files = fg.sync('src/widgets/**/index.{tsx,jsx}', { dot: false });
  return Object.fromEntries(files.map(f => [path.basename(path.dirname(f)), path.resolve(f)]));
}

function multiEntryDevPlugin(entries: Record<string, string>): Plugin {
  const renderDevHtml = (name: string): string => {
    const entry = entries[name];
    const entryPath = `${BASE_URL}/${path.relative(process.cwd(), entry).replace(/\\/g, '/')}`;

    return `<!doctype html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <script type="module">
    import { injectIntoGlobalHook } from "${BASE_URL}/@react-refresh";
    injectIntoGlobalHook(window);
    window.$RefreshReg$ = () => {};
    window.$RefreshSig$ = () => (type) => type;
    window.__vite_plugin_react_preamble_installed__ = true;
  </script>
  <script type="module" src="${BASE_URL}/@vite/client"></script>
</head>
<body>
  <div id="widget-root"></div>
  <script type="module" src="${entryPath}"></script>
</body>
</html>`;
  };

  const renderIndexHtml = (names: string[]): string => `<!doctype html>
<html>
<head>
  <meta charset="utf-8" />
  <title>Widget Dev Server</title>
  <style>
    body { font: 15px/1.5 system-ui, sans-serif; margin: 32px; color: #1f2933; }
    h1 { font-size: 20px; margin-bottom: 12px; }
    ul { padding-left: 18px; }
    li { margin-bottom: 6px; }
    a { color: #2563eb; text-decoration: none; }
    a:hover { text-decoration: underline; }
    code { font-family: ui-monospace, monospace; font-size: 13px; margin-left: 6px; color: #64748b; }
  </style>
</head>
<body>
  <h1>Available Widgets</h1>
  <ul>
    ${names.sort().map(name => `<li><a href="/${name}.html">${name}</a><code>/${name}.html</code></li>`).join('\n    ')}
  </ul>
</body>
</html>`;

  return {
    name: 'multi-entry-dev',
    configureServer(server) {
      const names = Object.keys(entries);
      server.config.logger.info(`\nDev endpoints:\n  ${names.map(n => `/${n}.html`).join('\n  ')}\n`);

      server.middlewares.use((req, res, next) => {
        res.setHeader('Access-Control-Allow-Origin', '*');
        res.setHeader('Access-Control-Allow-Private-Network', 'true');
        res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS');
        res.setHeader('Access-Control-Allow-Headers', '*');

        if (req.method === 'OPTIONS') {
          res.statusCode = 204;
          res.end();
          return;
        }
        next();
      });

      server.middlewares.use((req, res, next) => {
        if (req.method !== 'GET' || !req.url) return next();
        const url = req.url.split('?')[0];

        if (url === '/' || url === '/index.html') {
          res.setHeader('Content-Type', 'text/html; charset=utf-8');
          res.end(renderIndexHtml(names));
          return;
        }

        const match = url.match(/^\/?([\w-]+)\.html$/);
        if (match && entries[match[1]]) {
          res.setHeader('Content-Type', 'text/html; charset=utf-8');
          res.end(renderDevHtml(match[1]));
          return;
        }

        next();
      });
    },
  };
}

const inputs = buildInputs();

export default defineConfig({
  plugins: [
    tailwindcss(),
    react(),
    multiEntryDevPlugin(inputs),
  ],

  server: {
    port: 3001,
    strictPort: true,
    cors: true,
    headers: {
      'Access-Control-Allow-Private-Network': 'true',
    },
  },

  preview: {
    port: 3001,
    strictPort: true,
    cors: true,
    headers: {
      'Access-Control-Allow-Private-Network': 'true',
    },
  },

  resolve: {
    alias: {
      '@': resolve(__dirname, 'src'),
      '@lib': resolve(__dirname, 'src/lib'),
      '@widgets': resolve(__dirname, 'src/widgets'),
    },
  },

  esbuild: {
    jsx: 'automatic',
    jsxImportSource: 'react',
    target: 'es2022',
  },

  build: {
    target: 'es2022',
    sourcemap: true,
    emptyOutDir: true,
    minify: 'esbuild',
    outDir: 'dist',
    assetsDir: '.',
    manifest: true,
    rollupOptions: {
      input: inputs,
      preserveEntrySignatures: 'strict',
    },
  },
});
