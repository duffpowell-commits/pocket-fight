// Plays the browser build by touch and checks what survives a hard kill of the whole browser.
//   npm i playwright@1.66.1 @sparticuz/chromium@131.0.1   (outside the repo), serve the web export, then:
//   node web_save_check.mjs kept URL       the pause card says "Saved.", the browser is killed, and the same wounds come back
//   node web_save_check.mjs restart URL    START OVER in the middle of a save: no failed copy, the new fight says the old one is
//                                          still being cleared until the browser has let it go, and then it's gone for good
//   node web_save_check.mjs stuck URL      START OVER while the storage never answers: the new fight says it isn't cleared yet
//   node web_save_check.mjs stalled URL    storage that never answers: the card gives up by the clock, and a late answer can't change it
//   node web_save_check.mjs miss URL       taps beside START OVER. This one has to FAIL, or "restart" proves nothing
// Prints WEB SAVE PASS or what went wrong. Software graphics run at about a frame a second, so every step waits to see
// what the game shows (window.wmShown, from scripts/kept.gd) instead of trusting that a tap landed.
import { chromium } from 'playwright';
import pack from '@sparticuz/chromium';
import fs from 'fs';
import { execSync } from 'child_process';

const [, , what, url] = process.argv;
const dir = `/tmp/web_save_${what}_${process.pid}`, K = 0.6;
const FILE = '/userfs/godot/app_userdata/Wildmade/boar_fight.json';
const exe = await pack.executablePath();
const CLEARING = 'Clearing the last fight...';
let c, p;
const bad = [];
const nap = (ms) => new Promise((r) => setTimeout(r, ms));
const tap = async (x, y, ms = 1500) => { await p.touchscreen.tap(x * K, y * K); await nap(ms); };

