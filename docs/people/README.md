# Wildmade's people: four to build on

Four made-up young adults in Wildmade's locked look. Duff is keeping all four. They're heads and shoulders, and not in the game yet.

![Her, and the three new people](pictures/51-her-fixed-and-three-new-people.jpg)

| Folder | Who |
|---|---|
| `ponytail/` | Her: the first face Duff approved. Teal vest, striped sleeves, leather strap |
| `locs/` | Man with short locs over a fade, broad nose, strong jaw, mustard hoodie |
| `bob/` | Bigger, round-faced redhead with glasses and freckles, check shirt |
| `waves/` | Slim man with a long face, high nose and stubble, green zip jacket |

In each folder:
- `person.glb`: opens in Blender or Godot. Skin, eyes, hair and each piece of clothing are separate named objects. It carries its color sheets, and looks plain until the look's shader goes on.
- `gray_head.glb`: the bare head it was built on, before hair and paint.
- `pet_0_*` (body) and `pet_1_*` (head) `color`, `ink`, `ink2`: the sheets the look needs.
- `pictures.jpg`: six views, taken with `render/`.

`source/` is what sculpts and paints them. There's no `.blend` file: these scripts are the source, and Blender runs inside them as a library. `render/` holds the look's shaders and the camera setup. `pictures/` shows every round.

## Rebuild and draw one
Python 3.13, Godot 4.8 as `godot`, and `xvfb-run` if there's no screen. From this folder:
```
pip install -r requirements.txt
python3 source/gray.py /tmp/gray locs           # plain gray, four sides. Look here first
python3 source/bake.py locs /tmp/locs           # about a minute
python3 render/render.py /tmp/locs /tmp/shots   # six pictures and all.jpg, seconds
```
`render.py` also takes a finished folder: `python3 render/render.py locs /tmp/shots`. It may print one `ERR_CANT_OPEN` line on a machine with no sound card or screen. The pictures still come out.

For the game's own files, `bake.py` also writes `pet.bin` and `pet.json`, which `tools/build_pet.gd` turns into a `pet.res`.

## The people in the game now: `source/clean.py` (Dec 30, 2026)
Duff asked for them "as streamlined as animo but with out art style applied", with jaws that show and no polygons.
`python3 source/clean.py locs /tmp/out` makes the whole person in about a minute, and the game's `tools/build_pet.gd` turns it into `pet.res`.
- `Head` slices the head from chin to crown. `at()` holds the nose, lips, brow and chin. The neck is a separate piece, so the outline draws the jaw.
- `face()` draws eyes, brows, nose and mouth flat, on a card seen from the front.
- `HAIR` is one function a person, built from a scalp and big locks. `C` holds everyone's colors, builds and eye shapes.
- Clothes come from `wear.py` and `full.py`, without folds and slimmer.
- Check it in the game from the front, three-quarters, the side and the back before anything else.
Everything below made the first version.

## Everything a player can wear: `source/wardrobe.py` (Dec 30, 2026)
Duff: "There a way to add the customizable player?" "Yes, start it", then "Yes, add body sizes".
`python3 source/wardrobe.py /tmp/out bones heads hair bits eyes base pants shoes tops:vest tops:hoodie tops:flannel tops:jacket` makes every part, and the
game's `tools/build_wardrobe.gd -- --src=/tmp/out` turns them into `assets/people/parts`. A part can be made alone; send its files with
`bones.json` and `hairlines.json`.
- Each part is made once and cut for the four heads or the four builds, point for point. Colors aren't baked: the player picks them.
- **Body sizes:** `SIZE` says how far each build goes out at the sides, front and back, by height, and along the arms and legs. `bigger()` moves skin and
  every layer of cloth by that one field, so layers never cross. A waistband goes out a little less than the shirt over it, the T-shirt stays in under
  the arms, a bag moves whole and its strap ends where the bag is.
- The four Duff approved are the slim cut. Their points don't change when `SIZE` does.

## Whole people for the game
`python3 source/full.py locs /tmp/out` bakes the same person from head to shoes: hem, trousers, shoes, hands, a bag for her, 19 bones and weights,
25,000 to 28,000 triangles. The game's `tools/build_pet.gd -- --src=/tmp/out --out=res://assets/people/locs` turns that into `pet.res`, and the
sheets go beside it at 1024. `scripts/person.gd` does the walking. Points 3 and 4 under "Still wrong" are fixed this way (Dec 29, 2026).

