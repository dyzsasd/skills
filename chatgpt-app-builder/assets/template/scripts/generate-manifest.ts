import { readFileSync, writeFileSync, existsSync, readdirSync } from 'fs';
import { join, dirname } from 'path';
import { execSync } from 'child_process';
import { fileURLToPath } from 'url';

const __dirname = dirname(fileURLToPath(import.meta.url));
const distDir = join(__dirname, '../dist');

interface ViteManifestEntry {
  file: string;
  imports?: string[];
  css?: string[];
}

type ViteManifest = Record<string, ViteManifestEntry>;

let viteManifest: ViteManifest = {};
const viteManifestPath = join(distDir, '.vite/manifest.json');

if (existsSync(viteManifestPath)) {
  viteManifest = JSON.parse(readFileSync(viteManifestPath, 'utf-8'));
} else {
  console.warn('Vite manifest not found, generating from dist files...');
  const distFiles = readdirSync(distDir);

  const widgetFiles = distFiles.filter(
    (f) =>
      f.endsWith('.js') &&
      !f.includes('vendor') &&
      !f.startsWith('index-'),
  );

  for (const file of widgetFiles) {
    const match = file.match(/^([^-]+(?:-[^-]+)*?)-[A-Za-z0-9]+\.js$/);
    const widgetName = match ? match[1] : file.replace(/\.js$/, '');
    const cssFile = distFiles.find((f) => f.startsWith(widgetName + '-') && f.endsWith('.css'));

    viteManifest[`src/widgets/${widgetName}/index.tsx`] = {
      file: file,
      css: cssFile ? [cssFile] : [],
    };
  }
}

let gitSha = 'unknown';
let gitTag = 'dev';

try {
  gitSha = execSync('git rev-parse HEAD', { encoding: 'utf-8' }).trim();
  gitTag = execSync('git describe --tags --always', { encoding: 'utf-8' }).trim();
} catch {
  console.warn('Could not get git info, using defaults');
}

interface WidgetEntry {
  js: string;
  css: string | null;
  chunks: string[];
}

interface WidgetManifest {
  version: string;
  buildTime: string;
  gitSha: string;
  widgets: Record<string, WidgetEntry>;
}

const widgetManifest: WidgetManifest = {
  version: gitTag,
  buildTime: new Date().toISOString(),
  gitSha,
  widgets: {},
};

for (const [entryPath, info] of Object.entries(viteManifest)) {
  const match = entryPath.match(/widgets\/([^/]+)\/index\.tsx$/);
  if (match) {
    const widgetName = match[1];

    let cssFile: string | null = null;
    if (info.imports) {
      for (const imp of info.imports) {
        const importInfo = viteManifest[imp];
        if (importInfo?.css?.[0]) {
          cssFile = importInfo.css[0];
          break;
        }
      }
    }

    widgetManifest.widgets[widgetName] = {
      js: info.file,
      css: cssFile,
      chunks: (info.imports || [])
        .map((imp: string) => viteManifest[imp]?.file)
        .filter(Boolean) as string[],
    };
  }
}

const outputPath = join(distDir, 'manifest.json');
writeFileSync(outputPath, JSON.stringify(widgetManifest, null, 2));

console.log('Generated widget manifest:', JSON.stringify(widgetManifest, null, 2));
console.log(`\nManifest written to: ${outputPath}`);
