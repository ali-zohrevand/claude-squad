#!/usr/bin/env node
// Screenshots at exact viewport sizes, phone widths included, using the browser already on the machine.
//
//   node shoot.mjs <out-dir> <size>[,<size>...] <label>=<url> [<label>=<url> ...] [--full]
//   node shoot.mjs shots 390x844,1280x800 selected="file:///abs/buy.html?state=selected" empty="http://localhost:5173/buy?country=IS"
//
// Writes <out-dir>/<label>-<width>.png, plus <out-dir>/sheet-<width>.png with every label side by side,
// and prints, per picture, whether the page scrolls sideways and any page errors.
// Needs `playwright-core` (or `playwright`) resolvable from the directory you run it in:
// `npm i playwright-core` in the scratchpad installs the driver only, no browser download.
import { createRequire } from 'node:module';
import { mkdirSync, readFileSync } from 'node:fs';
import { basename, join } from 'node:path';

const args = process.argv.slice(2);
const full = args.includes('--full');
const [outDir, sizeArg, ...targets] = args.filter((a) => a !== '--full');
if (!outDir || !sizeArg || targets.length === 0) {
  console.error('usage: node shoot.mjs <out-dir> <WxH>[,<WxH>...] <label>=<url> [...] [--full]');
  process.exit(2);
}

const require = createRequire(join(process.cwd(), 'noop.js'));
let chromium;
for (const name of ['playwright-core', 'playwright']) {
  try { ({ chromium } = require(name)); break; } catch { /* try the next one */ }
}
if (!chromium) {
  console.error('playwright-core not found from ' + process.cwd() + '. Run `npm i playwright-core` here (the scratchpad, not the repo) and try again.');
  process.exit(3);
}

async function launch() {
  const tries = [{ channel: 'chrome' }, { channel: 'msedge' }, { channel: 'chromium' }, {}];
  let last;
  for (const options of tries) {
    try { return await chromium.launch(options); } catch (error) { last = error; }
  }
  throw last;
}

mkdirSync(outDir, { recursive: true });
const browser = await launch();
const report = [];
for (const size of sizeArg.split(',')) {
  const [width, height] = size.split('x').map(Number);
  for (const target of targets) {
    const at = target.indexOf('=');
    const label = target.slice(0, at);
    const url = target.slice(at + 1);
    const page = await browser.newPage({ viewport: { width, height }, deviceScaleFactor: width < 600 ? 2 : 1 });
    const errors = [];
    page.on('pageerror', (error) => errors.push(String(error.message)));
    await page.goto(url, { waitUntil: 'load' });
    await page.waitForTimeout(250);
    const path = join(outDir, `${label}-${width}.png`);
    await page.screenshot({ path, fullPage: full });
    const scrollWidth = await page.evaluate(() => document.documentElement.scrollWidth);
    report.push({ picture: path, sidewaysScroll: scrollWidth > width, scrollWidth, errors });
    await page.close();
  }
}
// One contact sheet per size: every state side by side in a single picture, so a reader opens one image, not one per state.
for (const size of sizeArg.split(',')) {
  const width = Number(size.split('x')[0]);
  const mine = report.filter((entry) => entry.picture && entry.picture.endsWith(`-${width}.png`));
  if (mine.length < 2) continue;
  const perRow = width < 600 ? 5 : 2;
  const cells = mine.map((entry) => {
    const label = basename(entry.picture, '.png');
    const data = readFileSync(entry.picture).toString('base64');
    return `<figure><img src="data:image/png;base64,${data}"><figcaption>${label}</figcaption></figure>`;
  }).join('');
  const html = `<style>body{margin:0;background:#6b6b6b;font:14px system-ui,sans-serif}div{display:grid;grid-template-columns:repeat(${Math.min(perRow, mine.length)},1fr);gap:12px;padding:12px}figure{margin:0}img{width:100%;display:block}figcaption{color:#fff;padding:4px 0 8px}</style><div>${cells}</div>`;
  const page = await browser.newPage({ viewport: { width: 1560, height: 600 } });
  await page.setContent(html);
  await page.waitForTimeout(200);
  const path = join(outDir, `sheet-${width}.png`);
  await page.screenshot({ path, fullPage: true });
  await page.close();
  report.push({ sheet: path, states: mine.length });
}
await browser.close();
console.log(JSON.stringify(report, null, 1));
