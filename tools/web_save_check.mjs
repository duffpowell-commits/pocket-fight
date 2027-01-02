// Plays the browser build by touch and checks what survives a hard kill of the whole browser.
//   npm i playwright@1.66.1 @sparticuz/chromium@131.0.1   (outside the repo), serve the web export, then:
//   node web_save_check.mjs kept URL       the pause card says "Saved.", the browser is killed, and the same wounds come back
//   node web_save_check.mjs restart URL    START OVER in the middle of a save: no failed copy, the new fight says the old one is
//                                          still being cleared until the browser has let it go, and then it's gone for good
//   node web_save_check.mjs stuck URL      START OVER while the storage never answers: the new fight says it isn't cleared yet
//   node web_save_check.mjs lag URL        the browser stays five seconds behind while the fight goes on saving every three: the new fight stops
//                                          saying it once it has taken the old one's place, and not before
//   node web_save_check.mjs title URL      START OVER, TITLE and back in while the browser is still copying: all three say it, and it clears
//   node web_save_check.mjs again URL      a boar on its last legs (health under 1), beaten by touch: the end card and FIGHT AGAIN
//   node web_save_check.mjs quiet URL      START OVER when the browser already holds the last save and no autosave follows: the old fight still goes
//   node web_save_check.mjs end URL        a fight won by touch, and then nobody touches the end card: it settles on "Saved.", and the fight is gone
//   node web_save_check.mjs lose URL       the other way round: a pet on its last legs that stands still. The card has to say lost, or "won" proves nothing
//   node web_save_check.mjs stalled URL    storage that never answers: the card gives up by the clock, and a late answer can't change it
//   node web_save_check.mjs forest URL     a new game: the interview, a pet of your own and a walk in the Forest. The browser is killed, and the same
//                                          pet is back where it stood, at the same hour
//   node web_save_check.mjs tab URL        the same walk while the browser puts nothing away, and then the tab is closed: you still come back where you were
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
const BOAR = [479, 185], FOREST = [593, 114];       // the title's buttons
const CLEARING = 'Clearing the last fight...';
let c, p;
const bad = [];
const nap = (ms) => new Promise((r) => setTimeout(r, ms));
const tap = async (x, y, ms = 1500) => { await p.touchscreen.tap(x * K, y * K); await nap(ms); };

