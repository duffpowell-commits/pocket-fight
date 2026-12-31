# Hand-shaped pets, and the public concept test

Duff, Dec 31, 2026: "Let's revise to give animals distinct features, but try and retain their overall cool appeal", then "Build the 12", then a public
test of "just the personality test and creating your own animal", with the boar fight, before the full game.

## The rule
Nothing is averaged. Every part of the recipe (`pet_recipe.gd`) is grown whole by the animal that gives it, at the size it's known by. The skin, bones,
ink and drawing are still the game's own (`pet_maker.gd`), so every walk and attack already works.

- `scripts/pets/hand/hand_maker.gd` puts a pet together. One `kit_<animal>.gd` each: `frame()` the body it stands in when it leads, `neck(F)`, `head(k)`,
  `ears/horns/wings/back/arms(k)`, `tail(F)`, `tail_end(k)`, and `COAT`, its markings (`shaders/hand_pet.gdshader`).
- What an animal is known by grows even when another one holds that part (`KNOWN`): a fin stands on a shell, quills stand round it.
- A long neck or a hood takes the throat. An octopus, a centipede or an owl that isn't leading replaces the hind legs. A giraffe's front half carries a
  body with no legs of its own.
- Colors follow the leader. A guest's pieces beside the leader's own follow it too (groups 6 and 7). Porcupine quills stay white and black on anybody.
- `_ease()` evens out which bone each point follows, so a pet with hardly any neck doesn't tear when it bites. The head and a fin stay stiff.
- `slowly()` is for a browser: the slow half is worked out a slice at a time between frames.

## Versions
`Recipe.V` 2 is hand-shaped, and only for the animals in `Recipe.SHAPED`. A kept pet from before (v 1) keeps its look: `test_old_pets_stay_as_they_were`.
To add an animal: a kit file, its name in `KIT` and `SHAPED`, then balance the quiz again (`tools/pet_quiz/README.md`) and run the sweep.

## Checks
- `tests/test_hand_pets.gd`: one closed skin, every point on its bones, no foot in the ground, no torn skin in a pose, old pets unchanged.
- `tools/hand_sweep.gd`: all 2,412 mixes at full size. Slices side by side: `-- <slice> <of>`.

## The concept test
`scripts/concept.gd`, `scenes/concept.tscn`. Opening, quiz, your animal, the myth maker, the boar, an ending that offers another animal. The real game
never opens it: it's on only in an export with the feature `concept`, or with `-- --concept`. Its saves have a folder of their own.

- Browser: `tools/concept/web.sh <commit> <empty folder>`. It works on a copy, so `export_presets.cfg` and CI stay as they are.
- Nothing is cleared to make room for another animal. The one you have stays until the new one is kept (one write, in one step), a fight's save says
  whose it is (each kept pet has a mark of its own: `pet_recipe.gd`, `store`), and what the myth maker is trying has a file of its own (`new_pet.gd`, `TRIED`), so the interview is left alone.
- `tests/test_concept.gd` walks the whole way, won and lost, and every way back, with saves that fail.
- Not known yet: how it runs on a real iPhone, and what the longest wait is there while an animal grows.