## Change or add a person
One entry in `source/who.py`.
- **Bones** (`folk.py`): `mix` runs from the MakeHuman woman (0) to the man (1). Both heads share the same points, so any mix keeps clean lids and lips. `F` and `X` then set eyes, nose, lips, cheeks, jaw, chin and face length.
- **Hair and clothes** (`wear.py`): one function each. Hair points are given on her head and carried to every other skull. `kx` and `ky` make a body deeper and wider.
- **Skin, brows, lips, beard, freckles, hairline, folds** (`bake.py`): painted on her map, so they land in the right place on anyone.
- `girl.py` and `girl2.py` make her own head. If you change them, delete `wildmade_first_head.npz` from the temp folder.

## What went wrong before, and why
Duff's words are from Dec 24, 2026, Omaha time.

| Picture | What it was | Duff | Why it missed |
|---|---|---|---|
| 42 | Four storybook travelers | "Try sculpting people again, too boxy" | Bodies were tubes and boxes |
| 43 | The same four, with waists and cloth folds | "Have another pass at making them look more human and offer more variations on players than those options. That's not our demographic, if that makes sense." | Still dolls, and fairy tale folk instead of the people who'd play |
| 46 | Eight young adults | "None yet, try again" | One head under eight hairstyles, blank eyes, long thick necks |
| 47 | Two people in three face styles | "The face is look very bad can we make them look good before I decide to style" | Skulls built from code read as lumpy masks |
| 48 | One woman on a real anatomical head | "The center photo looks like the cheek is blobbing wildly. I have a feeling it's a lack of detail based on the front arm, but it still needs another roll on trying to sculpt humans. Please take your time. I know we can get there." | See below |
| 50 | The same woman, rebuilt | "Yes, build from her" | It worked |
| 51 | Her, fixed, and three new people | "hold on to all three and make copies of them in the repo for GPT" | It worked |

**The cheek bulge.** Her eyes were made bigger by moving skin sideways and up while keeping its depth. On a round head that pushes skin outward, so a ridge stood round both eyes like goggles and stuck out as a lump on the far cheek. Fake smooth lighting hid it. `pictures/49b` shows both heads in gray, bulging on top.

**The fix.** `girl2.py` first fits a smooth copy of the face, as distance from the middle of the head. Then it slides skin along that copy, so lids, nose and lips keep standing out by the same amount. `folk.py` does the same for everyone.

## What worked
- Start from a real anatomical head, not a skull made in code.
- Judge in plain gray from the front, both three-quarter views and the side before any paint. Then large, then at 300, 180 and 96 pixels.
- Change one area at a time, with the same cameras each time.
- Give each person their own bones first. Hair can't hide a shared face.
- Keep the outline off the lids. Vertex color alpha sets its width: 0 on eyes, lids and beside the nose. The game's own outline shader doesn't read that yet; the one in `render/` does.

## Still wrong
1. **`bob`:** from the side the hair sits like a helmet, with a flat patch and no strands. The collar tips look soft.
2. **`waves`:** the mustache is patchy, and the hair is stiff at the front.
3. **All four:** heads and shoulders only, with no body, hands or bones, and the same calm look on every face.
4. **Too heavy for a phone:** 70,000 to 78,000 triangles each, mostly hair and cloth. The game's pets stay at or under 45,778 with their whole bodies.
5. None has run on a phone.

## Rules
- **No Meshy and no credits for people.** They're sculpted by hand.
- The look is locked: "Lock that in to theres our art style for the game". The shaders in `render/` are that look. The written rules are in `../art_src/look/ART_LOCK.md`.
- Everyone is made up. No real person's likeness, and no logos.
- Not decided yet: names, who's in the final lineup, and whether players can change clothes.

## License
- The two base heads in `source/base/` are MakeHuman's woman and man, cropped to head and neck. MakeHuman releases its core assets under CC0, with no payment or credit needed: https://static.makehumancommunity.org/about/license.html. They came from `civilian_woman_rig.glb` and `civilian_man_rig.glb` in the chaosisthemotheroforder repo.
- Everything else here was made for Wildmade by these scripts: shapes, hair, clothes, paint and shaders. No photos and no paid services were used.
- Left out: the MakeHuman clothes, hair and skin photos in those two rig files, because nothing here uses them.
