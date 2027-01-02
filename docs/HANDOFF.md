# HANDOFF: Wildmade (repo pocket-fight)

Plain handoff for any coding AI (Claude, Grok, Codex...) or person. Duff, Nov 26, 2026: "keep logs
for another ai to build where you stop". Update this file in every PR. Rules and commands: AGENTS.md.
Design and history: CLAUDE.md, docs/PITCH.md, docs/DECISIONS.md. `NEXT_AI_HANDOFF.md` is old; ignore it.

## Private night encounter after the river
- From b126e625. On dry ground at night, start an attack within 3.5 m of the circling bat. Walking by and dodging are safe.
  Its SWOOP commits to the marked line for a 1.2 s wind-up, then lands low. Dodge sideways. DIVE targets the wing roots.
  Broken wings stop SWOOP for the fight. The grounded bat can still SHOVE. Disengage beyond 8 m when clear, or at dawn.
- First victory adds 2 damage to Forest DIVE. All bat numbers are provisional. The same two wings stay attached.
  Repeat bat and otter victories acknowledge the existing power. No stacking, new buttons, donors or changes to the narrator.
- Two optional flags in the existing v2 Forest payload, bat_won and bat_gone, default false. The bat returns at dawn.
  A loss can cede the Forest to the bat. Only beating that holder restores control. No change to save generation or reset.
- Review separately in a rendered build at LOW and FULL. Check the approach, wing fold, warning lane, physical contacts,
  portrait readability, loss carry and morning, then a cold browser restart. The existing autoplay and scar clip gates remain open.

## Private river encounter after the save correction
- Parent f1c4c2d8. Approach the swimming otter, wade within 3.5 metres and attack. Passing or dodging is safe.
  Fight along the water for CHARGE or across it for SPLASH. POUNCE stops CHARGE at the legs, STRIKE stops STRIKE at the neck,
  and DIVE stops SPLASH at the snout. SHOVE remains available. Get well clear of the bank or swim out of reach to disengage.
- The first win adds 1.5 to Forest STRIKE. Numbers and the engagement distance are provisional. No new donor or button.
  The existing swimmer and fighter use the same baked body. Check the turn, splash, attack contacts and HUD at LOW and FULL on a phone.
- The v2 Forest keeps otter_won and otter_gone (until dawn). Older saves default to neither. As with Old Moss, leaving mid-fight
  resets the opponent. A loss to the otter can cost the Forest after Old Moss yields. Beat the holder to reclaim it.
  Test a cold restart during the carry and after a win, plus refusal and reset, on a real browser. Keep every prior gate.
- At the river checkpoint the bat was still ambient. No changes to the narrator's lines, assets, other regions or the separate arena.

## Private Forest progression after Packet 6
- Local child of b93d365f. Review scars and walk-home first. The next playable step covers two permanent upgrades and one Forest to win back.
- The first boar improves POUNCE. Old Moss improves BITE and always yields for good. Defaults in brawl_tuning.gd are builder choices for testing.
  The result and pause sheets explain the changes. No extra moves, recipe edits, arena powers, narrator lines or new art.
- In forest_sim.gd, beaten and mine are permanent history. Use holds_forest() for current ownership. A boar win over the ruler takes the Forest,
  including the flowers, fireflies and animals giving way. Its defeat restores them. Old Moss keeps his rounds and his antlers stay at home.
- Store.FOREST_VERSION 2 adds lost_to in the same Forest file. A v1 Forest gets its powers from existing wins and begins without a claim.
  Only a Forest without a v2 record may import the previous browser note. Writes and START OVER touch only #2. Other file formats remain at 1.
  Web checks the staged file and reads back the exact #2 note before publishing the file, confirming the save or updating the tally.
  A v2 note beats a late v1 file. Within a game, the higher v2 revision wins before timestamps. A refused checkpoint can be retried.
  START OVER first records a pending reset with its own ID. The title checks it before loading a pet and resumes interrupted clears.
  On Web the interview waits for fresh IndexedDB confirmations for the draft, fight, pet and Forest and a verified completion note.
  Native keeps the intent in the Forest file while clearing the other three. Test quota refusal, reset and late writes in a cold browser.
