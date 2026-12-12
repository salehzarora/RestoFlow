#!/usr/bin/env node
/**
 * WEB-ORDERS-CHECKOUT-001: offline release-build browser evidence.
 * Run with Node 24 after `npm ci` and installation of the matching Chromium.
 * A fresh local copy uses the identical tracked server-admission source.
 * Server reads are redirected to a loopback synthetic RPC and every other
 * off-machine Node fetch is denied. The browser spec intercepts the exact Edge
 * endpoint, denies other remote requests, and receives committed CSP headers.
 */
import { defaultContentV1 } from '../tests/support/content-envelope.mjs';
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { createHash, randomUUID } from 'node:crypto';
import { cpSync, constants, existsSync, mkdirSync, readFileSync, symlinkSync, writeFileSync } from 'node:fs';
import { createServer, request as httpRequest } from 'node:http';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { syntheticEnvelope, SYNTH_IDS, NOT_FOUND_ENVELOPE } from '../tests/support/envelope.mjs';
import { CHROME, installLoopbackBoundary } from './offline-loopback-boundary.mjs';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const WORKTREE = path.dirname(ROOT);
assert.ok(process.argv.slice(2).every(arg => ['--featured-only', '--availability-only'].includes(arg)), 'Unknown offline evidence mode');
const featuredOnly = process.argv.includes('--featured-only');
const availabilityOnly = process.argv.includes('--availability-only');
assert.ok(!(availabilityOnly && featuredOnly), 'Choose one browser suite');
const PROJECT = 'https://oqmevrndtivqxgyvcmwy.supabase.co';
const RPC = `${PROJECT}/rest/v1/rpc/storefront_menu_v13`;
const SYNTHETIC_KEY = 'sb_publishable_SYNTHETIC_browser_local_only_000000';
const GATE = path.join(ROOT, 'src/source/live/ordering.ts');
const gateSource = readFileSync(GATE, 'utf8');
assert.match(process.version, /^v24\./, 'Use the task Node 24 runtime');
assert.ok(!gateSource.includes('LIVE_ORDERING_RELEASED') && !gateSource.includes('LIVE_PICKUP_ROLLOUT_SLUG'), 'Checkout must follow tenant-scoped server admission without local rollout overrides');
assert.ok(existsSync(path.join(ROOT, 'node_modules/next/dist/bin/next')), 'Run npm ci in this worktree first');

const evidenceRoot = path.join(WORKTREE, 'build/web-orders-checkout-001');
const run = path.join(evidenceRoot, `browser-${Date.now()}-${randomUUID().slice(0, 8)}`);
const app = path.join(run, 'browser-app');
const preload = path.join(run, 'local-only-fetch.mjs');
const config = path.join(run, 'playwright.config.mjs');
const boundarySettings = { root: ROOT, app, config, preload: pathToFileURL(preload).href };
if (featuredOnly) installLoopbackBoundary(boundarySettings);
assert.ok(path.resolve(run).startsWith(path.resolve(evidenceRoot) + path.sep));
mkdirSync(app, { recursive: true });
for (const input of ['package.json', 'package-lock.json', 'next.config.mjs', 'tsconfig.json', '.nvmrc', 'app', 'src', 'messages', 'public']) {
  cpSync(path.join(ROOT, input), path.join(app, input), { recursive: true });
}
if (featuredOnly) {
  // The featured audit has its own strict child-process allowlist for webpack.
  symlinkSync(path.join(ROOT, 'node_modules'), path.join(app, 'node_modules'), process.platform === 'win32' ? 'junction' : 'dir');
} else {
  // Turbopack resolves modules inside this build root. A junction can point outside it.
  cpSync(path.join(ROOT, 'node_modules'), path.join(app, 'node_modules'), { recursive: true, mode: constants.COPYFILE_FICLONE });
}
assert.equal(readFileSync(path.join(app, 'src/source/live/ordering.ts'), 'utf8'), gateSource, 'Evidence must exercise identical production admission source');
const committedHeaders = JSON.parse(readFileSync(path.join(ROOT, 'vercel.json'), 'utf8')).headers;
function headersForRule(ruleSource) {
  const rule = committedHeaders.find(rule => rule.source === ruleSource);
  assert.ok(rule, 'Missing committed header rule ' + ruleSource);
  return Object.fromEntries(rule.headers.map(({ key, value }) => [key.toLowerCase(), value]));
}
const globalHeaders = headersForRule('/(.*)');
const regularSource = committedHeaders.find(rule => rule.source.startsWith('/((?!'))?.source;
assert.ok(regularSource, 'Missing general document CSP rule');
const regularCsp = headersForRule(regularSource);
const introCsp = headersForRule('/s/:slug');
const localizedIntroCsp = headersForRule('/:locale(ar|he|en)/s/:slug');
const staticHeaders = headersForRule('/_next/static/(.*)');
assert.ok(regularCsp['content-security-policy'].includes(`connect-src 'self' ${PROJECT};`));

