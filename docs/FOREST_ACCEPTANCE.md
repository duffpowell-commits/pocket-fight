# Forest acceptance checks

## Evidence runs

Run from an isolated checkout with Godot 4.8. The regular `tools/autoplay.sh` still runs the existing wide flow and creator portrait check with the same filenames. Inspect both verbose logs for input reuse, leaked instances and resources at exit, even if the scene-release checks pass. Record exact counts and class names separately for each process.

A separate optional pass uses the same engine, Forest scene and input handlers. Choose a new output folder outside the checkout.

- `tools/autoplay.sh --forest-traces /path/to/new-traces` runs without a display. It checks state and input only.
- `tools/autoplay.sh --forest-film /path/to/new-films` needs the existing authorized display runner, FFmpeg and ffprobe. It writes silent MP4s, numbered originals, logs and one CSV row per frame. A missing or extra encoded frame fails the run. Review serially, with no competing renderer.

Each pass pairs LOW 390×844 portrait with FULL 1280×720 landscape. This pairing checks those configurations only. Each case uses a new temporary profile. Quality is pinned for reproducibility. Never report device speed from the 30 Hz simulation clock.

All takes are **scripted fixtures**. A saved hand-shaped fox/owl, positions and encounter times are seeded. The two carry cases inject a low-health finishing hit to select face or shoulder. The harness taps CARRY IT HOME on the actual result card and never uses SKIP. The other cases seed a prior loss after Old Moss yielded. The existing bot sends touch events through the fight pad. It must earn the win without an HP override and tap KEEP GOING.

1. Review each uninterrupted carry from the blow through the card, pickup, walk, dawn, complete fade, stitched scar and pullback. Check clear framing, correct side and location, hands and feet, no clipped body, no jump cut, one tally and one scar. A clear fade value alone cannot certify the shader.
2. In water check the otter tell, contact, dodge feedback, legs break, reward and reclaim. At night check the bat lane and SWOOP, dodge, wing counter, grounded response, reward and reclaim. Check cue clearance at phone scale. Compare each movie against its CSV and watch the portrait controls during combat.
3. Independently play from the title with an ordinary earned animal, find both encounters without seeding, lose and win back ground. Record real input separately. Repeat on an actual Android phone for performance and touch acceptance.

## Cold browser saves — separate gate

Use an approved private Web build of the exact source on a stable origin in a disposable browser profile. Record build SHA, Web archive and PCK hashes, browser version, orientation, profile label and origin. The Android APK and CI screenshots cannot satisfy this gate. If the exact Web build or a required failure control is unavailable, mark that row unverified. Do not edit real saves or storage permissions.

For each row record the before/after pet, draft, day, health, scars, flags, holder, powers, fights and wins. Capture on-screen status, elapsed time, version, epoch, revision and available request ID, byte count and storage acknowledgement. Inspect the versioned Forest note and IndexedDB /userfs FILE_DATA independently where available. Record hashes instead of private save contents. Close every tab and exit the browser process, then relaunch using the same profile and origin. Reopen twice to check idempotence. A title return or warm reload is insufficient.

| Case | Action | Expected after cold restart |
| --- | --- | --- |
| Baseline | Earn, keep, edit and save. Pause after walking. | Same pet, position and progression after Saved. |
| Migration | Open a known v1 save, earn a v2 checkpoint, then close an older tab last. | V2 wins over a later v1 file. No second migration or duplicated tally. |
| Interrupted result | Close on win before Continue, then separately after a loss and halfway through carry. | Win and power once, or next morning at home with one scar and the correct holder. |
| Reclaim | Retake lost territory, then repeat a victory. | Correct holder, single permanent upgrade, each result counted once. |
| Storage refusal | Use an authorized failure profile. Refuse the next ordinary note write after a committed checkpoint, then flush a late v1 tab. Repeat after reset. | No false Saved or tally advance. Last committed generation survives. |
| Delayed acknowledgement | Observe pending, the existing 20-second deadline, late or out-of-order acknowledgement and a subsequent successful save. | Stale replies cannot confirm a newer request. Distinguish a verified fallback note from IndexedDB durability. |
| Reset | Refuse the initial reset intent, then in separate trials close after confirmed intent and before each file clear completes. Restore normal storage and retry. | Refused intent preserves prior progress. Pending intent resumes or blocks with retry. No old pet or draft paired with erased progress, no inherited rewards after a fresh start. |
