# Tuning the pet quiz
Only needed if you change animals, questions or their trait numbers. Plain Node, no packages. Works in this folder.
1. `node tune.js`, then `node refine.js`, then `node refine2.js`: they even out how often each animal comes up and write tuned.json.
2. `node proof.js all` and `node proof.js taste`: every possible run, and 200,000 players with strong tastes. Last result, with the 12 hand-shaped
   animals: each leads 6.8 to 10.6 percent of runs (even would be 8.3) and is in 21.7 to 26.5 percent of pets (even is about 25). 81 percent of runs
   give three animals.
3. Copy tuned.json into `tuned` in assets/pets/pet_quiz.json, and carry changed animals and questions into the two JSON files there. Then
   `node fixture.js > ../../tests/fixtures/pet_quiz_page.json` (400 interviews), or test_quiz_matches_the_page fails.
Which animals the quiz can pick is OPEN in load.js, the same list as SHAPED in scripts/pets/pet_recipe.gd. Adding one means tuning again.
The game itself reads only assets/pets/*.json and scripts/pets/pet_quiz.gd.
