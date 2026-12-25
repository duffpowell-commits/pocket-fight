# Wildmade art source

Everything needed to go on with the art. Godot skips this folder (`.gdignore`), and `docs/*` is out of the exports. Nothing here is from a paid service.

| Folder | What it is |
|---|---|
| `look/` | The locked look: `ART_LOCK.md` (rules), the approved pictures, and the first shaders. If words and picture disagree, the picture wins |
| `color_rule/` | The lead animal's colors go all over the pet. Numbers in its README, code for the game (`.gd.txt`, `.gdshaderinc`) and for baking (`cohere.py`) |
| `animals/` | Eight baked animals on the same 32 bones: fox_snake_owl, fire_fox, moon_stag, night_jaguar, boar, otter, bat, old_moss |
| `generator/` | The Python that sculpts, paints and inks the animals (`inkgen/`), and the scripts that render them |
| `photos/` | The photos whose colors or shapes reached a pet |
| `people/` | Older working copy. The four people to build on are in `../people/`. The player's character: every attempt's code and pictures, and the clean head to go on from |

## Put an animal in the game
`bake/` holds `pet.bin`, `pet.json`, `look.json` (and `wings.*`). Copy the six `sheets/pet_*` files (and `wings_*`) to `assets/pets/NAME/`, then:
```
godot --headless --path . --script tools/build_pet.gd -- --src=PATH/bake --out=res://assets/pets/NAME
godot --headless --path . --script tools/build_part.gd -- --src=PATH/bake --out=res://assets/pets/NAME   # only with wings
```
Old Moss: `antlers` is a surface of its own, so it can come off. The bat's fangs are too, as `tusks`.

## Bake one again
Python 3 with numpy, scipy, numba, pillow, opencv, and Blender as a library (`pip install bpy`). `python3 phone_export.py KEY --full --wings --out DIR`; KEY is S (fox, snake, owl), 8 (fire fox), 7 (moon stag), 9 (night jaguar), boar, otter, bat or moss. About 2 to 4 minutes each.
The Godot scripts are saved as `.gd.txt` so the project's script check skips them; take the `.txt` off to run one.
The scripts still hold the paths of the machine they were written on (`/home/user/wm`, `/mnt/project-files`, `/tmp`). Search for them and set your own first.

## Sources and licenses
- Photos: the table in `photos/REFERENCES.md`. All are public domain (US Fish and Wildlife Service) or CC0. `inat_cc0_447`, `454` and `480` are the atlas moth, blue morpho and luna moth, CC0 from iNaturalist.
- `people/base_head/`: the MakeHuman base head and skin, CC0. Its own license page asks for no payment, notice or credit: https://static.makehumancommunity.org/about/license.html. It came from `civilian_woman_rig.glb` in the chaosisthemotheroforder repo.
- Everything else is drawn by the code here. No real person was used for any face.
- Left out on purpose: five comparison photos that never reached a pet and whose licenses weren't settled for release.