// What the browser itself has kept, not what the game thinks: null = no file, {} = emptied, else the saved fight.
const file = (at) => p.evaluate((file) => new Promise((r) => {
  const o = window.wmRealOpen('/userfs');
  o.onsuccess = () => {
    const q = o.result.transaction('FILE_DATA').objectStore('FILE_DATA').get(file);
    q.onsuccess = () => { o.result.close(); r(q.result ? new TextDecoder().decode(q.result.contents) : null); };
  };
}), at).then((t) => (t === null ? null : t === '' ? {} : JSON.parse(t)));
const kept = () => file(FILE).then((d) => d && (d.fight || {}));
const mine = () => file(FILE.replace('boar_fight', 'pet')).then((d) => (d?.names ? JSON.stringify([d.names, d.lead, d.fight, d.colors]) : null));
const woods = () => file(FILE.replace('boar_fight', 'forest')).then((d) => d?.forest);
const apart = (a, b) => (a?.pet && b?.pet ? Math.hypot(a.pet.x - b.pet.x, a.pet.z - b.pet.z) : NaN);
const shown = (name) => p.evaluate((n) => (window.wmShown || {})[n], name);
const until = async (test, ms, name) => {
  for (const t = Date.now(); Date.now() - t < ms; await nap(100)) { const v = await test(); if (v) return v; }
  bad.push('waited too long for: ' + name + '. On screen: ' + JSON.stringify(await p.evaluate(() => window.wmShown || {})));
  return null;
};
const open = async (first, arg) => {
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
    // wmBehind: the browser keeps each file as it was that many milliseconds ago, so it never has the newest autosave.
    const put = IDBObjectStore.prototype.put, past = {};
    IDBObjectStore.prototype.put = function (v, key) {
      if (!v?.contents) return put.call(this, v, key);
      const then = Date.now(), all = (past[key] ||= []);
      all.push([then, { ...v, contents: v.contents.slice() }]);
      return put.call(this, window.wmBehind ? (all.findLast((e) => e[0] <= then - window.wmBehind) || all[0])[1] : v, key);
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
  if (first) {                    // on a page of the same site without the game on it, so the storage is only ours
    await p.goto(new URL('index.png', url).href);
    await p.evaluate(first, arg);
  }
  await p.goto(url);
  await nap(6000);
  await tap(421, 353, 2500);      // Skip splash
  await tap(774, 46, 2500);       // SKIP
};
// In the browser's own copy of the fight, one of the two is left hanging by a thread.
const weak = ([file, boar, pet]) => new Promise((r) => {
  const o = indexedDB.open('/userfs');
  o.onsuccess = () => {
    const s = o.result.transaction('FILE_DATA', 'readwrite').objectStore('FILE_DATA');
    s.get(file).onsuccess = (e) => {
      const f = e.target.result, d = JSON.parse(new TextDecoder().decode(f.contents));
      d.fight.boar.hp = boar;
      d.fight.pet.hp = pet;
      s.put({ ...f, timestamp: new Date(), contents: new TextEncoder().encode(JSON.stringify(d)) }, file).onsuccess = () => { o.result.close(); r(); };
    };
  };
});
const kill = async () => {
  try { execSync(`pkill -9 -f ${dir}`); } catch (e) { /* pkill reports the process it killed */ }
  await nap(1500);
  for (const f of ['SingletonLock', 'SingletonCookie', 'SingletonSocket']) fs.rmSync(`${dir}/${f}`, { force: true });
};
// Forget what was last shown, so that only a screen that says it anew counts.
const fresh = (name) => p.evaluate((n) => { delete (window.wmShown || {})[n]; return true; }, name);
const hurt = (f) => f && f.boar && f.boar.parts.tusks < 44;
const same = (a, b) => a?.boar && b?.boar && ['pet', 'boar'].every((w) => Math.abs(a[w].hp - b[w].hp) < 0.001 && JSON.stringify(a[w].parts) === JSON.stringify(b[w].parts));
const pause = async () => { await tap(782, 37, 0); return until(() => shown('save'), 20000, 'the pause card'); };

// It stands still and strikes, so on a very slow machine the boar can win before a strike lands. Then a fresh browser tries again.
for (let go = 0; !['forest', 'tab'].includes(what) && go < 4 && !hurt(await (go ? kept() : null)); go++) {
  if (go) { console.log('the boar won before a strike landed, once more'); await kill(); fs.rmSync(dir, { recursive: true, force: true }); }
  await open();
  await tap(...BOAR, 0);          // FIGHT THE BOAR
  await until(() => shown('fights').then((n) => n === 1), 30000, 'the fight to start');
  for (let i = 0; i < 15 && !hurt(await kept()) && !(await shown('save')); i++) await tap(680, 265, 2500);      // STRIKE until one lands and is kept
}
if (!['forest', 'tab'].includes(what) && !hurt(await kept())) bad.push('no strike landed');

if (what === 'kept') {
  await pause();
  await until(() => shown('save').then((t) => t === 'Saved.'), 30000, 'the card to say Saved.');
  await p.screenshot({ path: '/tmp/web_save_kept.png', timeout: 60000 });
  const now = await kept();
  await kill();
  await open();
  const cold = await kept();
  await tap(...BOAR, 0);          // BACK TO THE BOAR: it stands still and saves again, so the browser shows what the game read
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
} else if (what === 'lag') {
  await pause();
  await until(() => shown('save').then((t) => t === 'Saved.'), 40000, 'a quiet start');
  await p.evaluate(() => { window.wmBehind = 5000; });
  await tap(311, 239, 0);         // START OVER
  await until(() => shown('fights').then((n) => n === 2), 15000, 'START OVER to land');
  await until(() => shown('clear').then((t) => t === CLEARING), 15000, 'the new fight to say the old one is being cleared');
  let gone = 0, quiet = 0, saves = new Set();
  for (const t = Date.now(); Date.now() - t < 75000 && !(quiet && saves.size > 1); await nap(250)) {
    const said = await shown('clear'), f = await kept();         // in this order: what it said was true a moment later too
    if (!hurt(f)) { gone ||= Date.now(); if (f.time) saves.add(f.time); }
    if (said === '') { quiet ||= Date.now(); if (hurt(f)) { bad.push('it stopped saying so while the old fight was still there'); break; } }
  }
  console.log(`gone from the browser, and the fight ${quiet ? `stopped saying so ${((quiet - gone) / 1000).toFixed(1)} s later` : 'never stopped saying so'}; ${saves.size} later saves landed`);
  if (!gone || !quiet || quiet - gone > 12000) bad.push('it went on saying so after the old fight was gone');
  if (saves.size < 2) bad.push('too few saves landed, so this proves nothing about a fight that goes on');
} else if (what === 'title') {
  await pause();
  await until(() => shown('save').then((t) => t === 'Saved.'), 40000, 'a quiet start');
  await p.evaluate(() => { window.wmHold = true; });
  await tap(311, 239, 0);         // START OVER
  await until(() => shown('fights').then((n) => n === 2), 15000, 'START OVER to land');
  await until(() => shown('clear').then((t) => t === CLEARING), 15000, 'the new fight to say the old one is being cleared');
  await nap(5000);                // autosaves
  await pause();
  await fresh('clear');
  await tap(311, 304, 0);         // TITLE, which saves on the way out
  await until(() => shown('clear').then((t) => /clear/i.test(t)), 30000, 'the title to say it');
  await p.screenshot({ path: '/tmp/web_save_title.png', timeout: 60000 });
  await nap(2000);
  await fresh('clear');
  await tap(...BOAR, 0);          // BACK TO THE BOAR: a new scene, so its count starts at one again
  await until(() => shown('fights').then((n) => n === 1), 30000, 'the fight to come back');
  await until(() => shown('clear').then((t) => /clear/i.test(t)), 15000, 'the fight you come back to to say it');
  if (await shown('save') === 'Saved.') bad.push('it called a save kept that was still on its way');
  if (!hurt(await kept())) bad.push('the browser had already let the old fight go, so this proves nothing');
  await p.evaluate(() => window.wmGo());
  await until(() => shown('clear').then((t) => t === ''), 40000, 'it to stop saying so');
  if (hurt(await kept())) bad.push('it stopped saying so while the old fight was still there');
  await until(() => shown('save').then((t) => t === 'Saved.'), 40000, 'the card to say Saved.');
  await kill();
  await open();
  if (hurt(await kept())) bad.push('the fight you left came back');
} else if (what === 'again' || what === 'end' || what === 'lose') {
  await pause();
  await until(() => shown('save').then((t) => t === 'Saved.'), 40000, 'a quiet start');
  await kill();
  const loser = what === 'lose' ? 'pet' : 'boar';
  await open(weak, [FILE, loser === 'boar' ? 0.4 : 250, loser === 'boar' ? 60 : 0.4]);
  await tap(...BOAR, 0);          // BACK TO THE BOAR
  await until(() => shown('save').then((t) => t === 'Saved.'), 40000, 'STILL FIGHTING to say Saved.');
  const low = (await kept())[loser].hp;
  if (low !== 0.4) bad.push('health under 1 came back as ' + low);
  await tap(421, 168, 1500);      // RESUME
  await p.evaluate((h) => { window.wmHold = h; }, what === 'again');
  await fresh('clear');
  if (what === 'lose') await until(() => shown('clear').then((t) => t !== undefined), 90000, 'the boar to win against a pet that stands still');
  else for (let i = 0; i < 40 && await shown('clear') === undefined; i++) await tap(...(i % 2 ? [782, 325] : [680, 265]), 1200);      // BITE, STRIKE
  if (await shown('clear') === undefined) bad.push('the last blow never landed');      // on a fast browser it's said and gone between two looks
  await until(() => shown('over').then((o) => o !== undefined), 30000, 'the end card');
  const over = await shown('over'), want = what === 'lose' ? 'lost' : 'won';
  if (over !== want) bad.push(`the end card says ${over}, and this fight was ${want}`);
  if (what !== 'again') {
    await until(() => shown('save').then((t) => t === 'Saved.'), 40000, 'the end card to settle');
    if (await shown('clear') !== '') bad.push('it still says the old fight is there');
    if ((await kept())?.boar) bad.push('it says Saved. while the old fight is still there');
    await kill();
    await open();
    if ((await kept())?.boar) bad.push('the fight you finished came back');
  } else {
    await until(() => shown('save').then((t) => t === 'Saving...'), 15000, 'the end card to wait for the browser');
    await p.screenshot({ path: '/tmp/web_save_again.png', timeout: 60000 });
    for (let y = 150; y < 340 && await shown('fights') !== 2; y += 15) await tap(421, y, 1500);       // FIGHT AGAIN, wherever the story leaves it
    await until(() => shown('fights').then((n) => n === 2), 15000, 'FIGHT AGAIN to land');
    if (await shown('clear') !== CLEARING && !/isn't cleared yet/.test(await shown('clear'))) bad.push('the next fight says nothing about the one that is still there');
    if (!(await kept())?.boar) bad.push('the browser had already let the old fight go, so this proves nothing');
    await p.evaluate(() => window.wmGo());
    await until(() => shown('clear').then((t) => t === ''), 40000, 'it to stop saying so');
    const left = await kept();
    if (left?.boar?.hp < 1) bad.push('it stopped saying so while the old fight was still there');
  }
} else if (what === 'quiet') {
  await pause();
  await until(() => shown('save').then((t) => t === 'Saved.'), 40000, 'a quiet start');
  await nap(3000);
  await p.evaluate(() => window.wmClock(0.05));      // the new fight's first autosave is a minute away
  await tap(311, 239, 0);         // START OVER
  await until(() => shown('fights').then((n) => n === 2), 15000, 'START OVER to land');
  await until(() => kept().then((f) => f && !f.boar), 30000, 'the browser to let the old fight go');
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
} else if (what === 'forest' || what === 'tab') {
  await open();
  const page = (want) => until(() => shown('page').then((t) => t === want), 40000, 'the page ' + want);
  await tap(...FOREST, 0);                       // MEET YOUR ANIMAL, in the same place
  for (let i = 0; i < 10; i++) { await page('ask ' + i); await tap(623, 85, 0); }      // the first answer, ten times
  await page('meet 10');
  const t0 = Date.now();
  await until(() => shown('grown').then((n) => n === 1), 90000, 'your pet to stand there');
  console.log(`grown ${((Date.now() - t0) / 1000).toFixed(1)} s after the last answer`);
  await p.screenshot({ path: '/tmp/web_save_pet.png', timeout: 60000 });
  await tap(626, 338, 0); await page('edit 10');      // FINAL CHECK
  await tap(626, 338, 0); await page('sure 10');      // THIS IS MY ANIMAL
  await tap(626, 225, 0); await page('done 10');      // KEEP IT
  const pet = await until(mine, 40000, 'the pet to be kept');
  await tap(626, 275, 0);                        // GO
  const start = await until(woods, 40000, 'the Forest to be kept');
  const note = () => p.evaluate(() => Object.entries(localStorage).find(([k]) => /^wildmade:.*forest.*#2$/.test(k))?.[1]).then((t) => t && JSON.parse(t.slice(t.indexOf('\n') + 1)).forest);
  if (what === 'tab') await p.evaluate(() => { window.wmHold = true; });
  const cdp = await p.context().newCDPSession(p);
  const finger = (type, x, y) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x: x * K, y: y * K, id: 1 }] });
  await finger('touchStart', 105, 285);          // the stick, pushed to the left and held
  await finger('touchMove', 60, 285);
  await until(() => (what === 'tab' ? note() : woods()).then((f) => apart(start, f) > 1.5), 60000, 'your pet to walk');
  await finger('touchEnd');
  await nap(4000);
  await pause();
  if (what === 'tab') await until(() => shown('save').then((t) => t === 'Saving...'), 40000, 'the card to say Saving...');
  else await until(() => shown('save').then((t) => t === 'Saved.'), 40000, 'the card to say Saved.');
  await p.screenshot({ path: '/tmp/web_save_forest.png', timeout: 60000 });
  const now = await (what === 'tab' ? note() : woods());
  if (what === 'tab') {
    if (!(apart(now, await woods()) > 1)) bad.push('the browser had it all along: this proves nothing');
    await p.close();
    await c.close();
  } else await kill();
  await open();
  if (await mine() !== pet) bad.push('it is not the same pet: ' + pet + ' -> ' + await mine());
  if (what !== 'tab' && JSON.stringify(await woods()) !== JSON.stringify(now)) bad.push('the browser lost some of the walk');
  await tap(...FOREST, 0);
  await until(() => shown('day').then((n) => n === 1), 60000, 'the Forest to open');
  await fresh('save');
  await pause();
  await until(() => shown('save').then((t) => t === 'Saved.'), 40000, 'the Forest you come back to to say Saved.');
  const back = await woods();
  console.log(`walked ${apart(start, now)?.toFixed(1)} m, came back ${apart(now, back)?.toFixed(2)} m from there, ${now?.forest?.hour?.toFixed(2)} h -> ${back?.forest?.hour?.toFixed(2)} h`);
  if (!(apart(now, back) < 0.6) || !(back.forest.hour >= now.forest.hour && back.forest.hour < now.forest.hour + 1.5) || back.forest.day !== now.forest.day) bad.push('you came back somewhere or some time else');
} else bad.push('forest, tab, kept, restart, stuck, lag, title, again, quiet, end, lose, stalled or miss?');

await c.close();
fs.rmSync(dir, { recursive: true, force: true });
console.log(bad.length ? 'WEB SAVE FAILED (' + what + ')\n  ' + bad.join('\n  ') : 'WEB SAVE PASS (' + what + ')');
process.exit(bad.length ? 1 : 0);
