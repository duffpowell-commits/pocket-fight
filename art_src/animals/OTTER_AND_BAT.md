# Otter and bat for the Forest (Dec 24, 2026)

Both are wild animals in the locked look, on the same 32 bones as the fox and the boar. Drawn from code: no photo, nothing bought.

- `KEY/bake/`: pet.bin, pet.json, look.json. Build with `godot --headless --path . --script tools/build_pet.gd -- --src=KEY/bake --out=res://assets/pets/KEY`. For the bat run `tools/build_part.gd` the same way for its wings.
- `KEY/sheets/`: color, ink and ink2 at 1024, blanked where no skin uses them.
- Triangles: otter 34,414 (body, head, claws, eyes, whiskers). Bat 33,818 plus 1,884 for the wings.
- Bat wings: moth style, one sheet each for color and ink (`look.json` says moth: true), with folded, half and open shapes. The fangs are their own surface, like the boar's tusks.
- The gold is where the coat changes: throat and dark feet on the otter, the collar on the bat.
- Both are baked at the fox's size. Scale them in the scene.

Checked: both build and stand, 4 views each in `44-otter-and-bat.jpg`. The pictures use the 2048 sheets, not these smaller ones. Not checked: walking, attacks, the Forest itself, a phone. Not pushed, and Duff hasn't seen them yet.