- Test the actual scene at both detail levels, interrupt the carry, reopen and win the ground back. Confirm card text, pause, paw placement,
  the scar clip and browser cold start. Rendered autoplay and portrait, independent review and real play are required before promotion.
- Next after this step passes review are the water and dark encounters. No region beyond the Forest.

## Main baseline (2026-12-31)
- **Putting the whole game together** (Duff, Dec 24: "Start putting the pieces together please"). The locked scope doc's section 6 is the
  plan. One open pull request at a time, each one playable. Reviews: Codex on the code, Vig on the play.
- On main: widescreen, Godot 4.8, the boar fight with Duff's fox, snake and owl, bigger attacks and a rebuilt boar (#16). A merge to main puts out a public dev build.
- **The look is locked:** `docs/style-guide.md` and `scripts/look.gd`. The pet is `assets/pets/fso_owl`, the boar `assets/pets/boar`.
- Title: FIGHT THE BOAR, SPEED TEST (two animals, three amounts of detail), BLENDED PET, the old monster maker.
- The fight: `docs/BOAR_FIGHT.md`. Rules `brawl_rules.gd`, simulation `brawl_sim.gd` (no drawing), screen `brawl.gd`, bodies `beast.gd`.
- Tools that open the fight (`fight_film.gd`, `fight_shots.gd`) call `pretend()` first, so your own fight and tally stay as they are.

- **12 animals are shaped by hand (Dec 31, 2026)** and mix without averaging: `docs/HAND_SHAPED.md`. The quiz and the pet maker offer only those 12. Pets
  kept before (recipe version 1) keep their look. The public concept test (quiz, animal, myth maker, boar fight) is `scripts/concept.gd` and `tools/concept/web.sh`.
- **Logo and buttons (Dec 31, 2026):** the winged pet on the DO NOT PET sign. Planks and panels: `scripts/sign_box.gd`, `docs/style-guide.md`.

## Packet 6 · Private join on build 104

The first part of the Forest handoff from c366cec1 is adapted here. A loss saves tomorrow immediately.
CARRY IT HOME and SKIP reach the same morning. The optional forest.scars list remembers up to ten places.
Only a newly added scar gets a close-up. The camera follows its weighted skin vertex. Both generated skin
shaders and the baked pet use the same scar include. Claws and other hard parts keep their hit materials.

Check test_scars_stay, test_walk_home, test_scar_morning and test_hand_scars. The film fixture takes
`--pet=giraffe,fox --by=moss --part=neck --side=1` with tools/home_film.gd. Use isolated test data.
Full autoplay, a rendered hand-shaped scar clip for Duff, CI and independent source and play reviews remain gates.
The build size and developer menu work belong to a later packet.

