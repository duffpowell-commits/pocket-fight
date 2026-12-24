# The boar fight (Dec 23, 2026)

The fight test from the scope doc, section 6: your pet against one boar on plain ground. It passes if Duff starts
five more fights without being asked and can say which part broke and what that changed. The Forest waits for that.

## How it plays
- **Left thumb** moves. **Right thumb:** BITE, POUNCE, STRIKE, DIVE, DODGE. LEFT-HANDED CONTROLS swaps them.
- Each of your moves goes for one part of the boar: POUNCE its legs, STRIKE its tusks, DIVE its snout. BITE takes
  whatever is closest. From behind there is only its body to hit.
- Each boar move needs a part: CHARGE its legs, HOOK its tusks, MUD its snout. SHOVE needs none.
- Break a part and its move is gone for the rest of the fight. Yours too: POUNCE needs your legs, STRIKE your neck,
  DIVE your claws. BITE and DODGE can't be broken.
- The boar always shows a move first: its body winds up, a word over its head, and the ground it will hit fills with red.
- A dodge in the last moment before a blow is a close call: the boar slows down for a third of a second.

- The fight saves itself: when you pause, when a call comes in, when a part breaks and every three seconds. If the phone
  kills the app, the title says BACK TO THE BOAR and you come back to the same wounds, standing still.
  If a save fails (a full phone), the last good one stays, the pause card says so, and it tries again.
  The pause card says Saved. only when a kill can't lose it. In a browser that takes a moment, so it says Saving... first.
  After START OVER the fight itself says Clearing the last fight... until the browser has let the old one go. The title and the next
  fight do too, and it goes away as soon as the browser holds the emptied file or the new fight.

## Where things are
| File | What |
|---|---|
| `scripts/brawl_rules.gd` | health, parts, what a break stops, what the boar picks. No bodies |
| `scripts/brawl_tuning.gd` | every number, each with a slider (PAUSE -> TUNE THE FIGHT in a test build) |
| `scripts/brawl_sim.gd` | the fight itself: moves, hits, the boar's thinking. No screen; call `step(dt)` |
| `scripts/beast.gd` | an animal that fights: move poses, where its teeth and parts are, how a break shows |
| `scripts/brawl.gd`, `scripts/fight_pad.gd` | camera, HUD, sound, dirt, both thumbs |
| `scripts/brawl_bot.gd`, `tools/brawl_bot.gd` | a player made of rules; the tool prints how often each kind of player wins |
| `scripts/kept.gd`, `tools/web_save_check.mjs` | asks a browser whether it really kept the save; plays the browser build, kills it and looks |
| `tools/fight_shots.gd`, `tools/fight_film.gd` | every move frozen in the real engine; a film played by fingers on the real buttons |

A blow lands where you see it: hits are tested between the real bones of both animals (`touches`), and a bite or a
strike turns and stretches the neck until the teeth are on the part (`_reach` in `pet_3d.gd`).

## Balance, by the bot (12 seeded fights each, `tools/brawl_bot.gd`)
Reads every tell: wins 12 of 12, 32 s a fight. Dodges about half: 9 of 12. Only mashes BITE: 0 of 12.
These are a bot's numbers. No person has played it on a phone yet.

## What the fight needs from a pet
- The 32 bone names of `fso_owl` (hips, mid, chest, neck1-2, head, tail0-7, FL/FR/HL/HR 0-3, earL/R), rest pose facing -z,
  no rotation in the rest pose. Moves are posed by code, so a pet needs **no clips**.
- Surfaces named `body` and `head` (skin + fur shells). Anything that should come off when it breaks needs its own
  surface, like the boar's `tusks`.
- Its parts sit where the balls in `beast.gd` `PET_BALLS` say: check them again if the legs or neck change much.
- Cost: two animals are on screen, so keep a pet at or under 45,000 triangles and two 2048 sheets, wings and all: a part
  is painted onto a free square of the pet's own sheet (`tools/part_on_sheet.py`, `room` in `pet_part.gd`). Fur is drawn 6, 10 or 16
  times over. Duff's phone (SM-S948U, Dec 24 2026) drew the older pet
  twice at 120 FPS on every fur level, slowest moments 87 to 97.

## Installing a build
Until `KEYSTONE_PASS` is set, CI signs its APK with a new throwaway key every time, so it won't install over another build
of Wildmade: uninstall the old one first, and that deletes its save. The phone test app has its own app id and sits beside
the real game, so it never needs that.

## Open rule question (Duff's call)
AGENTS.md says 3D characters use real clips on the shared human skeleton. A blended animal has 32 bones of its own and no
clips exist for it, so its moves are posed by code. Changing that line, and the Godot 4.7 lines, takes a rules pull request with
Duff's label.

## The boar
Sculpted by the same generator as the pets (`boar.py`, kept with the build notes), 37,000 triangles, two 1024 sheets.
Its coat colours are hand-picked. No photo is behind it yet: a public domain boar, front and side, is on the way.
All fight sounds are made by `tools/gen_beast_audio.py`. Nothing is recorded or borrowed.
