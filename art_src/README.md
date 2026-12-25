# Animals waiting to go in the game (Dec 24, 2026)
Unfinished work, put here so whoever builds next has it. Godot skips this folder (`.gdignore`), so nothing here ships.

- `animals/otter`, `animals/bat`, `animals/old_moss`: the Forest's other two wild beasts and its ruler, in the locked look, on the same 32 bones as
  the fox and the boar. Read OTTER_AND_BAT.md and OLD_MOSS.md. Seen only in still pictures: no walking, no attack and no phone yet, and Duff
  hasn't approved how they look.
- To build one: `godot --headless --path . --script tools/build_pet.gd -- --src=art_src/animals/otter/bake --out=res://assets/pets/otter`, then copy
  its `sheets/*.png` and `bake/look.json` next to the result. The bat also needs `tools/build_part.gd` the same way for its wings. Then measure its hit spots like
  `BOAR_BALLS` in `scripts/beast.gd`.
- All three were built this way on Dec 24 (`PET SAVED ... err=0 surfaces=6 bones=32`). They weren't put in a scene.
- `generator/`: a copy of the Python scripts that shape, paint and ink the animals, as used for the fox and the boar that are in the game (`animals.py`,
  `boar.py`, `ink.py`, `phone_export.py`). The `.gd.txt` files are Godot scripts for looking at them. They need Blender as a Python module (`bpy`), numba, scipy, scikit-image and pillow. Paths inside point at
  the computer they ran on, so expect to change them. The art handoff knows these scripts better than this page does.
