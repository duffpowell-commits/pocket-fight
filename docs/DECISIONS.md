# Decisions (newest first)

## 2026-12-22: blend animals into one pet
- **Duff's direction:** "blend animals together into a new animal for the game, one pet, you make it and take on the
  whole world after". Parts should not look like "cats taped to snakes glued to a zebra".
- **Duff's go-ahead (12:49 PM CT):** "Yes, go ahead", to five scope changes and one blended pet as a phone test. All
  five are in docs/PITCH.md: the one line, pillar 2, the loop, exploring + evolution in, animals instead of parts.
- **Why:** the build doesn't mix. In `Monster.from_text` a later animal word overwrites the earlier one, so
  "cat snake zebra" keeps nothing that only the cat had.
- **Pillar 2 changed on purpose.** "Looks are free" clashed with Duff's Nov 23 pick that body parts give moves.
- **Backbones only for now:** ant + horse failed in the look test. Insects need their own body plan.
- **Also asked for:** straighter eyes, and blends based on real animal photos. Only CC0 or public domain photos, each
  listed with its source and licence.
- **The pet test:** title -> BLENDED PET (`scenes/pet_test.tscn`). One skin on 32 bones, all motion from code
  (`scripts/pet_3d.gd`), fur as thin shells (6 / 10 / 16 by graphics tier) because real strands are far too heavy for a phone.
- **Orientation:** stays upright. Duff said the widescreen change waits for Wildmade.
- **Open:** the kill rules ran out Nov 30 and need new dates (Duff's call). KEYSTONE_PASS is still not set.

## 2026-11-23 (later): polish so the test is fair
- Duff said "continue" after the slice shipped. Read as: fix what would make the week's test
  unfair, not new features. QUEUE NEXT is untouched.
- **SNOUT part added** (Flat, Snout, Muzzle, Long) because the review showed a typed "dragon" and
  "wolf" came out with the same cat face. Animal words now set it. Old saves load with Flat; no
  save version bump, since `Monster.clean` fills any missing part.
- **MOVE is the 2nd tab**, HP is a real bar, the strike warning sits above the buttons.

## 2026-11-23: restart on the starter, creator first
- **Duff's calls:** pocket-fight is a side test with a one-week cap (Lethemoor stays active). The
  heart is the creator: making your own monster, by text or photo. Fights show it off.
- **Why restart:** main held only a README. The first plan and prototype sat on unmerged branches
  with no CI, no APK and no handoff file, so nothing was playable on a phone. godot-game-starter
  already had all of that, so the game was rebuilt on it and the old work kept in history + docs/prototype/.
- **Checked before replacing it:** the prototype parsed and its balance tool ran on Godot 4.6.3
  (PASS line; first mover won 62.6-68.6%, simultaneous turns drew about 30%), matching its README.
- **Cut for the test:** the Flooded Mill, the player-character creator, PvP. One creator has to be fun first.
- **Monsters are drawn by code**, not sprites: every part mix works at once and a look could be
  judged on day one. Real art can replace a part later inside monster_view.gd.
- **DESCRIBE works offline** with a word list. It says which words it missed instead of guessing.
  Photo input is not built: it needs a paid service, so it waits for Duff.
- **Fight number changed:** heavy strike 12 -> 15. At 12, tapping Attack every turn always won, so
  Guard and the signature move never mattered. A test now holds both ends: attack-only loses, smart play wins.
- **Open:** KEYSTONE_PASS secret; who the second tester is; whether photo input is worth paying for.

## 2026-11-24: Godot 4.7.2 for every game

- Duff: "Lets go 4.7 for all of our games." 4.7.2 is the latest stable; 4.7 adds a stable Godot Android Build Environment (GABE) for exporting from the phone, HDR output and AreaLight3D. CI `GODOT_VERSION`, `config/features` and the engine lines in AGENTS.md / standards moved from 4.6.3 to 4.7.2. Older entries below keep their original version numbers as history.
