# HANDOFF: Wildmade (repo pocket-fight)

Plain handoff for any coding AI (Claude, Grok, Codex...) or person. Duff, Nov 26, 2026: "keep logs
for another ai to build where you stop". Update this file in every PR. Rules and commands: AGENTS.md.
Design and history: CLAUDE.md, docs/PITCH.md, docs/DECISIONS.md. `NEXT_AI_HANDOFF.md` is old; ignore it.

## Current state (2026-12-23, branch `duff/project-thread-cjb131`)
- **Active again.** Duff locked the full game scope on Dec 22, 2026, in widescreen. This branch is the fight test: your pet
  against one boar. Read docs/BOAR_FIGHT.md. Nothing merges to main without Duff's own yes: a merge puts out a public build.
- Godot 4.8, widescreen (1280x720 base, UI canvas 960x540), GDScript, Compatibility renderer.
- Title: FIGHT THE BOAR, SPEED TEST (two furred animals, FPS), BLENDED PET (look at the pet), the old monster maker.
- The pet is `assets/pets/fso_owl` (fox, snake and owl), set in one place: `folder` in `scripts/pet_3d.gd`.
- Dec 23, night: fixed the stick staying pushed into the next fight when it was let go over the result card (Codex, PR #12).
- Next: Duff plays the test app. If the fight is fun, the Forest (scope doc, section 6). If not, only the fight gets worked on.
- PR #11 (scope words in PITCH.md) is joined into this branch, so its words and this fight land together.
- Kill dates from November have passed; new ones are Duff's call. PR #2 is the first prototype, superseded: Duff closes it.

## Waiting on Duff
- His FPS number from SPEED TEST, and whether the boar fight is fun.
- The `KEYSTONE_PASS` repo secret (docs/SIGNING.md). Until then CI signs with a throwaway key and a
  properly signed build later needs an uninstall first.

## If Duff keeps it: next steps, in order
1. Studio mascot: the three-eyed fox is a rare cameo in every game, never a pal, never game-ruining;
   Duff OKs the art on a card first. Copy `docs/MASCOT.md` from godot-game-starter and plan this game's cameo.
2. 8.5 rule: write what it takes to reach an 8.5/10 blind first-timer review, get Duff's OK on one
   card, build it in one pass. Blind reviews only when Duff asks.
3. QUEUE.md NEXT #1 (photo to monster) needs Duff's OK on a paid image service first.
4. Copy the web export job from godot-game-starter (#26) for an iPhone browser build.

## Build and test (cloud sandbox)
- Godot 4.8-stable Linux zip from GitHub releases -> `/usr/local/bin/godot`; fresh clone:
  `godot --headless --path . --import`. Once per clone: `git config core.hooksPath .githooks`.
- Before every push: `tools/test.sh` -> `TESTS PASS`, then `tools/autoplay.sh` -> `AUTOPLAY PASS`.
- Monster contact sheet: `tools/monster_sheet.gd` -> docs/renders/monster_sheet.png.

## Gotchas
- New part: add it to `PARTS` in `scripts/monster.gd` and draw it in `scripts/monster_view.gd`.
  New word: `WORDS`/`PHRASES` in monster.gd (a test checks each word points at a real part).
- `scripts/duel.gd` is rules only (tests and the bot play it); `fight.gd` draws it.
- Never force push, push to main, use `--no-verify`, add the `duff-ok` label, or make a signing key.

## Log (newest first)
- 2026-12-23 Claude: widescreen, Godot 4.8, speed test, the boar fight, the fox-snake-owl in the game.
- 2026-12-22 Claude: scope changed on Duff's go-ahead: blend animals into one pet, then take on the world (docs/PITCH.md,
  docs/DECISIONS.md). No game code changed. Next: one blended pet as a phone test, on its own PR.
- 2026-11-26 Claude: wrote this file (handoff refresh across every project). No code changed.
