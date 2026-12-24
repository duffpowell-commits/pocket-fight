// Plays the browser build by touch and checks what survives a hard kill of the whole browser.
//   npm i playwright@1.66.1 @sparticuz/chromium@131.0.1   (outside the repo), serve the web export, then:
//   node web_save_check.mjs kept http://localhost:8123/index.html       a pause that says "Saved." survives
//   node web_save_check.mjs restart http://localhost:8123/index.html    START OVER in the middle of a save doesn't trip the
//                                                                       browser's copy or bring the old fight back
// Prints WEB SAVE PASS or what went wrong. Software graphics run at about a frame a second, so it waits a lot.
import { chromium } from 'playwright';
import pack from '@sparticuz/chromium';
import fs from 'fs';
import { execSync } from 'child_process';

const [, , what, url] = process.argv;
const dir = `/tmp/web_save_${what}_${process.pid}`, K = 0.6, SLOW = what === 'restart' ? 3000 : 300;
const FILE = '/userfs/godot/app_userdata/Wildmade/boar_fight.json';
const exe = await pack.executablePath();
let c, p, bad = [];
const nap = (ms) => new Promise((r) => setTimeout(r, ms));
const tap = async (x, y, ms = 1500) => { await p.touchscreen.tap(x * K, y * K); await nap(ms); };

// What the browser itself has kept, not what the game thinks: '' = nothing, else the saved fight.
const kept = () => p.evaluate((file) => new Promise((r) => {
  const o = indexedDB.open('/userfs');
  o.onsuccess = () => {
    const q = o.result.transaction('FILE_DATA').objectStore('FILE_DATA').get(file);
    q.onsuccess = () => { o.result.close(); r(q.result ? new TextDecoder().decode(q.result.contents) : ''); };
  };
}), FILE).then((t) => (t === '' ? null : JSON.parse(t).fight));
const until = async (test, ms, name) => {
  for (const t = Date.now(); Date.now() - t < ms; await nap(250)) { const v = await test(); if (v) return v; }
  bad.push('waited too long for: ' + name);
  return null;
};
const open = async () => {
  c = await chromium.launchPersistentContext(dir, { executablePath: exe, viewport: { width: Math.round(844 * K), height: Math.round(390 * K) }, hasTouch: true, isMobile: true,
    args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  p = c.pages()[0];
  p.on('console', (m) => { if (m.type() === 'error' || /SCRIPT ERROR|Failed to save/.test(m.text())) bad.push('console: ' + m.text().slice(0, 160)); });
  // A slow phone's storage: the browser lists what it holds, then takes this long before it copies the files.
  await p.addInitScript((ms) => {
    const real = IDBIndex.prototype.openKeyCursor;
    IDBIndex.prototype.openKeyCursor = function (...a) {
      const q = real.apply(this, a), out = {};
      q.onsuccess = (e) => (e.target.result ? out.onsuccess(e) : setTimeout(() => out.onsuccess({ target: { result: null } }), ms));
      q.onerror = (e) => out.onerror && out.onerror(e);
      return out;
    };
  }, SLOW);
  await p.goto(url);
  await nap(6000);
  await tap(421, 353, 2500);      // Skip splash
  await tap(774, 46, 2500);       // SKIP
};
const kill = async () => {
  try { execSync(`pkill -9 -f ${dir}`); } catch (e) { /* pkill reports the process it killed */ }
  await nap(1500);
  for (const f of ['SingletonLock', 'SingletonCookie', 'SingletonSocket']) fs.rmSync(`${dir}/${f}`, { force: true });
};
const hurt = (f) => f && f.boar.parts.tusks < 44;

await open();
await tap(593, 82, 6000);         // FIGHT THE BOAR
for (let i = 0; i < 12 && !hurt(await kept()); i++) await tap(680, 265, 3000);      // STRIKE until one lands and is kept
const before = await until(async () => { const f = await kept(); return hurt(f) && f; }, 20000, 'the browser to keep a strike');
await tap(782, 37, what === 'restart' ? 1500 : 3000);     // PAUSE
if (what === 'kept') {
  const said = await until(() => p.evaluate(() => window.wmAsk && window.wmKept === window.wmAsk), 15000, 'the game to hear that it is saved');
  const now = await kept();
  await kill();
  await open();
  const cold = await kept();
  await tap(593, 82, 9000);       // BACK TO THE BOAR: it stands still and saves again, so the browser shows what the game read
  const back = await kept();
  const same = (a, b) => a && b && ['pet', 'boar'].every((w) => Math.abs(a[w].hp - b[w].hp) < 0.001 && JSON.stringify(a[w].parts) === JSON.stringify(b[w].parts));
  if (!said || !same(now, cold) || !same(now, back)) bad.push(`said saved ${said}, boar ${now?.boar.hp} -> ${cold?.boar.hp} -> ${back?.boar.hp}`);
} else {
  await tap(311, 230, 6000);      // START OVER, while the browser is still copying the save
  await p.screenshot({ path: '/tmp/web_save_restart.png', timeout: 60000 });
  await kill();
  await open();
  const cold = await kept();
  if (hurt(cold)) bad.push(`the fight you left came back: tusks ${cold.boar.parts.tusks}`);
}
await c.close();
fs.rmSync(dir, { recursive: true, force: true });
console.log(bad.length || !before ? 'WEB SAVE FAILED (' + what + ')\n  ' + bad.join('\n  ') : 'WEB SAVE PASS (' + what + ')');
process.exit(bad.length ? 1 : 0);
