// Copy only manifest-pinned processor assets into the standalone Admin build.
// Sharing Dashboard's source preserves the exact local image processing recipe.
import { copyFile, mkdir, readFile } from 'node:fs/promises';
import { verifyPrepared } from '../apps/dashboard/cutout/prepare.mjs';

const source = new URL('../apps/dashboard/web/product-cutout/', import.meta.url);
const target = new URL('../apps/admin/build/web/product-cutout/', import.meta.url);
const html = await readFile(new URL('../index.html', target), 'utf8');
if (!html.includes('src="product-cutout/bootstrap.js"')) {
  throw new Error('Missing Admin product image editor bootstrap');
}
const manifest = await verifyPrepared(source);
const folder = 'assets/' + manifest.revision + '/';
await mkdir(new URL(folder, target), { recursive: true });
for (const file of [
  'asset-manifest.json',
  ...manifest.sources.map(sourceFile => sourceFile.file),
  ...manifest.files.map(asset => folder + asset.file),
]) {
  await copyFile(new URL(file, source), new URL(file, target));
}
await verifyPrepared(target);
console.log('Verified Admin product image editor', manifest.revision);