## The Forest (on main)
- `scenes/forest.tscn`: `forest.gd` (the screen, extends `brawl.gd`), `forest_sim.gd` (rules, no drawing, extends `brawl_sim.gd`),
  `forest_map.gd` (the shapes: trees, grass, stream, home, the boar's bed), `forest_place.gd` (draws them, light by the hour, trees you can see
  through), `person.gd` (the plain stand-in for the player's avatar).
- Works: walk free, creep, hide in grass, the stream slows heavy animals, the boar grazes, dozes and notices, an ambush hurts more, a charge ends
  in a tree, day and night, sleep at home, losing means waking up at home, one save file (`user://forest.json`).
- A fight's result and the Forest's fight count are one write in that file. The tally (`user://brawl.cfg`) follows it: `_keep_count()` in `forest.gd`
  adds what's missing, now or on the next visit. A result that can't be saved says so on its card and is tried ten more times.
- In a browser the Forest's save also goes in the page's small storage, which has it at once (`Kept.hold()`), with its fingerprint in front. `_read()` in `forest.gd` takes
  that one if it's newer: the tab was closed before the file got there. One changed letter and it doesn't count. Every Forest save version has a name of its own there
  (`Kept.note()`), so when `FOREST_VERSION` goes up, read the old name once if you want what it held. Check it by hand with `tools/web_save_check.mjs tab`.
- `save_game.gd` never writes over a newer version's save unless it's safely put aside first; otherwise the save fails.
- Not in it yet: scars that stay, losing ground, powers, fights with the otter and the bat, the challenger, your pet growing up.
- Browser check: `tools/web_save_check.mjs forest`.

## The Forest's story, first piece (#22)
- `forest_story.gd`: every line the narrator says in the Forest and when. No drawing, saved in `user://forest.json`. Each line once, none in a fight.
  `narrator.gd` writes them on a strip of paper between the thumbs. Never let him mention the lens cap, the marks on the post or your pet's name.
- Old Moss is a body in `forest_sim.gd` (`moss`, `moss_mood`): round the treehouse, pushes the rope ladder back up, sits down under it. Sliders `moss_*`.
- Stand still in the tall grass there and the picture moves so he and the ladder are in the clear middle (`_past_the_grass()` in `forest.gd`), the clock out
  of the way. He takes a rung in both paws and stands up with it; the ladder waits until he has it (`_took`, `_moss_paws()`; `hold` in `pet_3d.gd` puts a paw on a spot in the world). Watch until he sits (`moss_watched`) and the narrator says nothing until you're home.
- Walk in on him: the roar, his name and the music. Nobody steers while he has the picture (`_steer()`), and `_best_side()` takes it from where no trunk or pet is in front of him. `_music()` keeps the fight's music on while anybody is after
  you, and a fight takes the narrator's strip away at once (`narrator.drop()`).
- The ladder is up, down, on his paws (`lifting`) or on its way down (`_ladder_falls()`), and on its way down it always gets there. Change any of it and
  `test_ladder_whatever_happens` interrupts him at random with the sliders moving.
- The marks on the post are in `forest_life.gd` (`CHILD`, `OTHER`). Pictures and films: `tools/story_shot.gd`, `tools/story_film.gd`. Tests: `tests/test_story.gd`.

## This branch: the Old Moss fight, and the Forest once it's yours
- `sim.boar` is whoever you're up against: the boar (`hog`), or Old Moss when you're by him. `brawl_sim.gd` asks `who`, `b.size` and the tuning for the rest,
  so another ruler is a move table in `brawl_rules.gd`, poses and hit spots in `beast.gd`, numbers in `brawl_tuning.gd` and a `ROOM` in `brawl_sim.gd`.
- Only `_against()` changes who you're up against, and only when `_can_face()` says so: a blow on its way keeps the one it was aimed at, down to the part.
- His moves: TOSS (antlers), SLAM (front legs), BELLOW (throat), and a SHOVE nothing stops. POUNCE goes for his legs, STRIKE for the throat, DIVE for the antlers.
  Slower than the boar and hits harder. He stays within `moss_leash` of his tree; leave it for `moss_lose_secs` and he lets you go, whole again. His wounds aren't saved.
- Beaten (`mine`): he lies down, his antlers come off for good, and after the card he gets up and goes on with his rounds, slower. The narrator says one of two things.
  Flowers come up, fireflies after dark, the antlers hang over the tent's door, the boar gets out of your way (`gives_way`) unless you start something, and the otter lets
  you near. All in `yours()` in `forest_place.gd`, `forest_life.gd` and `_think()`.
- The camera stands further back and lower for him (`_big` in `brawl.gd`). Films: `tools/moss_film.gd` (`--moves=1`, `--end=1`). Bot, 8 fights each: see DECISIONS.

## A new game starts with the interview (on main)
- Title: MEET YOUR ANIMAL (a new game) or THE FOREST, FIGHT THE BOAR, your animal's own screen, SETTINGS, MORE (START OVER lives there).
- `scenes/new_pet.tscn` + `new_pet.gd`: ten questions, the pet they lead to, the hand edit, colors, a name, KEEP. `NewPet.own = true` opens the
  pet you have: only its name, colors and moves can change. How the maker works: `docs/PET_MAKER.md`.
- `scripts/pets/my_pet.gd`: the kept pet, grown once and shared by the fight and the Forest. `loader.gd` grows it behind the LOADING card.
- `beast.gd`: `mouth_ahead()` stands each pet off by its own neck, low bodies stay above the ground. `tools/pet_sweep.gd` checks 49 pets.
- Not in it yet: a pet's own moves (Flatten, Ram...) are words only, every pet fights with BITE, POUNCE, STRIKE and DIVE. Hit spots
  are the first pet's sizes. Every narrator line is a draft that needs a writing review before it goes public.

## Baseline sequence, in order
1. Lasting scars and the walk home, powers from what you beat, lost ground, then fights with the otter and the bat.
2. The challenger, your pet grown up, and the one night as your myth (scope doc, section 6).
3. Each animal's own move, and a writing review of the quiz's narrator lines.
4. The studio mascot: the three-eyed fox is a rare cameo, never a pal. Duff OKs its art first (docs/MASCOT.md in godot-game-starter).

## Waiting on Duff
- His SPEED TEST card for the locked look, what the avatar looks like, and the narrator's lines after their writing review.

## Build and test (cloud sandbox)
- Godot 4.8-stable Linux zip from GitHub releases -> `/usr/local/bin/godot`; fresh clone:
  `godot --headless --path . --import`. Once per clone: `git config core.hooksPath .githooks`.
- Before every push: `tools/test.sh` -> `TESTS PASS`, then `tools/autoplay.sh` -> `AUTOPLAY PASS`.
- Monster contact sheet: `tools/monster_sheet.gd` -> docs/renders/monster_sheet.png.

## Gotchas
- New part: add it to `PARTS` in `scripts/monster.gd` and draw it in `scripts/monster_view.gd`.
  New word: `WORDS`/`PHRASES` in monster.gd (a test checks each word points at a real part).
- `scripts/duel.gd` is rules only (tests and the bot play it); `fight.gd` draws it.
- Never force push, push to main, use `--no-verify`, or make a signing key.

## Log (newest first)
- 2026-12-31 Claude: Old Moss can be fought, and the Forest changes once it's yours. Tests: `test_moss_fight`, `test_moss_yields`. Autoplay: `RUN PASS`, `YOURS PASS`.
- 2026-12-31 Claude: the Forest's story, first piece: the narrator, Old Moss's rounds, watching him or walking in on him, and what's cut into the post.
  Tests: `tests/test_story.gd` (each seen red on a broken copy). Autoplay: `NARRATOR PASS`, `WATCH PASS`, `OLD MOSS PASS`.
- 2026-12-30 Claude: WHO ARE YOU? and the player maker have an upright layout (a browser window can be held that way): all four in view, and the panel
  under the person instead of beside them (`upright()` in `who.gd`). Test: `test_player_maker_fits_upright`.
- 2026-12-30 Claude: the player maker, joined to main after the quiz. The rule tests run in parts at once (three since Dec 31, `PARTS` in `tests/run_tests.gd`):
  CI gives them 120 seconds and one Godot needed 119. A person takes a sixth of a second to leave their stance (`_rests` in `person.gd`), so a hand no
  longer jumps 14 cm in a frame. The camera test now also limits how long anything may be cut off in a row (Codex, PR 20).
- 2026-12-31 Claude: Vig's play of build 72. A trunk touching the pet's head left a strip of bark across it, because the dots stop 45 cm short. For the
  face and the player it's now asked of the whole trunk (`before_them()` in `see_through.gdshaderinc`): nearer than they are, and all of it opens;
  behind them, none of it. Autoplay counts the hidden pixels of the head behind a trunk: `FOREST TRUNK PASS` (7.8% before, 2.1% now).
- 2026-12-31 Claude: Vig's play of build 71. On a wide screen SLEEP TILL MORNING is beside PAUSE, above where the camera lets a head go (`_sleep_here()`).
  Trunks and leaves break up into dots in front of the pet's face and the player too (`see_c`, `see_d` in `see_through.gdshaderinc`; it was the
  chest and the tail). Test: `test_nothing_covers_a_face_at_home`.
