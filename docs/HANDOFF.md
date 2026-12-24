# HANDOFF: Wildmade (repo pocket-fight)

Plain handoff for any coding AI (Claude, Grok, Codex...) or person. Duff, Nov 26, 2026: "keep logs
for another ai to build where you stop". Update this file in every PR. Rules and commands: AGENTS.md.
Design and history: CLAUDE.md, docs/PITCH.md, docs/DECISIONS.md. `NEXT_AI_HANDOFF.md` is old; ignore it.

## Current state (checked 2026-11-26, main `66342e5`)
- **Active again since Dec 22, 2026** (Duff): one blended pet as a phone test. Nothing else is being built. The Nov 30
  verdict date passed; new kill dates are Duff's call.
- The game: say what monster you want, watch it hatch, see what it can do. "The creator is the heart"
  (Duff, Nov 23). Godot 4.7.2 (4.7.x only), GDScript, built on godot-game-starter.
- On main: M0 foundation, M1 creator slice (#4), M1.1 test polish (#5), Godot 4.7.2 (#6), rule lock (#7).
- Live: APK on Releases -> `dev` -> `pocket-fight.apk`. No browser build (no Pages site).
- Open PRs: #2 (Nov 23, another AI's first prototype, draft). Superseded by the rebuild on the starter
  (its files are kept in docs/prototype/). Don't merge; leave it for Duff to close.

## Waiting on Duff
- The Nov 30 keep/kill verdict, after he plays the APK.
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
- Godot 4.7.2-stable Linux zip from GitHub releases -> `/usr/local/bin/godot`; fresh clone:
  `godot --headless --path . --import`. Once per clone: `git config core.hooksPath .githooks`.
- Before every push: `tools/test.sh` -> `TESTS PASS`, then `tools/autoplay.sh` -> `AUTOPLAY PASS`.
- Monster contact sheet: `tools/monster_sheet.gd` -> docs/renders/monster_sheet.png.

## Gotchas
- New part: add it to `PARTS` in `scripts/monster.gd` and draw it in `scripts/monster_view.gd`.
  New word: `WORDS`/`PHRASES` in monster.gd (a test checks each word points at a real part).
- `scripts/duel.gd` is rules only (tests and the bot play it); `fight.gd` draws it.
- Never force push, push to main, use `--no-verify`, add the `duff-ok` label, or make a signing key.

## Log (newest first)
- 2026-12-23 Claude: Duff's pick: use the fox, snake and owl pet as it is, with the fur, and stop sculpting. A phone on LOW graphics
  starts on LIGHT fur (6 layers), the others on FULL (10 or 16). Still open: which of the three faces, and the frame rate on a real
  phone, which nobody has measured. Test: `test_pet_low_graphics_gets_light_fur`.
- 2026-12-23 Claude: sixth pass, the folded wing. It was a slab, one height from end to end. Now it is deep and rounded over the shoulder and
  narrows to a point by the tail, with rows of feathers laid one over the next and a muscle at the root when it opens. About 2,550
  triangles a side. Three of three test readers preferred it to the old wing; the whole pet still scored 4 to 6 out of 10.
  Test: `test_pet_folded_wing_has_a_shoulder`.
- 2026-12-23 Claude: real fur, a trial waiting on Duff (fallback: a3ef376). Fox hair over the body and thighs, feathers only at the
  wing's root, scales only in the diamonds, the belly plates and the lower legs. The pet screen has a FUR button (OFF, LIGHT, FULL;
  `Pet.set_fur`); OFF draws no fur layers and shows hair painted on the skin. Same draw calls and triangles as a3ef376: the layers were
  already drawn, with nothing on them. `tools/pet_cost.gd` compares two builds on one machine; it is not a phone number.
  Tests: `test_pet_fur_turns_down`.
- 2026-12-23 Claude: fifth pass. The snake is a diamondback now: diamonds that touch down the spine and tail, a few small ones on the
  side, and wide belly plates from the throat to the hips (a band down the thigh had read as a tiger). Plain thighs. The tail tapers.
  The folded wing is rounder, sits higher, points at the tail and has no gap at its front edge. The leg test now cuts through the mesh
  instead of counting nearby points (it was off by chance); it still fails the straight legs of 887ea7a (1.22 to 1.25, needs 2.0).
- 2026-12-23 Claude: fourth pass. The folded wing is slimmer, wears the body's own coat where it starts (vertex colours baked into
  `wings.res`) and tucks its lower edge under side feathers that slip away when it opens. Smooth brow, lower and shorter neck, a wider
  and darker zigzag that runs onto the thighs, and the head's coat turns into the neck's over a longer stretch. Fixed: the open wing was
  drawn on top of the folded pose (blend shapes were added as offsets), so it opened the wrong shape; `build_part.gd` now marks them as
  whole poses. An old `wings.res` has to be rebuilt. About 38,700 triangles with wings. Test: `test_pet_wings_start_in_the_coat`.
- 2026-12-23 Claude: third pass on the pet, scored on the studio's seven-point blending guide. The fox owns the colours, the owl is a
  barred cape from face to wing shoulders, the snake is a dark scaled zigzag down the back and tail (no green). Legs have elbows, wrists and hocks, each length
  of leg follows its own bone, and a lifted foot trails instead of curling (`Pet._leg`). Neck and ears are shorter, so anything measured
  from the old pet's head or feet needs a second look. Same 32 bones, names and order. Tests: `test_pet_legs_have_joints`,
  `test_pet_has_one_palette`.
- 2026-12-23 Claude: the pet's shape was rebuilt before its coat (shoulder blades, chest, hips, thicker legs), the snake is a saddle
  pattern down the back, and wings are a part of their own (`scripts/pet_part.gd`, `tools/build_part.gd`, `wings.res`): two meshes on
  the chest bone, fold as blend shapes, `Pet.wings_on` / `spread()`. Bones, names and facing are unchanged.
- 2026-12-23 Claude: BLENDED PET is now fox + snake + owl, three versions (`assets/pets/fso_owl`, `fso_fox`, `fso_snake`); OTHER FACE
  steps through them so Duff can pick one. The pet screen is widescreen on a phone. A pet's stride now fits its own legs
  (`Pet._fit_stride`): the body sinks to reach, so blends with short legs don't slide. Pictures: `tools/face_shot.gd`, `tools/pet_shot.gd`.
- 2026-12-22 Claude: scope changed on Duff's go-ahead: blend animals into one pet, then take on the world (docs/PITCH.md,
  docs/DECISIONS.md).
- 2026-12-22 Claude: BLENDED PET look test: cat + snake + zebra as one animal, walks where you tap. Photos and licences:
  docs/REFERENCES.md. Pictures: `tools/pet_shot.gd`. Rebuild a pet: `tools/build_pet.gd`. The bake itself (Python + Blender)
  is not in the repo yet. Frame rate on a real phone is unknown until Duff tries it.
- 2026-11-26 Claude: wrote this file (handoff refresh across every project). No code changed.
