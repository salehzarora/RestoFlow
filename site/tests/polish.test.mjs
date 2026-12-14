// Structure shared by the desktop and mobile presentations. Verify the actual
// rendered markup here so every locale is checked even without a browser.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import test from 'node:test';
import { renderPage } from '../src/render.mjs';

const src = join(process.cwd(), 'src');
const cfg = JSON.parse(readFileSync(join(src, 'site.config.json'), 'utf8'));
const locales = ['ar', 'en', 'he'].map(code => JSON.parse(readFileSync(join(src, 'locales', code + '.json'), 'utf8')));

for (const t of locales) {
  const doc = renderPage(t, { cfg, locales, assets: { css: 'test.css', js: 'test.js' } });

  test(t.code + ': every navigation, field and accessibility reference resolves once', () => {
    const ids = [...doc.matchAll(/\sid="([^"]+)"/g)].map(m => m[1]);
    const unique = new Set(ids);
    assert.equal(unique.size, ids.length, 'duplicate element IDs');
    assert.equal((doc.match(/<h1\b/g) || []).length, 1);
    for (const [, target] of doc.matchAll(/\shref="#([^"]*)"/g)) {
      assert.ok(unique.has(target), 'link target #' + target);
    }
    for (const [, references] of doc.matchAll(/\s(?:for|aria-controls|aria-labelledby|aria-describedby)="([^"]+)"/g)) {
      for (const id of references.split(/\s+/)) assert.ok(unique.has(id), 'missing target #' + id);
    }
    for (const [, tag] of doc.matchAll(/(<(?:input|textarea|select)\b[^>]*\srequired\b[^>]*>)/g)) {
      const id = tag.match(/\sid="([^"]+)"/)?.[1];
      assert.ok(id && doc.includes('for="' + id + '"'), 'missing label for ' + tag);
    }
  });

  test(t.code + ': the header exposes locale navigation and an accessible mobile menu', () => {
    const header = doc.match(/<header\b[\s\S]*?<\/header>/)?.[0];
    assert.ok(header);
    const picker = header.match(/<details\b[^>]*locale-picker[^>]*>[\s\S]*?<\/details>/)?.[0];
    assert.ok(picker);
    assert.match(picker, /<summary\b/);
    for (const { path } of locales) assert.ok(picker.includes('href="' + path + '"'), 'missing ' + path);
    const current = picker.match(/<a\b[^>]*aria-current="(?:page|true)"[^>]*>/g) || [];
    assert.equal(current.length, 1);
    assert.ok(current[0].includes('href="' + t.path + '"'));
    const toggle = header.match(/<button\b[^>]*nav-toggle[^>]*>/)?.[0];
    assert.ok(toggle);
    assert.match(toggle, /aria-expanded="false"/);
    assert.match(toggle, /aria-controls="mobile-menu"/);
    assert.match(toggle, /aria-label="[^"]+"/);
    assert.match(header, /<[^>]*\bid="mobile-menu"[^>]*\bhidden\b/);
    assert.ok(header.includes('href="' + cfg.appUrl + '"'));
  });

  test(t.code + ': controls and photos have names or explicit decorative alternatives', () => {
    for (const [, tag] of doc.matchAll(/(<img\b[^>]*>)/g)) {
      assert.match(tag, /\salt="[^"]*"/, tag);
    }
    for (const [, tag, content] of doc.matchAll(/(<button\b[^>]*>)([\s\S]*?)<\/button>/g)) {
      const visibleText = content.replace(/<svg\b[\s\S]*?<\/svg>|<[^>]+>/g, '').trim();
      assert.ok(visibleText || /\saria-label(?:ledby)?="[^"]+"/.test(tag) || /<img\b[^>]*alt="[^"]+"/.test(content),
        'missing accessible name on ' + tag);
    }
  });
}