const children = new Set();
const servers = [];
const rpcCalls = [];
const summary = { workId: 'STOREFRONT-JOURNEY-UX-001', generatedAt: new Date().toISOString(), node: process.version, run, app, productionAdmissionSourceUnchanged: true, trackedGateSha256: createHash('sha256').update(gateSource).digest('hex'), hostedRequests: 0, status: 'running' };
if (featuredOnly) {
  summary.workId = 'BIZBOT-STOREFRONT-FEATURED-ITEMS-001';
  summary.hostedRequests = null;
  summary.networkEvidence = 'Node TCP/DNS/UDP/TLS/native-child denial plus Chromium request interception; blocked attempts reported separately, no historical connectivity inference';
}
const safeEnv = {};
for (const key of ['PATH', 'Path', 'SystemRoot', 'SYSTEMROOT', 'TEMP', 'TMP', 'USERPROFILE', 'LOCALAPPDATA', 'APPDATA', 'COMSPEC', 'PATHEXT']) if (process.env[key]) safeEnv[key] = process.env[key];

const listen = (server) => new Promise((resolve, reject) => {
  server.once('error', reject);
  server.listen(0, '127.0.0.1', () => { servers.push(server); resolve(server.address().port); });
});
async function sparePort() {
  const server = createServer();
  const port = await new Promise((resolve) => server.listen(0, '127.0.0.1', () => resolve(server.address().port)));
  await new Promise((resolve) => server.close(resolve));
  return port;
}
function launch(args, cwd, env, logFile) {
  const child = spawn(process.execPath, args, { cwd, env: { ...safeEnv, ...env }, stdio: ['ignore', 'pipe', 'pipe'] });
  children.add(child);
  let log = '';
  for (const stream of [child.stdout, child.stderr]) stream.on('data', (chunk) => { log += String(chunk); writeFileSync(logFile, log); });
  child.once('close', () => children.delete(child));
  return child;
}
const completion = (child) => new Promise((resolve, reject) => {
  child.once('error', reject);
  child.once('close', (code, signal) => code === 0 ? resolve() : reject(new Error(`Local command failed (${code ?? signal}); inspect evidence logs`)));
});
async function waitFor(url, child) {
  const deadline = Date.now() + 60_000;
  while (Date.now() < deadline) {
    if (child.exitCode !== null) throw new Error('Local Next server exited before readiness');
    try { if ((await fetch(url)).status === 200) return; } catch { /* local startup */ }
    await new Promise((resolve) => setTimeout(resolve, 200));
  }
  throw new Error('Local Next server readiness timed out');
}
async function stop(child) {
  if (child.exitCode !== null) return;
  if (featuredOnly) {
    child.kill();
    await Promise.race([new Promise(resolve => child.once('close', resolve)), new Promise((_, reject) => setTimeout(() => reject(new Error('Owned child cleanup timeout')), 5000))]);
  } else if (process.platform === 'win32') {
    await new Promise((resolve) => spawn('taskkill', ['/PID', String(child.pid), '/T', '/F'], { stdio: 'ignore' }).once('close', resolve));
  } else child.kill('SIGTERM');
}

