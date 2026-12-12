#!/usr/bin/env node
// Node 24: from storefront run "node scripts/brand-preview/serve.mjs [port]".
// Builds a fresh temporary copy. Neither the app nor the preview needs a hosted service.
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { constants, cpSync, existsSync, mkdtempSync, readFileSync, realpathSync, rmSync, writeFileSync } from 'node:fs';
import { createServer, request } from 'node:http';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { menus, media } from './catalog.mjs';
import { handleOrder } from './requests.mjs';
import { NOT_FOUND_ENVELOPE } from '../../tests/support/envelope.mjs';

assert.match(process.version, /^v24\./, 'Use Node 24');
const root = fileURLToPath(new URL('../../', import.meta.url));
const port = Number(process.argv[2] ?? 4371);
assert.ok(process.argv.length <= 3 && Number.isInteger(port) && port >= 1024 && port <= 65535, 'Expected one local port');
const host = '127.0.0.1';
const origin = `http://${host}:${port}`;
const nextBin = path.join(root, 'node_modules/next/dist/bin/next');
assert.ok(existsSync(nextBin), 'Install the Storefront locked dependencies first');
const app = mkdtempSync(path.join(tmpdir(), 'restoflow-brand-'));
for (const name of ['src', 'app', 'public', 'messages', 'package.json', 'package-lock.json', 'tsconfig.json', 'next.config.mjs']) {
  cpSync(path.join(root, name), path.join(app, name), { recursive: true });
}
// Turbopack resolves the locked packages inside its project root.
cpSync(realpathSync(path.join(root, 'node_modules')), path.join(app, 'node_modules'), { recursive: true, mode: constants.COPYFILE_FICLONE });
const copiedBin = path.join(app, 'node_modules/next/dist/bin/next');
// Preserve both exact-origin checks, targeting loopback only in this temporary build.
for (const name of ['src/source/live/ordering.ts', 'src/orders/contract.ts']) {
  const file = path.join(app, name);
  const src = readFileSync(file, 'utf8');
  const pin = /'https:\/\/[a-z0-9]+\.supabase\.co'/g;
  assert.equal([...src.matchAll(pin)].length, 1, `Expected a single endpoint pin in ${name}`);
  writeFileSync(file, src.replace(pin, `'${origin}'`));
}
const env = { NEXT_TELEMETRY_DISABLED: '1', STOREFRONT_SOURCE: 'live', STOREFRONT_SUPABASE_URL: origin,
  STOREFRONT_SUPABASE_ANON_KEY: 'sf_preview_synthetic_loopback_only' };
