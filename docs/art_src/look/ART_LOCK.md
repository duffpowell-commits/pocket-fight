# Wildmade art lock (Dec 24, 2026, 1:47 PM CT; color rule added 2:35 PM CT)

**Duff's words**
- "Lock that in to theres our art style for the game" (1:47 PM)
- "actually take number 6 and see what you can do to improve the details." (1:29 PM). Number 6 is the look below.
- "Yes, keep the gold" (1:47 PM), answering whether the look goes into the boar fight. The gold stays on the boar.
- "I'm not looking for believable I'm looking for customizable and pretty or cool" and "I'm looking for players to find their spirit animal so to speak" (11:56 AM)
- On the glowing spirit look: "Too much animo in the spirit but cartoon is close. Keep the cartoon style" (12:10 PM; "animo" read as anime)
- On the fur: "the fur should be more outlined" (1:08 PM)

Everything under this line is Claude's wording of the look he approved, taken from its pictures and code. If a line and a picture disagree, the picture wins. Only Duff changes the look.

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
- **The color rule: the lead animal's colors go all over the pet.** Duff, 2:14 PM: "We just need to figure out how to make the colors more cohesive to the overall animal once that's chosen. The scaly snake tail being green stands out." Shown three ways, he picked at 2:35 PM: **"1, all over"**. It holds for every Wildmade pet, wings included.
  - The lead animal is the one the body and head come from. Its own colors never change.
  - A borrowed part keeps its shape, its marks and its own light and dark. It takes the leader's hue, brightness and strength of color, so nothing turns gray on a bright animal. On a gray animal it does turn gray.
  - Eyes, ink and gold joins are not recolored.
  - The numbers and the code are in `color-rule/`. Nobody paints a mix by hand.
- Ink #2F242F, never pure black. Gold #815219, #DDA23C, #FFE7A2.
- A lead animal has two or three strong colors plus a cream. Fox #DD5A1E with cream #FBECCB and dark brown feet.
- Field: #9BAA61, #778F52, #526942, with ink-rooted grass.

## Places
- Same ink and dots, fewer of them. Flat color patches with hand-cut edges, dots only where a patch goes dark.
- Plants, rocks and water get the outline and brush lines. The animals are always the brightest, busiest thing on screen.
- Glass suits thin things light passes through: leaves, water, insect wings. Keep gold off scenery, so it keeps its meaning.

## Never
- No glow, neon or halo. No shiny anime style. No photo-real fur.
- No other overlay stacked on top. Comic dots, engraving, block print and map lines were tried and passed over.

## Where it lives
- `pictures/`: what Duff approved. 35 to 37 are from before the color rule, so go by 39 (number 1) and 41 for color. `code/`: the shaders and `mix_look.gd` from commit e0a5345 (local branch pet-looks-local, not on GitHub yet).
- `color-rule/`: the color rule as code for the game and for the art tools, with its numbers.
- `animals/`: the five animals as baked, recolored by the color rule except the boar, which is one wild animal. `SHA256SUMS`: check with `sha256sum -c SHA256SUMS`.
- Don't edit this folder. The working copy goes into the game with the boar fight change: `scripts/mix_look.gd` and `shaders/`.
- To ink a new animal it needs its ink sheets. The generator is `../blend/source/inkgen` (`ink.py`).
