# The pet maker, the quiz and the hand edit

A pet is a **recipe**: two to five animals, eleven parts, a color, a name and up to three moves. The body grows from it on the
player's own device every time. No model is saved, sent or shipped.

| File | What it does |
|---|---|
| `scripts/new_pet.gd`, `scenes/new_pet.tscn` | The screen: interview, the pet it leads to, hand edit, keep. Signal `kept(recipe)`; `NewPet.after` is the scene it goes to next |
| `scripts/pets/pet_quiz.gd` | Interview rules: `next(log)`, `pet(log)`, `reasons`, `notes` |
| `scripts/pets/pet_recipe.gd` | The recipe: `clean` (use on anything from a file or a friend), `swap`, `give`, `paint`, `toggle`, `fighters`, `store`, `kept` |
| `scripts/pets/pet_maker.gd` | Grows the body. Safe on any thread. `coarse` 1.55 for a quick draft |
| `scripts/pets/pet_parts.gd` | Horns, wings, backs, tails, faces, arms, claws |
| `scripts/pets/pet_ink.gd` | Lays one ink mark per lock of fur, scale or feather |
| `scripts/pets/made_pet.gd` | Makes the PetData the game already uses, and puts the locked look on it (`dress`) |
| `scripts/pets/pet_stage.gd` | A meadow with one grown pet, for the screen above |
| `assets/pets/pet_animals.json`, `pet_quiz.json` | 48 animals, 18 questions. Every line is a draft waiting for a writing review |

## Using a kept pet
```gdscript
const Recipe = preload("res://scripts/pets/pet_recipe.gd")
var r := Recipe.kept()                                          # {} if there is none
var beast := Beast.make("pet", "")
beast.made = MadePet.data(PetMaker.build(r))                    # build() on a thread, data() on the main one
add_child(beast)                                                # same bones, so every walk and attack works
var moves := Recipe.fighters(r).map(func(k): return Recipe.move(r, k))
```

## Good to know
- Saves: `user://pet.json` (kept) and `user://new_pet.json` (half finished). Both go through save_game.gd. The fight's save is untouched.
- Every pet has all 34 bones. A long body (snake, eel or centipede leading) has leg bones that hold nothing: the pounce and dive poses
  push such a pet into the ground, so it needs its own versions of the moves (scope, section 4).
- Moves other than pounce, strike and dive are words only. The fight has to build them.
- `mark` on pet_3d.gd is the size of the ink on screen: 1 up close, about 1.5 for the fight camera, like mix_look.gd.
- Nothing here is on the title screen or in autoplay yet.
- A browser build has no spare threads, so the screen stands still while a pet grows there (about 2 to 4 seconds on a cloud computer).
- Threaded loops: no `%`, no calls on objects, no shared constant arrays. Any of them makes Godot's threads wait for each other.
- Shells (turtle, beetle) are laid over the back they land on: the skin is felt out first, the dome stands off it and the lip turns under
  into it. They and the penguin's flippers no longer match the quiz page's own drawing point for point; the rest of the body still does.
- A wing carries only the skin near it. Before, a haunch wider than the chest folded with the wing and tore.

## Colors (Duff, Dec 24 2026: "1, all over", "And customizable at the pet screen")
- The rule and its numbers are the art lane's: `scripts/color_rule.gd`, copied unchanged from files/wildmade/locked-look/color-rule. Baked
  pets use it on their sheets. A grown pet has no sheets, so `PetMaker.colors_of` reads the leader from its three colors (main 60, second
  28, markings 12) and moves each borrowed part's own colors with it. The leader is the animal that gives the coat.
- A borrowed part keeps its own light and dark: an eagle's pale head stays pale. The leader's own parts are left alone. Eyes too.
- Feathers, glass, shells, horns and spare arms go through a small table a group, made with the same rule (`MadePet.swaps`), so a new
  color is instant.
- The player's changes are saved as names in `recipe.colors`, for example `{"all": ["Blue", "", ""], "wings": ["Violet", "", ""]}`. ""
  matches. A part they pick colors for wears exactly those: dark goes to markings, middle to main, light to second.
- `MadePet.color(body, colors)` changes a standing pet at once. Nothing grows again.
- Penguin and manta wings, shark and orca fins, the croc's ridge and the zebra's mane are part of the skin, so they wear the coat's colors.
- Beaks, noses, whiskers, claws and gold never change.