for (const key of ['PATH', 'SystemRoot', 'TEMP', 'TMP', 'USERPROFILE', 'HOME', 'LOCALAPPDATA', 'APPDATA', 'COMSPEC', 'PATHEXT']) {
  if (process.env[key]) env[key] = process.env[key];
}
const bind = (server, requested) => new Promise((resolve, reject) => {
  server.once('error', reject).listen(requested, host, () => resolve(server.address().port));
});
const json = (res, status, body) => {
  res.writeHead(status, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store', 'X-BIZBOT-Order-Response-Version': '2' });
  res.end(JSON.stringify(body));
};
async function body(req) {
  const chunks = [];
  let length = 0;
  for await (const chunk of req) {
    length += chunk.length;
    if (length > 65536) throw new Error('body_limit');
    chunks.push(chunk);
  }
  return JSON.parse(Buffer.concat(chunks).toString('utf8'));
}
let nextPort, child;
const gateway = createServer(async (req, res) => {
  try {
    if (req.headers.host !== `${host}:${port}`) { res.writeHead(403).end(); return; }
    const pathname = new URL(req.url, origin).pathname;
    if (pathname === '/rest/v1/rpc/storefront_menu_v12' && req.method === 'POST') {
      if (req.headers.apikey !== env.STOREFRONT_SUPABASE_ANON_KEY) { res.writeHead(403).end(); return; }
      return json(res, 200, menus.get((await body(req)).p_slug) ?? NOT_FOUND_ENVELOPE);
    }
    if (pathname === '/functions/v1/web-order-submit' && req.method === 'POST') {
      if (req.headers.origin !== origin) { res.writeHead(403).end(); return; }
      const [status, result] = handleOrder(await body(req));
      return json(res, status, result);
    }
    if (!['GET', 'HEAD'].includes(req.method)) { res.writeHead(405).end(); return; }
    if (media.has(pathname)) {
      res.writeHead(200, { 'Content-Type': 'image/webp', 'Cache-Control': 'public,max-age=86400,immutable' });
      return res.end(req.method === 'HEAD' ? undefined : media.get(pathname));
    }
    if (pathname === '/') {
      res.writeHead(200, { 'Content-Type': 'text/html;charset=utf-8', 'Cache-Control': 'no-store' });
      return res.end(`<!doctype html><html lang="ar" dir="rtl"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
        <title>تجربة الطلب من المنيو</title>
        <style>body{margin:0;background:#fffaf3;color:#302219;font:1.05rem/1.65 system-ui}main{max-width:37rem;margin:6vh auto;padding:1.3rem}h1{font-size:1.8rem}a{color:#723609;text-decoration-thickness:.12em}li{margin-block:1.2rem}li p{margin:.2rem 0}</style>
        <main><h1>تجربة الطلب من المنيو</h1><p>هذه مطاعم تجريبية محلية. استخدم اسمًا تجريبيًا ورقم <bdi>0501234567</bdi> عند إتمام الطلب.</p><ol>
        <li><a href="/ar/s/maps-rejected/menu">Maps Burger · تجربة رفض الطلب</a><p>بعد ظهور الرفض، اضغط «تصفّح القائمة»، أضف وجبة، ثم افتح السلة وحدّث الصفحة.</p></li>
        <li><a href="/ar/s/maps-lost-reply/menu">Maps Burger · تجربة انقطاع الردّ</a><p>يستلم المطعم الطلب، ويتعذّر التحقّق منه لبضع ثوانٍ. انتظر تحديث الحالة أو اضغط زر التحقّق لمتابعة الطلب نفسه.</p></li>
        <li><a href="/ar/s/maps-preview/menu">Maps Burger · متابعة طلب الاستلام</a><p>أرسل الطلب ثم تصفّح المنيو. يقبل المطعم التجريبي الطلب بعد 25 ثانية ويحدد 15 دقيقة للتجهيز. افتح شريط المتابعة لإضافة طلب آخر.</p></li>
        <li><a href="/ar/s/petal-preview/menu">بتلة للحلويات · طلب استلام عادي</a></li></ol></main></html>`);
    }
    if (!nextPort) { res.writeHead(503, { 'Retry-After': '5' }).end(); return; }
    const upstream = request({ hostname: host, port: nextPort, path: req.url, method: req.method, headers: req.headers }, answer => {
      const policy = "connect-src 'self'; img-src 'self' data:; media-src 'self'; font-src 'self'; form-action 'self'; object-src 'none'";
      res.writeHead(answer.statusCode, { ...answer.headers, 'Content-Security-Policy': policy });
      answer.pipe(res);
    });
    upstream.on('error', () => { if (!res.headersSent) res.writeHead(503); res.end(); });
    upstream.end();
  } catch { if (!res.headersSent) json(res, 400, { ok: false, error: 'invalid_request' }); }
});

try {
  await bind(gateway, port);
  console.log('Building a fresh loopback preview at ' + app);
  child = spawn(process.execPath, [copiedBin, 'build'], { cwd: app, env, stdio: 'inherit' });
  const exit = () => { child?.kill(); gateway.close(); };
  process.once('SIGTERM', exit);
  process.once('SIGINT', exit);
  assert.equal(await new Promise((resolve, reject) => child.once('error', reject).once('exit', resolve)), 0, 'Preview build failed');
  const reservation = createServer();
  const innerPort = await bind(reservation, 0);
  await new Promise(resolve => reservation.close(resolve));
  child = spawn(process.execPath, [copiedBin, 'start', '-H', host, '-p', String(innerPort)], { cwd: app, env, stdio: 'inherit' });
  nextPort = innerPort;
  console.log('Brand preview: ' + origin);
  const code = await new Promise((resolve, reject) => child.once('error', reject).once('exit', resolve));
  if (code !== 0 && code !== null) process.exitCode = 1;
} finally {
  child?.kill();
  gateway.closeAllConnections();
  gateway.close();
  const actual = realpathSync(app);
  if (path.dirname(actual) === realpathSync(tmpdir()) && path.basename(actual).startsWith('restoflow-brand-')) {
    rmSync(actual, { recursive: true, force: true, maxRetries: 3 });
  }
}
