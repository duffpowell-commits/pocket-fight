# The player's character: where it stands

Not in the game, and no face or style is approved yet.

- `bake2.py` + `girl2.py` make the current face: `python3 bake2.py OUT`. They import `people.py`, `people2.py`, `people3.py` and `people4.py` from `../generator/inkgen`.
- `base_head/makehuman_head_untouched.obj` is the clean head (CC0). `girl2_head.obj` is the shaped one.
- `probe2.py OUT all` renders the head in plain grey from four sides. Look there first, always.

## The mistake that made the cheek bulge
`girl.py` made the eyes bigger by moving skin sideways and up while keeping its depth. On a round head that pushes the skin out: a ridge round both eyes, like goggles, which stuck out as a lump on the far cheek. The face was also lit with fake smooth lighting, which hid it. See `pictures/49b-grey-bulge-top-clean-bottom.jpg`.

`girl2.py` fits a smooth copy of the face first (distance from the middle of the head, in every direction), then slides skin along it, so lids, nose and lips keep standing out by the same amount. `bake2.py` uses the head's real lighting.

## Next
1. Clothes (`extras()` in `bake2.py`): the sleeve folds end in knobs at the outer edge, there's a black hook-shaped mark on one shoulder, and the shirt needs a cleaner neckline.
2. Mouth corners a little higher, side locks with tapered ends, a softer hairline.
3. Check at 96, 180 and 300 pixels.
4. Then a full body on the same head, bones, and a wider mix of people, each from the MakeHuman base with its own shape.

`current_bake/` is the last bake of the face in `pictures/49-clean-head-in-the-look-WIP.jpg` (head and shoulders, no bones).
