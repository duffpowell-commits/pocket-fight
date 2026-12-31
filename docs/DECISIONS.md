# Decisions (newest first)

## 2026-12-31: animals you can name, a public test, and the logo
- **Duff:** "Let's revise to give animals distinct features, but try and retain their overall cool appeal", then "Build the 12". Every part of a mix is grown
  whole by the animal that gives it; nothing is averaged. The other 36 animals wait: they still exist for old pets, but the quiz and the maker don't offer them.
- **The quiz was balanced again for 12.** Every possible run played: each animal leads 7 to 11 percent of them.
- **Duff:** "Just the personality test and creating your own animal", and "Give them the boar fight too". That's the concept test. It has its own saves, no dev menu,
  no updater, and says a full game is on the way. Where and when it goes public is his decision.
- **Logo:** Duff picked "B, winged pet on the sign". It replaces Londrina Solid with Grandstander and National Park. DO NOT PET is part of the logo, so the title
  has no line under it.
- **A peacock's fan closes in a fight** (builder's pick): open, it hid the boar. It goes up again when you win.

## 2026-12-31 (later): Old Moss fights, and the Forest is yours
- **Four moves, and breaking a part stops one of them:** SHOVE (always there), TOSS (antlers), SLAM (legs), BELLOW (throat).
- **He's slower than the boar and hits harder.** 320 health against your pet's own, with long wind-ups you can read.
- **Beaten, not killed.** He yields, his antlers stay off, and he goes back to his round. He never fights you again.
- **What changes in the Forest once it's yours** (builder's picks): flowers by day, fireflies by night, the other animals give way,
  and his antlers hang at home.
- **He only counts as who you're fighting inside 9 metres.** Further off, the boar is the one you meet.
- **Bot, 8 fights each:** one that dodges well won 8 (47 s, 93% health left), an average one won 6 (38 s, 38% left), one that only
  taps BITE won none. Whether a person finds that fair is Duff's call after playing.
- **Not here yet:** scars that stay, the walk home, taking a power from him, and losing ground.