// What the browser itself has kept, not what the game thinks: null = no file, {} = emptied, else the saved fight.
const kept = () => p.evaluate((file) => new Promise((r) => {
  const o = window.wmRealOpen('/userfs');
  o.onsuccess = () => {
    const q = o.result.transaction('FILE_DATA').objectStore('FILE_DATA').get(file);
    q.onsuccess = () => { o.result.close(); r(q.result ? new TextDecoder().decode(q.result.contents) : null); };
  };
}), FILE).then((t) => (t === null ? null : t === '' ? {} : JSON.parse(t).fight));
const shown = (name) => p.evaluate((n) => (window.wmShown || {})[n], name);
const until = async (test, ms, name) => {
  for (const t = Date.now(); Date.now() - t < ms; await nap(100)) { const v = await test(); if (v) return v; }
  bad.push('waited too long for: ' + name);
  return null;
};
const open = async () => {
  c = await chromium.launchPersistentContext(dir, { executablePath: exe, viewport: { width: Math.round(844 * K), height: Math.round(390 * K) }, hasTouch: true, isMobile: true,
    args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  p = c.pages()[0];
  p.on('console', (m) => { if (m.type() === 'error' || /SCRIPT ERROR|Failed to save/.test(m.text())) bad.push('console: ' + m.text().slice(0, 160)); });
  await p.addInitScript(() => {
    // wmHold: the browser stops between listing what it holds and copying the files, like a slow phone's storage, until wmGo().
    // wmStalled: opening the storage doesn't answer until wmRelease() is called.
    const held = [];
    window.wmHeld = () => held.length;
    window.wmGo = () => { window.wmHold = false; const n = held.length; held.splice(0).forEach((f) => f()); return n; };
    const cursor = IDBIndex.prototype.openKeyCursor;
    IDBIndex.prototype.openKeyCursor = function (...a) {
      const q = cursor.apply(this, a), out = {};
      q.onsuccess = (e) => {
        if (e.target.result) return out.onsuccess(e);
        const go = () => out.onsuccess({ target: { result: null } });
        if (window.wmHold) held.push(go); else setTimeout(go);
      };
      q.onerror = (e) => out.onerror && out.onerror(e);
      return out;
    };
    // wmClock(0.05): the game's clock runs that much slower, not the page. Three seconds until the next autosave become a
    // minute, so it can't cover the emptied save. Never 0: the game skips every frame of a clock that stands still.
    const now = performance.now.bind(performance);
    let base = 0, from = 0, rate = 1;
    performance.now = () => base + (now() - from) * rate;
    window.wmClock = (r) => { base = performance.now(); from = now(); rate = r; return true; };
    const real = indexedDB.open.bind(indexedDB), late = [];
    window.wmRealOpen = real;
    IDBFactory.prototype.open = function (...a) {
      if (!window.wmStalled) return real(...a);
      const out = {};
      late.push(() => { const q = real(...a); q.onsuccess = () => { out.result = q.result; out.onsuccess && out.onsuccess({ target: out }); }; });
      return out;
    };
    window.wmRelease = () => { window.wmStalled = false; late.splice(0).forEach((f) => f()); return true; };
  });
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
const hurt = (f) => f && f.boar && f.boar.parts.tusks < 44;
const same = (a, b) => a?.boar && b?.boar && ['pet', 'boar'].every((w) => Math.abs(a[w].hp - b[w].hp) < 0.001 && JSON.stringify(a[w].parts) === JSON.stringify(b[w].parts));
const pause = async () => { await tap(782, 37, 0); return until(() => shown('save'), 20000, 'the pause card'); };

await open();
await tap(593, 82, 0);            // FIGHT THE BOAR
await until(() => shown('fights').then((n) => n === 1), 30000, 'the fight to start');
for (let i = 0; i < 15 && !hurt(await kept()); i++) await tap(680, 265, 2500);      // STRIKE until one lands and is kept
if (!hurt(await kept())) bad.push('no strike landed');

if (what === 'kept') {
  await pause();
  await until(() => shown('save').then((t) => t === 'Saved.'), 30000, 'the card to say Saved.');
  await p.screenshot({ path: '/tmp/web_save_kept.png', timeout: 60000 });
  const now = await kept();
  await kill();
  await open();
  const cold = await kept();
  await tap(593, 82, 0);          // BACK TO THE BOAR: it stands still and saves again, so the browser shows what the game read
  await until(() => shown('save').then((t) => t === 'Saved.'), 40000, 'STILL FIGHTING to say Saved.');
  const back = await kept();
  if (!same(now, cold) || !same(now, back)) bad.push(`boar ${now?.boar?.hp} -> ${cold?.boar?.hp} -> ${back?.boar?.hp}`);
} else if (what === 'restart' || what === 'miss') {
  await pause();
  await until(() => shown('save').then((t) => t === 'Saved.'), 40000, 'a quiet start');
  await p.evaluate(() => { window.wmHold = true; });
  await tap(421, 168, 0);         // RESUME: it saves at once, and the browser stops with that save on its list
  await until(() => p.evaluate(() => window.wmHeld() > 0), 20000, 'a copy to be under way');
  await pause();
  await p.evaluate(() => window.wmClock(0.05));
  await tap(what === 'miss' ? 60 : 311, what === 'miss' ? 230 : 239, 0);        // START OVER, with that save still to be copied
  await until(() => shown('fights').then((n) => n === 2), 15000, 'START OVER to land');
  if (what === 'restart') {
    await until(() => shown('clear').then((t) => t === CLEARING), 15000, 'the new fight to say the old one is being cleared');
    if (!hurt(await kept())) bad.push('the browser had already let the old fight go, so this proves nothing');
  }
  if (!(await p.evaluate(() => window.wmGo()))) bad.push('no copy was under way, so this proves nothing');
  await until(() => kept().then((f) => f && !f.boar), 30000, 'the browser to hold the emptied save');
  await p.evaluate(() => window.wmClock(1));
  await until(() => shown('clear').then((t) => t === ''), 40000, 'the fight to stop saying it');
  await kill();
  await open();
  if (hurt(await kept())) bad.push('the fight you left came back');
} else if (what === 'stuck') {
  await pause();
  await until(() => shown('save').then((t) => t === 'Saved.'), 40000, 'a quiet start');
  await p.evaluate(() => { window.wmStalled = true; });
  await tap(311, 239, 0);         // START OVER
  await until(() => shown('fights').then((n) => n === 2), 15000, 'START OVER to land');
  await until(() => shown('clear').then((t) => t === CLEARING), 15000, 'the new fight to say the old one is being cleared');
  await until(() => shown('clear').then((t) => /isn't cleared yet/.test(t)), 45000, 'it to say that it is stuck');
  await p.screenshot({ path: '/tmp/web_save_stuck.png', timeout: 60000 });
  await p.evaluate(() => window.wmRelease());
  await until(() => shown('clear').then((t) => t === ''), 60000, 'it to stop saying so once the browser answers');
  if (hurt(await kept())) bad.push('it stopped saying so while the old fight was still there');
} else if (what === 'stalled') {
  await p.evaluate(() => { window.wmStalled = true; });
  const t0 = Date.now();
  await pause();
  const first = await shown('save');
  await until(() => shown('save').then((t) => /isn't keeping/.test(t)), 45000, 'the card to give up');
  const secs = (Date.now() - t0) / 1000;
  await p.screenshot({ path: '/tmp/web_save_stalled.png', timeout: 60000 });
  await p.evaluate(() => window.wmRelease());
  await nap(5000);
  const last = await shown('save');
  console.log(`first "${first}", gave up after ${secs.toFixed(0)} s, after the late answer "${last}"`);
  if (first !== 'Saving...' || secs < 18 || !/isn't keeping/.test(last)) bad.push('the card did not hold to its answer');
} else bad.push('kept, restart, stuck, stalled or miss?');

await c.close();
fs.rmSync(dir, { recursive: true, force: true });
console.log(bad.length ? 'WEB SAVE FAILED (' + what + ')\n  ' + bad.join('\n  ') : 'WEB SAVE PASS (' + what + ')');
process.exit(bad.length ? 1 : 0);
