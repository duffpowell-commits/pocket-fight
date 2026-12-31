# Style guide: Wildmade's look (locked)

**Duff, Dec 24, 2026:** "Lock that in to theres our art style for the game". It's look number 6, and he said "Yes, keep the gold" about
the wild boar. Only Duff changes the look. Everything under this line is a written version of the pictures he approved: if a line and a
picture disagree, the picture wins (`docs/renders/look/`).

## In one line
A cartoon animal inked like a tattoo, with stained glass wings and gold where its animals join.

## The layers, bottom to top
1. **Cartoon light:** flat color, two tones, calm shapes. No soft shine.
2. **Tattoo dots:** ink dots build the shadow. They touch in the dark and thin out toward the light, in soft steps.
3. **Brush lines:** draw the coat, thick in shadow, thin and a little dry in the light.
4. **Pen:** the outline, heavier underneath, plus folds, toes, eyelids, mouth and whisker spots.
5. **Glass:** wings are clear color panes with dark lead along the veins, or one pane a feather.
6. **Gold:** a raised seam with an ink rim, a bright ridge and a few cracks running out.

## Rules by part
- **Fur:** pointed locks with inked tips. Long on chest, cheeks and tail, short on face and legs. A few locks break the outline.
- **Scales:** full diamonds with a keel line, smaller toward the tail tip, wide plates underneath.
- **Feathers:** rounded blades with a shaft and barbs, small at the neck, long at the wing tip.
- **Each mark only where that animal is on the body.** Never one pattern over everything.
- **Eyes:** an ink ring, short strokes in the iris, a crisp pupil in that animal's shape, one small light.
- **Gold:** wherever two animals meet on a blended animal. A wild one gets it where its own coat changes: the boar's mane and dark legs. It must read from the fight camera.
- **Dark coats:** their lines turn light, or they vanish.
- **Marks ride on the body.** They're placed on the standing animal and never swim when it moves.

## Colors
- Ink #2F242F, never pure black. Gold #815219, #DDA23C, #FFE7A2.
- Each animal keeps two or three strong colors plus cream #FBECCB. Fox #DD5A1E, owl #9A6A3E and #E9C48A, snake #3F7A52 with #F0C65A.
- **The lead animal's colors go all over the pet** (Duff, Dec 24: "1, all over"), wings included. The lead animal is the one the body and head
  come from. A borrowed part keeps its shape, its marks and its own light and dark, and takes the leader's color. The player can change
  the colors on the pet screen. The boar is one wild animal and keeps its own.
- Field: #9BAA61, #778F52, #526942, with ink-rooted grass.

## People
Duff, Dec 30, 2026: "jaws arent displaying correctly and they look to polygonal...I view the players looking as streamlined as animo but with out art style applied".
Then, about the four people (`FOUR` in `scripts/people/wardrobe.gd`): "Yes, that's it" (Dec 30, 2026). **Locked:** their faces, hair, outfits and proportions.
- **Shapes like clean anime, drawn in our look.** Smooth heads, big rounded locks of hair, slim clothes without wrinkles. They're grown-ups: about
  seven heads tall, with their own jaws, noses and builds.
- **The jaw always shows:** the head is a shape of its own over a slim neck, so the pen line runs under it from every side, and the throat below it is
  one flat shade.
- **Faces are drawn, not modeled:** ink lashes, a two-tone iris, one light, thin brows, one mouth line. The pen goes thin round them.
- One clean shadow from the light. Shadows of hair, leaves and other things never land on them.
- Tattoo dots only on clothes, where the shade starts. Never on a face: there they read as stubble.
- Gold for small things: the hair tie, hoops, a zip.
- Each stands their own way, weight on one leg, both feet flat (`STANCE` in `scripts/person.gd`).

- **The player maker** (Duff, Dec 30, 2026: "There a way to add the customizable player?" "Yes, start it"): start from one of the four, then change parts
  and colors. Every part is cut for all four heads and builds, and every color comes from the lists in `wardrobe.gd`, so any mix stays in this look.
  A new part has to be checked on all four, front and back (`tools/people_mix.gd`).
- **Body sizes** (Duff, Dec 30, 2026: "Yes, add body sizes"): slim, average, curvy, broad and heavy, each in five heights. The four are slim and medium.
  A bigger body is its own shape, with its own belly, chest, hips, thighs and jaw, never a stretched copy. One field (`bigger` in the art branch's
  `wardrobe.py`) moves skin and every layer of cloth together, so nothing pokes through; how each build holds its arms is `BODY` in `scripts/person.gd`.

## Places
- Same ink and dots, fewer of them. Flat color patches with hand-cut edges, dots only where a patch goes dark.
- Plants, rocks and water get the outline and brush lines. The animals are always the brightest, busiest thing on screen.
- Glass suits thin things light passes through: leaves, water, insect wings. Keep gold off scenery, so it keeps its meaning.

## Never
- No glow, neon or halo. No shiny anime style. No photo-real fur.
- No other overlay stacked on top. Comic dots, engraving, block print and map lines were tried and passed over.

## In the code
- `scripts/look.gd` dresses every animal (`Look.dress`) and every thing in the place (`Look.thing`). Nothing else picks a material.
- `shaders/person.gdshader` the people, `shaders/person_face.gdshader` their faces. `shaders/pet_look.gdshader` body and wings, `pet_line` the outline, `pet_eye`, `thing`, `meadow`, `grass_tuft`.
- An animal's folder holds `pet.res`, `pet_0/1_color`, `pet_0/1_ink`, `pet_0/1_ink2`, `look.json` and its wings. The ink sheets are baked
  outside the game with the animal. All of an animal's sheets together stay under two 2048 sheets' worth.
- Detail steps down for slow phones: FULL, MEDIUM (no dots), LOW (no outline either). A fight steps down by itself under 45 FPS.

## Buttons, bars and words: colours
- **A park sign with the pet's colors in it** (logo B, picked by Duff on Dec 31, 2026: the winged pet on the DO NOT PET sign). Buttons are planks with glass
  ends and fox ears; the one a screen is for is orange with a rattle (`UI.main`). Panels are wood in a ring of glass. The fight's five are slices of a log.
- `scripts/sign_box.gd` draws the planks and panels from `assets/ui/sign`. In `UI.columns` warm and cool glass take turns. The narrator's notes stay paper
  (`UI.paper`, `scripts/ink_box.gd`). High contrast turns it all into black, white and plain lines.
- Headings, buttons and move names: Grandstander. Everything smaller: National Park. Both SIL Open Font License, in `assets/fonts/sign`. Words on wood are
  `#F8DFA4`, on orange `#FFF0CC`, with a `#2E190E` edge.
- Title: the first pet at camp, rendered from the game (`tools/title_art.gd`), under the logo (`assets/art/logo.png`). DO NOT PET is part of the logo, so
  there's no line under it.
- Gameplay meaning always goes through `UI.key("good"|"bad"|"info"|"warn")`; colorblind mode swaps
  to Okabe-Ito. Never let colour be the only cue: add a shape, icon or position difference.

## Type and touch
- Body 22, buttons 24, headings 28-44 (base units at 540x960), all scaled by the Text Size setting.
- Buttons at least 72 tall (`UI.MIN_TOUCH`), 18 apart (`UI.GAP`). Main action goes on the thumb side;
  left-handed mirrors it.

## Screens
- Menus are sheets (`UI.sheet`): dimmed game behind, one column of buttons, primary first and tallest.
- Labels say what happens: RESUME, QUIT TO TITLE, TRY AGAIN. All caps on buttons.