- 2026-12-31 Claude: Vig's play of build 70. In the Forest the picture is of the two of you: your person walks on whichever side of the pet isn't between it
  and the camera (`_side` in `forest.gd`), keeps up, and `_hold()` keeps them in the way it keeps the boar in a fight (`_others()`). Stepping back in the
  row on WHO ARE YOU? threw legs 70 cm sideways: `pose()` gets a negative step there, and the easing ran away with it. Only the stride runs backwards now.
  Tests: `test_you_stay_in_the_picture_beside_your_pet`, `test_nobody_in_the_row_reaches_the_next`.
- 2026-12-31 Claude: Codex's review of the player maker. WHO ARE YOU? opens whatever the settings file holds for the player; turning the phone while
  it's open closes the four up or spreads them out; a script error in either half of the rule tests, a missing test or a half that stops early is a
  failure (`tools/test_the_tests.sh` breaks a copy on purpose to check that -> TEST THE TESTS PASS).
- 2026-12-30 Claude: Vig's play of build 59: in some blows the snake's tail left the screen, or its head went behind the boar's health. `_hold()` in
  `brawl.gd` has the last word after `_room_for()`: every bone of the pet, and the end of its tail, stays on the screen, below the health and clear of
  the buttons. Tests: `test_a_leap_stays_in_the_picture`, `test_long_pet_stays_on_screen_in_every_blow`. Also from Vig's console: the Forest let go of
  the screen too late when you left it, and a sliver of a button's wait couldn't be drawn. Your person breaks up into dots when they walk between
  your pet and the camera (`Person.open_to`), like a tree.
