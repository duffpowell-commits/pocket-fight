**Go to `../../people/` first.** It holds the four people Duff is keeping, as files that open, with scripts that run from a fresh download. This folder is the older working copy.

# The player's character: where it stands

The first woman's face is approved: "Yes, build from her" (Duff, Dec 24, 7:03 PM CT). She and three new people are in `pictures/51-her-fixed-and-three-new-people.jpg`. The three haven't been approved. None of them is in the game: they're heads and shoulders, with no bones or body.

## Make a person
```
python3 probe3.py OUT KEY    # plain gray, four sides. Look here first, always
python3 bake3.py KEY OUT     # about a minute: pet.bin, pet.json and the sheets
```
KEY is `ponytail`, `locs`, `bob` or `waves`. A new person is one entry in `who.py`:

- `folk.py`: their bones. `mix` runs from the MakeHuman woman (0) to the man (1), since both heads share the same points. `F` and `X` hold their own eyes, nose, lips, cheeks, jaw, chin and face length. Every person gets their own numbers for all of these: "one face with different hair" is why an earlier eight were turned down.
- `wear.py`: hair (`ponytail`, `locs`, `bob`, `waves`), clothes (`vest`, `hoodie`, `flannel`, `bomber`), glasses, hoops. Hair is placed on the first woman's head and carried to each skull. `kx` and `ky` make the body deeper and wider.
- `bake3.py`: skin, brows, lips, lashes, beard, freckles, hairline and folds, painted by the first woman's map so they land right on any head.
- They import `people.py` to `people4.py` from `../generator/inkgen`, and load `civilian_woman_rig.glb` and `civilian_man_rig.glb` (MakeHuman, CC0) from the chaosisthemotheroforder repo.
- `girl2.py` and `girl.py` still make the first woman's own head. `bake.py` and `bake2.py` are older.
- `base_head/makehuman_head_untouched.obj` is the clean head (CC0). `girl2_head.obj` is the shaped one.
- `probe2.py OUT all` renders the head in plain grey from four sides. Look there first, always.

## The mistake that made the cheek bulge
`girl.py` made the eyes bigger by moving skin sideways and up while keeping its depth. On a round head that pushes the skin out: a ridge round both eyes, like goggles, which stuck out as a lump on the far cheek. The face was also lit with fake smooth lighting, which hid it. See `pictures/49b-grey-bulge-top-clean-bottom.jpg`.

`girl2.py` fits a smooth copy of the face first (distance from the middle of the head, in every direction), then slides skin along it, so lids, nose and lips keep standing out by the same amount. `bake2.py` uses the head's real lighting.

## Next
1. Duff's word on the three new people. Then four or so more, each with their own bones, a wider range of ages 18 to 30, bodies, skin tones and hair.
2. Full bodies with bones and a walk. Heads are 70,000 to 80,000 triangles now, mostly hair and cloth, so they need slimming for a phone.
3. Small faults: the redhead's side hair has a flat patch, her collar tips look soft, and the bearded man's hair front is stiff.

`current_bake/` is the last bake of the face in `pictures/50-one-face-sculpted-again.jpg` (head and shoulders, no bones).

Outline rule: vertex color alpha scales the outline's width. It's 0 on the eyeballs, the lids and beside the nose, so the line can't poke through the skin. The game's own outline shader doesn't read it yet (see `../generator/bust7.gd.txt`).
