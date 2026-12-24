# Animal photos behind the pets

Only photos we may use in a paid game go in: public domain or CC0. Each one is listed here before its colours or
shapes reach a pet. A photo that isn't on this list is not in the game.

## Fox, snake and owl (`assets/pets/fso_*`)
| Animal | Photo | By | Licence | Where from | Used for |
|---|---|---|---|---|---|
| Snake | "Rough Green Snake" | Mike Boylan / USFWS | Public Domain (same field) | https://www.fws.gov/media/rough-green-snake-0, checked Dec 22, 2026; Duff's screenshot of the page, cropped to the photo | scale shape, the pale keel on each scale, the back-to-belly colour of the scaled parts |
| Red fox, front | "Red fox close-up" (photo kit no. 22) | Lisa Hupp / USFWS | Public Domain (photo kit bibliography) | https://www.fws.gov/media/red-fox-close-4, from the studio's photo folder, Dec 23, 2026 | the front of the fox-snake-owl's face: muzzle, forehead, cheeks |
| Red fox, side | "Red Fox" | USFWS | Public Domain (checked on the page) | https://www.fws.gov/media/red-fox-1; Duff's screenshot, cropped, Dec 23, 2026 | the sides of the head, white cheek, black ear backs, coat colour and shoulder fur |
| Great horned owl, front | "JakeBonello_USFWS_Great-Horned Owl.jpg" (kit no. 13) | Jake Bonello / USFWS | Public Domain (photo kit bibliography) | https://www.fws.gov/media/jakebonellousfwsgreat-horned-owljpg, from the studio's photo folder, Dec 23, 2026 | the owl's crown, face disc and brow, and the chest and wing plumage |
| Great horned owl, three-quarter | "Great horned owl" (kit no. 14) | Jake Bonello / USFWS | Public Domain (checked on the page) | https://www.fws.gov/media/great-horned-owl-5; Duff's screenshot, cropped, Dec 23, 2026 | the yellow iris and the dark disc edge |

The Dec 22 cat, zebra and snake pet is out of the game; its photos are listed in this file's history (commit a9923b5).
Drawn by code, with no photo behind it: the body shape, the claws, the nose and the lips.

## How a pet is made
The mesh, textures and bones are baked outside the game with free tools (Python, numpy, Blender as a library), then
`tools/build_pet.gd` turns the bake into `assets/pets/<name>/pet.res`. Nothing in `assets/pets/` is from a paid service.