- 2026-12-30 Claude: a frame is split into even steps for the fight (`brawl.gd` `_process`). A leftover sliver of a step used to turn a bite into a speed
  of thousands of metres a second and throw the pet up to 45 m. Test: `test_uneven_frames_never_fling_your_pet`.
- 2026-12-30 Claude: Vig's play of build 64: upright or with a long pet the camera never comes in for a trunk now, walking too, and nothing widens the lens
  instead. `_hold()` counts the animal round each bone (`FLESH`), keeps it above the buttons on an upright screen, and stands back until the boar fits
  from snout to rump. `test_a_real_fight_stays_in_the_picture` walks through the trees and fights on both screens.
- 2026-12-30 Claude: Vig's play of build 62: in a fight the camera no longer comes in for a trunk behind it (`_free` in `forest.gd`), upright it goes
  round sooner and looks more along the line to a boar far off, and the room your pet leaves goes to the boar. The tent, the film camera and the
  treehouse break up into dots like the trees (`see_past` in `forest_place.gd`). Tests: `test_a_real_fight_stays_in_the_picture`,
  `test_nothing_tall_hides_your_pet`.
- 2026-12-29 Claude: the Forest on build 53 (GPT's join of the saved Forest branch), plus what its review found: how a fight ended is saved the
  moment it ends (a loss is the morning after), so closing the app can't bring the fight back or count it twice; a save from a newer version is
  put aside, not written over. Also: a pet landing on the boar slides off it. It used to jump up to 1.7 m away for one frame and back.
- 2026-12-24 Claude: fixes from the review of #17: GRAPHICS changed in the pause card reaches both animals at once, a new fight starts at the
  detail you picked, and a drop in detail during the frozen moment of a hit keeps the flash.
- 2026-12-24 Claude: CI films 12 s of the boar fight for the download page's clip (`_record_clip` in autoplay.gd). It replaces the starter's
  yellow test figure there once this is merged to main, not before.
- 2026-12-24 Claude: the locked look on the new fox, the boar and the field; fur is gone. Bigger attacks and a rebuilt boar (#16).
- 2026-12-24 Claude: the rule tests save in a folder of their own (`WildmadeTests`), however they're started, so they never open a player's
  files. The downed-pet test now also proves each second blow reaches the pet when nothing keeps it safe.
- 2026-12-24 Claude: bigger attacks, a rebuilt boar, and the fixes from the second review of #16: restarts leave nothing behind, tools keep to
  their own save, and tests for a pet hit while it is down, a save in mid-throw, strike distance and the boar's cost.
- 2026-12-24 Claude: the pet Duff picked is in the boar fight (see docs/DECISIONS.md), with its own screen (WINGS, FUR). #14's branch is joined in, without its two other faces: Duff picked this one.
- 2026-12-23 Claude: widescreen, Godot 4.8, speed test, the boar fight, the fox-snake-owl in the game.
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
  docs/DECISIONS.md). No game code changed. Next: one blended pet as a phone test, on its own PR.
- 2026-11-26 Claude: wrote this file (handoff refresh across every project). No code changed.
