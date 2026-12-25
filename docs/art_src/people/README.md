# The player's character: where it stands

Not in the game, and no face or style is approved yet.

- `bake2.py` + `girl2.py` make the current face: `python3 bake2.py OUT`. They import `people.py`, `people2.py`, `people3.py` and `people4.py` from `../generator/inkgen`.
- `base_head/makehuman_head_untouched.obj` is the clean head (CC0). `girl2_head.obj` is the shaped one.
- `probe2.py OUT all` renders the head in plain grey from four sides. Look there first, always.

## The mistake that made the cheek bulge
`girl.py` made the eyes bigger by moving skin sideways and up while keeping its depth. On a round head that pushes the skin out: a ridge round both eyes, like goggles, which stuck out as a lump on the far cheek. The face was also lit with fake smooth lighting, which hid it. See `pictures/49b-grey-bulge-top-clean-bottom.jpg`.

`girl2.py` fits a smooth copy of the face first (distance from the middle of the head, in every direction), then slides skin along it, so lids, nose and lips keep standing out by the same amount. `bake2.py` uses the head's real lighting.

## Next
1. The eye from the side: in profile it reads as a slit with a smudge under it. Give the lids more opening there and keep the iris in view.
2. The hairline is still a hard edge, with a blocky cut behind the ear. The face strands are stiff.
3. The face has less ink and fewer dots than the clothes. Bring them closer.
4. Two tiny ink specks beside the nose (the outline showing through the skin).
5. Then a full body on the same head, bones, and a wider mix of people, each from the MakeHuman base with its own shape.

`current_bake/` is the last bake of the face in `pictures/50-one-face-sculpted-again.jpg` (head and shoulders, no bones).

Outline rule: vertex color alpha scales the outline's width. It's 0 on the eyeballs, the lids and beside the nose, so the line can't poke through the skin. The game's own outline shader doesn't read it yet (see `../generator/bust7.gd.txt`).