## 2026-12-31: the story starts, in the Forest
- **Duff:** "Ok, sounds like its time to add the story to wildmade". The story itself was locked on Dec 22 (scope doc, sections 3, 5 and 6).
- **He writes, he doesn't talk.** Captions on paper, whatever the Subtitles setting says, because there's no voice. A recorded one would be Duff's decision.
- **Every line once.** Almost no words, so nothing repeats: a second boar gets a second line and a third gets none.
- **Watching costs you nothing and nobody suggests it.** The tall grass by the treehouse was already there. The reward is that he stops talking.
- **Old Moss isn't killed when he's beaten** (builder's pick, for the next piece): he still does the last thing his person taught him.

## 2026-12-24 (2:35 PM CT): one animal's colors, all over the pet
- **Duff:** "We just need to figure out how to make the colors more cohesive to the overall animal once that's chosen. The scaly snake tail
  being green stands out." Shown three ways: "1, all over". And: "customizable at the pet screen", which comes with the pet maker.
- So the fox's snake tail and owl parts are painted in the fox's colors, with their scales and bars still showing. The rule is in
  `docs/style-guide.md`. It replaces the green tail that never reached main. Test: `test_pet_wears_the_leaders_colors`.

## 2026-12-24 (1:47 PM CT): the art style is locked, and the game gets put together
- **Duff:** "Lock that in to theres our art style for the game", about look number 6: cartoon colour, tattoo dots, brush lines, glass wings
  and gold where animals meet. "Yes, keep the gold" about the wild boar. The rules are in `docs/style-guide.md`.
- **It replaces the fur.** Fur drew the body another 6 to 16 times; the look draws it once, plus an outline. The FUR button and the speed
  test's three amounts of fur are now three amounts of DETAIL.
- **The new fox** (Duff asked for a resculpt at 1:06 PM) replaces the first one, with a snake tail. Its hit spots were measured again.
- **Broken parts** are inked raw red with scratches, and the hit flash reaches the wings now.
- **Duff, 1:47 PM:** "Start putting the pieces together please". Order: the attacks, this look, a playable Forest, scars and powers with the
  otter, the bat and Old Moss, then the pet maker and the quiz. One open pull request at a time, each one playable.

## 2026-12-24 (later): attacks you can feel, and a boar that looks like one
- **Duff, Dec 24, 11:40 AM CT:** "I like where this is headed, animals still need some maintenance looks wise, I want more
  dramatic and realistic attacks, and the players avatars should be visible too". Asked whether his avatar should walk with the
  pet and stand by its fights: "Yes, add it" (11:41 AM). The avatar is in scope and not built; its look is still open.
- **Bodies give way where they're hit** (a spring on the trunk, turn and neck in `scripts/beast.gd`). A tusk hook throws your pet
  once over (`tossed`), a charge rolls it (`bowled`), and it can't be hit again until it's up. Heavy blows get slow motion and
  the camera leans in. Every number has a slider.
- **The white flash is down by half.** Painting the whole animal white is what made a hit look fake.
- **The boar was built again:** straight pig legs on split hooves with a heel joint, a flat snout, a thin tail with a tassel and a
  grizzled coat. Shaped by hand, no photo yet. Its hit spots were measured again on the new body.
- **A dive stays on screen**, and dives and strikes are aimed from where the paws and the neck really are.

## 2026-12-24: the pet Duff picked goes into the boar fight
- **Duff, Dec 23:** use the fox, snake and owl pet as it is, with the fur (9:04 PM CT). Asked which pet goes in the fight:
  "The last one" (10:35 PM). That is ab4c9ee, pull request #14. The snake-tail version stays saved.
- **One face.** #14 carried three so Duff could pick. The two others are out of the game (they're in #14's history): together they
  added 100 MB to a browser build.
- **It stands 0.2 m taller**, so the spots you can hit were measured again on its body (`PET_BALLS` in `scripts/beast.gd`).
- **A charge hurts when it touches you.** The two bodies used to stop each other before the tusks arrived, so the boar pushed a pet
  that stood still a good two metres first. Its lowered head now goes 0.3 m under yours: head to head only, the bodies never share
  a spot, not from the side, not crossing, not with the edge of the ring behind you (`charge_under` in the TUNE panel).
- **Wings open in the dive** and when you win. They stay folded the rest of the time.
- **No health left is none.** Many small bites could leave the boar 0.00000000000001 health, and it fought on with an empty bar.
- **The end card talks about clearing the fight**, not keeping it: on a slow browser it used to say the opposite of what mattered.
- **The wings share the body's texture sheet**, so the pet stays inside its two-sheet budget. They're painted at 556 pixels, not 1024;
  side by side in the fight they look the same.
- **A bar shows the last sliver of health.** 0.2 of 270 used to draw as nothing, so the boar fought on with an empty bar.

## 2026-12-23 (night): a stick let go over a card stays let go
- Codex's review of c173bed: hold the stick through the last blow, lift it over the result card, tap FIGHT AGAIN, and the
  pet walked by itself, with no way for another finger to take the stick. The card swallowed the lift.
- **Now:** the result card lets go of the stick when it opens, like the pause card did, and the pad counts any touch over
  an open sheet as letting go, so the dev menu and later sheets can't do it either.
- Checks: `test_brawl_stick_let_go_over_a_card` and autoplay's `LET GO PASS`, both red on c173bed first.

## 2026-12-23: widescreen, Godot 4.8 and the boar fight
- **Duff, Dec 22, 11:53 PM CT:** "Lock it, widescreen" (the full game scope doc). The project is 1280x720, sensor
  landscape, on Godot 4.8. `test_opens_widescreen_on_4_8` and `test_wide_screens_fit` keep it that way.
- **The fight test comes before the Forest.** docs/BOAR_FIGHT.md says how it plays and what it needs from a pet.
- **Builder's picks, easy to change:** POUNCE goes for legs, STRIKE for tusks, DIVE for the snout, so each of your moves
  has a job; the boar's moves are CHARGE (legs), HOOK (tusks), MUD (snout) and SHOVE (nothing stops it); your own parts
  are legs, neck and claws; breaking a part also costs the boar 26 health; from behind you only reach its body.
- **The old monster maker** still opens from the title and fits a wide screen. The scope doc says typing words goes
  away; that waits for the quiz that replaces it.
- **Sounds are synthesized:** the free sound sites can't be reached from the build machine.
- **Vig's review of 0753192:** broken tusks could come back when the fur was redrawn and could still be hit while hidden; a
  killing blow that also broke a part left you 1 health; a fight was lost if Android killed the app. All three fixed, each with
  a test that fails on the old code.
- **Found while fixing those:** STRIKE missed about half the time against a boar that was walking or turning, because hits
  were tested before the two bodies were pushed apart. Hits are now tested where both animals are drawn, a dive steers on the
  way down and lands on top of the head, and every move goes for the nearer tusk or leg.
- **Vig's review of e594212:** a save that failed halfway could take the last good one with it, and nobody was told. Now the
  new save is written beside the old one, read back, and takes its place in one step. If anything fails, the last good save
  stays and the pause card says so. Under 1 health came back as 1; now it comes back exactly.
- **Vig's play test of a992b95 in a browser:** START OVER while the browser was still copying a save made that copy fail,
  because the file had been removed. In a browser an ended save is now emptied, not removed. The pause card says Saving...
  until the browser's own storage has the save, then Saved. Autosave counts real seconds now; on a slow phone it ran late.
- **Vig's review of 04a8858:** a save that can't be emptied stays, and the card says so; it is never removed instead. The card
  gives up on a browser after 20 seconds by the clock, and nothing late changes that answer. Autosave goes by the clock too.
- **Vig's review of e667bbc:** START OVER closed the card that said so. Now `scripts/clear_note.gd` stands under your health bar
  and on the title, from the moment an old fight is thrown away until the browser's storage has let it go.
- **Vig's review of 7cc7153:** that note waited on whichever save was asked about last, so on a slow browser it could stay up
  after the old fight was gone, and leaving for the title could leave it up for good. "Is this save kept?" and "is the old
  fight gone?" are two questions now (`scripts/kept.gd`). The second is asked once per thrown-away fight and answered by the
  file's own time in the browser's storage: anything written after the fight was thrown away means it's gone.
- **Vig's play of 06ce802:** the storage warning after a defeat was right. Emptying a file doesn't change its time in the browser
  build, and the browser only copies files whose time changed, so a finished fight could stay in its storage and come back. An
  ended save is now overwritten with `{}` (`NOTHING` in `scripts/save_game.gd`). `quiet` and `end` in `tools/web_save_check.mjs`
  keep their hands off afterwards; the older checks missed it because the next fight's autosave covered it.
- **Not done here:** AGENTS.md and `standards/` still say Godot 4.7. Rule files need their own pull request and Duff's label.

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
- **Orientation:** stays upright. Duff said the widescreen change waits for Wildmade. (Changed the same night: widescreen, see above.)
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
