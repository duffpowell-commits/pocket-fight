# Animal photos behind the pets

Only photos we may use in a paid game go in: public domain or CC0. Each one is listed here before its colours or
shapes reach a pet. A photo that isn't on this list is not in the game.

| Animal | Photo | By | Licence | Where from | Used for |
|---|---|---|---|---|---|
| Cat | `chelsea.png` (451 x 300) | Stefan van der Walt | CC0 | bundled with scikit-image 0.26.0, `skimage.data.chelsea()`; its docs say "No copyright restrictions. CC0 by the photographer" | the pet's face coat, fur and eye colours, face proportions |
| Zebra | "Grant's Zebra" | Gary Stolz / USFWS | Public Domain (the page's "Media Usage Rights/License") | https://www.fws.gov/media/grants-zebra, checked Dec 22, 2026; Duff's screenshot of the page, cropped to the photo | the stripes on the trunk, neck, chest and legs |
| Snake | "Rough Green Snake" | Mike Boylan / USFWS | Public Domain (same field) | https://www.fws.gov/media/rough-green-snake-0, checked Dec 22, 2026; Duff's screenshot of the page, cropped to the photo | scale shape, the pale keel on each scale, the back-to-belly colour of the scaled parts |

Not used: an iStock cobra (needs a paid licence) and a zebra from Wikipedia (its licence couldn't be found).
Drawn by code, with no photo behind it: the body shape, the crest, the claws and the rings on the tail.

## How a pet is made
The mesh, textures and bones are baked outside the game with free tools (Python, numpy, Blender as a library), then
`tools/build_pet.gd` turns the bake into `assets/pets/<name>/pet.res`. Nothing in `assets/pets/` is from a paid service.
