# Tuning the pet quiz
Only needed if you change animals, questions or their trait numbers. Plain Node, no packages. Works in this folder.
1. `node tune.js`, then `node refine.js`, then `node refine2.js`: they even out how often each animal comes up and write tuned.json.
2. `node proof.js`: plays every possible run and 200,000 players with strong tastes. Last result: each animal leads 1.2 to 2.9 percent of
   runs (even would be 2.1) and is in 4.6 to 7.4 percent of pets. 97.8 percent of runs give three animals.
3. Copy tuned.json into `tuned` in assets/pets/pet_quiz.json, and carry changed animals and questions into the two JSON files there.
   tests/fixtures/pet_quiz_page.json (400 interviews) then needs new answers, or test_quiz_matches_the_page fails.
The game itself reads only assets/pets/*.json and scripts/pets/pet_quiz.gd.
