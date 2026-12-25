# The color rule, in numbers

Duff, Dec 24, 2026, 2:35 PM CT: "1, all over". The lead animal's colors go all over every Wildmade pet.
The wording is in `../ART_LOCK.md`. This page is how to do it.

## Files
- `color_rule.gd`: the rule for the game. Reads a leader and a part, gives the shader its values.
- `color_rule.gdshaderinc`: the same rule for one texel, `vec3 color_rule(vec3 srgb)`.
- `cohere.py`: the same rule for baking color sheets (`python3 cohere.py BAKE OUT full`). `mix.py` puts one pet's wings on another.

## Use it in the pet maker
```gdscript
var r := ColorRule.ramp(ColorRule.samples(leader_sheet, leader_mask))   # once per lead animal
var o := ColorRule.own(ColorRule.samples(part_sheet, part_mask))        # once per borrowed part
var u := ColorRule.uniforms(r, o)
for k in u: part_material.set_shader_parameter(k, u[k])
```
In the part's shader, run `color_rule()` on the color sheet's texel before any light, dots or ink. Leave the leader's own skin, the eyes, the ink sheets and the gold alone.
Where two skins fade into each other, mix by how much of the texel is the leader: 0 at .75 leader and up, 1 at .25 and down (smoothstep).
**The mask matters.** Count only texels the animal shows. The padding around the islands gives wrong colors (it turned blue wings cream here).

## Exact numbers
Working space is OKLab. L = lightness, C = strength (length of a, b), h = hue.

**Leader, read once**
1. 24 lightness steps from the 2% to the 98% point of its own skin.
2. Main hue: 72 hue bins weighted by C, smoothed by .22 rad, highest wins. The coat is the median L of skin within .60 rad of it.
3. At each step: weight skin by exp(-((L - step)/.035)^2), take the strongest hue (bins near the main hue count up to 2.5 times, width .35 rad), average hue only within .45 rad of that, and take C at the 65% point. Two hues are never averaged together, since that is what made gray.
4. Keep C at no less than .80 x the coat's strong color (its 60% point) x hold. Hold is .35 at the dark end, 1 from coat - .12 to coat + .10, and .12 at the light end.

**Part, read once:** its 3%, 97% and 50% points of L.

**Each texel of the part**
1. gain = leader's L range / part's L range, held between 1.00 and 1.35, so marks never get weaker.
2. L = middle + .75 x max(0, coat - middle) + (L - middle) x gain, kept inside the leader's range. A dark part is lifted to the coat. A pale part stays pale.
3. Hue and C come from the leader's 24 steps at that L.

## Checked
| Mix | Lead animal's strength | Part before | Part after |
|---|---|---|---|
| Green stag, red moth wings | .048 | .092 | .050 |
| Orange fox, blue butterfly wings | .152 | .226 | .169 |
| Silver test fox, red moth wings | .013 | .092 | .013 |

- Strength of color ends at or above the lead animal's on all three.
- The spread between light and dark in the wings went .157 to .153 on the stag, and up on the other two, so the marks stay readable.
- The game script and the shader match the Python version on 192 colors: under 1 step of 255.
- Reading a leader took 22 to 26 ms here. Not timed on a phone.
- The silver fox is the fire fox turned gray for this test. It isn't a pet in the game.