try {
  const stub = createServer((req, res) => {
    let body = ''; let bytes = 0;
    req.on('data', (chunk) => { bytes += chunk.length; if (bytes <= 2048) body += chunk; else req.destroy(); });
    req.on('end', () => {
      let input;
      try { input = JSON.parse(body); } catch { res.writeHead(400).end(); return; }
      if (req.method !== 'POST' || req.url !== '/rest/v1/rpc/storefront_menu_v13' || Object.keys(input).join(',') !== 'p_slug' || req.headers.apikey !== SYNTHETIC_KEY || req.headers.authorization !== `Bearer ${SYNTHETIC_KEY}`) { res.writeHead(400).end(); return; }
      const slug = input.p_slug;
      rpcCalls.push(slug);
      if (typeof slug !== 'string' || !/^sf-browser-[a-z0-9-]+$/.test(slug)) { res.writeHead(200, { 'Content-Type': 'application/json' }).end(JSON.stringify(NOT_FOUND_ENVELOPE)); return; }
      const envelope = syntheticEnvelope({ restaurant: { slug, display_name: 'Synthetic Pickup Kitchen', tagline: 'Offline checkout verification', motion: 'calm' }, service: { ordering_enabled: !slug.endsWith('-off'), pickup_enabled: true, delivery_enabled: false } });
      if (slug.endsWith('-contact-b')) envelope.restaurant.phone = '+447700900123';
      if (slug.endsWith('-contact-empty')) envelope.restaurant.phone = null;
      if (slug.endsWith('-contact-invalid')) envelope.restaurant.phone = 'javascript:alert(1)';
      envelope.home_content = { hero_headline: null, hero_subline: null, announcement_text: null };
      envelope.featured_item_ids = [];
      envelope.delivery_zones = [];
      if (slug.startsWith('sf-browser-delivery-')) {
        Object.assign(envelope.service, { delivery_enabled: true, pickup_enabled: !slug.endsWith('-he') });
        envelope.delivery_zones = [
          { id: 'aaaaaaa1-0000-4000-8000-000000000001', name: 'Test area', fee_minor: 1000, minimum_minor: 3000, free_from_minor: 5000, transit_minutes: 15 },
          { id: 'aaaaaaa1-0000-4000-8000-000000000002', name: 'Far area', fee_minor: 1900, minimum_minor: 8200, free_from_minor: null, transit_minutes: 25 },
        ];
      }
      envelope.content_v1 = defaultContentV1();
      Object.assign(envelope.restaurant, { city: null, welcome_media_type: 'image', welcome_video: null });
      if (['-scheduled', '-paused', '-unknown'].some(suffix => slug.endsWith(suffix))) {
        envelope.service.state = slug.endsWith('-paused') ? 'paused' : 'closed';
        envelope.service.ordering_enabled = false;
        envelope.hours = {
          timezone: 'Asia/Jerusalem', opens: null, closes: null, open_now: false,
          next_open: slug.endsWith('-scheduled') ? '2027-01-01T23:30:00Z' : null,
        };
      }
      if (slug.endsWith('-featured')) {
        envelope.featured_item_ids = [SYNTH_IDS.burger, SYNTH_IDS.cola, SYNTH_IDS.soldOut];
        envelope.items = envelope.items.map(item => ({ ...item, image_url: null }));
      }
      if (slug.endsWith('-home')) {
        envelope.restaurant.display_name = 'Synthetic Long Restaurant Name مطعم تجريبي ארוך';
        envelope.home_content = {
          hero_headline: 'عنوان المطعم כותרת Restaurant <img src=x onerror=alert(1)> '.repeat(2).slice(0, 120),
          hero_subline: 'تفاصيل المطعم פרטים Restaurant details '.repeat(5).slice(0, 180),
          announcement_text: 'إعلان הודעה Announcement <script>alert(1)</script>',
        };
        if (slug.includes('-unbroken-')) envelope.home_content.announcement_text = 'x'.repeat(240);
      }
      if (!slug.endsWith('-photo')) envelope.items = envelope.items.map((item) => ({ ...item, image_url: null }));
      envelope.modifiers = envelope.modifiers.map((group) => group.id === SYNTH_IDS.extras ? { ...group, allow_quantity: true, max_quantity: 20, max_select: null } : group);
      res.writeHead(200, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' }).end(JSON.stringify(envelope));
    });
  });
  const stubPort = await listen(stub);
  const nextPort = await sparePort();
  writeFileSync(preload, `// Generated offline-only process boundary. No real service is contacted.\nconst originalFetch = globalThis.fetch;\nglobalThis.fetch = (input, init) => {\n const url = typeof input === 'string' ? input : input instanceof URL ? input.href : input.url;\n if (url === ${JSON.stringify(RPC)}) return originalFetch(${JSON.stringify(`http://127.0.0.1:${stubPort}/rest/v1/rpc/storefront_menu_v13`)}, init);\n const parsed = new URL(url);\n if (parsed.protocol === 'http:' && parsed.hostname === '127.0.0.1') return originalFetch(input, init);\n throw new Error('offline_verification_remote_fetch_blocked');\n};\n`);
  if (featuredOnly) writeFileSync(preload, `import { installLoopbackBoundary } from ${JSON.stringify(pathToFileURL(path.join(ROOT, 'scripts/offline-loopback-boundary.mjs')).href)};\ninstallLoopbackBoundary(${JSON.stringify(boundarySettings)});\n` + readFileSync(preload, 'utf8'));
  const env = { NODE_ENV: 'production', NEXT_TELEMETRY_DISABLED: '1', STOREFRONT_SOURCE: 'live', STOREFRONT_SUPABASE_URL: PROJECT, STOREFRONT_SUPABASE_ANON_KEY: SYNTHETIC_KEY, NODE_OPTIONS: `--import=${pathToFileURL(preload).href}` };
  console.log(`Offline browser evidence: ${run}`);
  console.log('Building an isolated LIVE-mode copy with identical tenant-scoped admission source.');
  await completion(launch([path.join(app, 'node_modules/next/dist/bin/next'), 'build', ...(featuredOnly ? ['--webpack'] : [])], app, env, path.join(run, 'build.log')));
  assert.equal(readFileSync(GATE, 'utf8'), gateSource, 'Tracked admission source changed during evidence build');
  const manifest = JSON.parse(readFileSync(path.join(app, '.next/prerender-manifest.json'), 'utf8'));
  assert.deepEqual(Object.keys(manifest.routes).filter((route) => /\/(?:s|r)\//.test(route)), [], 'Live build must not prerender fixture tenants');
  const next = launch([path.join(app, 'node_modules/next/dist/bin/next'), 'start', '-p', String(nextPort), '-H', '127.0.0.1'], app, env, path.join(run, 'next.log'));
  await waitFor(`http://127.0.0.1:${nextPort}/healthz.json`, next);

  // Native loopback proxy applies exactly the committed Vercel response headers.
  const proxy = createServer((req, res) => {
    const upstream = httpRequest({ hostname: '127.0.0.1', port: nextPort, path: req.url, method: req.method, headers: req.headers }, (incoming) => {
      const pathname = new URL(req.url ?? '/', 'http://127.0.0.1').pathname;
      const documentHeaders = /^\/s\/[^/]+\/?$/.test(pathname) ? introCsp
        : /^\/(?:ar|he|en)\/s\/[^/]+\/?$/.test(pathname) ? localizedIntroCsp : regularCsp;
      const headers = { ...incoming.headers, ...globalHeaders, ...documentHeaders };
      if (pathname.startsWith('/_next/static/')) Object.assign(headers, staticHeaders);
      res.writeHead(incoming.statusCode ?? 502, headers); incoming.pipe(res);
    });
    upstream.once('error', () => { if (!res.headersSent) res.writeHead(502); res.end(); });
    req.pipe(upstream);
  });
  const proxyPort = await listen(proxy);
  const baseURL = `http://127.0.0.1:${proxyPort}`;
  // Traces capture POST bodies and storage evaluations, including capabilities.
  // Screenshots/results prove the flow without recording those private bodies.
  writeFileSync(config, `import { defineConfig } from ${JSON.stringify(pathToFileURL(path.join(ROOT, 'node_modules/@playwright/test/index.mjs')).href)};\nexport default defineConfig({ testDir: ${JSON.stringify(path.join(ROOT, 'tests/browser'))}, testMatch: ${JSON.stringify(featuredOnly ? 'storefront-featured-items-001.spec.ts' : availabilityOnly ? 'storefront-journey-availability.spec.ts' : ['web-orders-checkout-001.spec.ts', 'storefront-journey-availability.spec.ts'])}, workers: 1, fullyParallel: false, retries: 0, timeout: 60000, expect: { timeout: 12000 }, outputDir: ${JSON.stringify(path.join(run, 'test-results'))}, reporter: [['list'], ['json', { outputFile: ${JSON.stringify(path.join(run, 'results.json'))} }], ['html', { outputFolder: ${JSON.stringify(path.join(run, 'report'))}, open: 'never' }]], use: { baseURL: ${JSON.stringify(baseURL)}, headless: true, serviceWorkers: 'block', trace: 'off', screenshot: 'only-on-failure', video: 'off', launchOptions: ${JSON.stringify(featuredOnly ? { executablePath: CHROME, args: ['--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1'] } : process.env.SF_BROWSER_EXECUTABLE ? { executablePath: process.env.SF_BROWSER_EXECUTABLE } : {})} }, projects: [{name:'chromium',use:{browserName:'chromium'}}] });\n`);
  console.log('Running Chromium against loopback with the committed CSP.');
  await completion(launch([path.join(ROOT, 'node_modules/@playwright/test/cli.js'), 'test', '--config', config], ROOT, { ...safeEnv, SF_WEB_ORDER_BASE: baseURL, SF_WEB_ORDER_RUN_DIR: run, SF_WEB_ORDER_ORIGINAL: ROOT, SF_WEB_ORDER_APP_DIR: app, NEXT_TELEMETRY_DISABLED: '1', NODE_OPTIONS: env.NODE_OPTIONS }, path.join(run, 'browser.log')));
  const results = JSON.parse(readFileSync(path.join(run, 'results.json'), 'utf8'));
  summary.stats = results.stats;
  summary.rpcReadCount = rpcCalls.length;
  summary.syntheticTenants = [...new Set(rpcCalls)].sort();
  summary.status = 'passed';
  console.log(`Chromium passed: ${results.stats.expected} checks; evidence ${run}`);
} catch (error) {
  summary.status = 'failed'; summary.failure = String(error.message);
  console.error(`Offline browser verification failed. Evidence: ${run}`);
  process.exitCode = 1;
} finally {
  assert.equal(readFileSync(GATE, 'utf8'), gateSource, 'Tracked admission source must remain unchanged');
  writeFileSync(path.join(run, 'summary.json'), JSON.stringify(summary, null, 2) + '\n');
  for (const child of children) await stop(child);
  for (const server of servers.reverse()) { server.closeAllConnections(); await new Promise((resolve) => server.close(resolve)); }
}
