# Animal photos behind the pets

Only photos we may use in a paid game go in: public domain or CC0. Each one is listed here before its colours or
shapes reach a pet. A photo that isn't on this list is not in the game.

| Animal | Photo | By | Licence | Where from | Used for |
|---|---|---|---|---|---|
| Cat | `chelsea.png` (451 x 300) | Stefan van der Walt | CC0 | bundled with scikit-image 0.26.0, `skimage.data.chelsea()`; its docs say "No copyright restrictions. CC0 by the photographer" | the pet's face coat, fur and eye colours, face proportions |
| Zebra | "Grant's Zebra" | Gary Stolz / USFWS | Public Domain (the page's "Media Usage Rights/License") | https://www.fws.gov/media/grants-zebra, checked Dec 22, 2026, cropped to the photo | the stripes on the trunk, neck, chest and legs |
| Snake | "Rough Green Snake" | Mike Boylan / USFWS | Public Domain (same field) | https://www.fws.gov/media/rough-green-snake-0, checked Dec 22, 2026, cropped to the photo | scale shape, the pale keel on each scale, the back-to-belly colour of the scaled parts |
| Red fox, front | "Red fox close-up" | Lisa Hupp / USFWS | Public Domain | https://www.fws.gov/media/red-fox-close-4, checked Dec 23, 2026 | the front of the fox-snake-owl's face: muzzle, forehead, cheeks |
| Red fox, side | "Red Fox" | USFWS | Public Domain | https://www.fws.gov/media/red-fox-1, cropped, checked Dec 23, 2026 | the sides of the head, white cheek, black ear backs, coat colour and shoulder fur |
| Great horned owl, front | "JakeBonello_USFWS_Great-Horned Owl.jpg" | Jake Bonello / USFWS | Public Domain | https://www.fws.gov/media/jakebonellousfwsgreat-horned-owljpg, checked Dec 23, 2026 | the owl's crown, face disc and brow, and the chest and wing plumage |
| Great horned owl, three-quarter | "Great horned owl" | Jake Bonello / USFWS | Public Domain | https://www.fws.gov/media/great-horned-owl-5, cropped, checked Dec 23, 2026 | the yellow iris and the dark disc edge |

Not used: an iStock cobra (needs a paid licence) and a zebra from Wikipedia (its licence couldn't be found).
Drawn by code, with no photo behind it: the body shape, the crest, the claws and the rings on the tail.

## How a pet is made
The mesh, textures and bones are baked outside the game with free tools (Python, numpy, Blender as a library), then
`tools/build_pet.gd` turns the bake into `assets/pets/<name>/pet.res`. Nothing in `assets/pets/` is from a paid service.


## Looked at for comparison only (Dec 23, third pass); nothing from these is in the game's textures
All from the studio's Wildmade photo folder; licence as listed in its bibliography.
| File | Photo | Licence | Used for |
|---|---|---|---|
| compare-only/fox23.jpg | Red fox close-up, Lisa Hupp/USFWS, https://www.fws.gov/media/red-fox-close-7 | Public Domain | ear size and shape, cheek and neck |
| compare-only/fox25.jpg | Red fox close-up, Lisa Hupp/USFWS, https://www.fws.gov/media/red-fox-close-0 | Public Domain | neck and ruff from the side |
| compare-only/coyote10.jpg | Coyote, Tom Koerner/USFWS, https://www.fws.gov/media/coyote | Public Domain | whole standing body, elbow, hock, dark saddle. No whole red fox from the side turned up in the folder |
| compare-only/dhole48.jpg | Dhole, https://www.inaturalist.org/photos/101897208 | CC0 | legs in profile |
| compare-only/python331.jpg | Green tree python, https://www.inaturalist.org/photos/455164721 | CC0 | looked at, not used |
