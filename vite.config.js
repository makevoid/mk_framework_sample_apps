import { defineConfig } from 'vite';
import tailwind from '@tailwindcss/vite';
import pug from 'mkframe/vite';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { readdirSync, existsSync } from 'node:fs';

const root = dirname(fileURLToPath(import.meta.url));
const samples = readdirSync(root).filter(name => /^sample_app\d+$/.test(name) && existsSync(resolve(root, name, 'ui', 'index.html')));
// Frontends share a repository with private databases and backend configuration.
const deny = [
  '**/.env', '**/.env.*', '**/*.{crt,pem}', '**/.git/**', '**/.bundle/**',
  '**/artifacts/**', '**/*.db', '**/*.db-*', '**/*.sqlite*',
  '**/api/**',
];
const proxy = Object.fromEntries(samples.map(name => {
  const number = Number(name.match(/\d+/)[0]);
  const prefix = `^/api/backend${number}(?=/|$)`;
  return [prefix, {
    target: process.env[`MKFRAME_BACKEND${number}_TARGET`] || `http://127.0.0.1:${9400 + Number(number)}`,
    changeOrigin: true,
    rewrite: path => path.replace(new RegExp(prefix), ''),
  }];
}));
proxy['/api'] = {
  target: process.env.MKFRAME_API_TARGET || 'http://127.0.0.1:9401',
  changeOrigin: true,
  rewrite: path => path.replace(/^\/api/, ''),
};

export default defineConfig(({ command, isPreview }) => {
  const selected = command === 'serve' && !isPreview && process.env.MKFRAME_SAMPLE_APP;
  const frontend = selected && `sample_app${String(Number(selected)).padStart(2, '0')}`;
  if (frontend && !samples.includes(frontend)) throw new Error(`Unknown frontend: ${frontend}`);
  const frontendRoot = frontend && resolve(root, frontend, 'ui');

  const sampleAtRoot = {
    name: 'sample-at-root',
    configureServer(server) {
      if (!frontend) return;
      server.middlewares.use((request, _response, next) => {
        const pathname = request.url?.split('?')[0];
        const file = pathname && resolve(frontendRoot, `.${pathname}`);
        // Mount the selected UI at / while retaining collection links and proxies.
        if (file && (file === frontendRoot || file.startsWith(`${frontendRoot}/`)) && existsSync(file)) {
          request.url = `/${frontend}/ui${request.url}`;
        }
        next();
      });
    },
  };

  return {
    root,
    // Separate caches let individual app servers run concurrently.
    cacheDir: resolve(root, 'node_modules/.vite', frontend || 'collection'),
    plugins: [sampleAtRoot, pug(), tailwind()],
    server: { proxy, fs: { deny } },
    preview: { proxy },
    build: {
      rollupOptions: {
        input: {
          samples: resolve(root, 'samples.html'),
          ...Object.fromEntries(samples.map(name => [name, resolve(root, name, 'ui', 'index.html')])),
        },
      },
    },
  };
});
