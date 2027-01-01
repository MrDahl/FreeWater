# Tasks

One line per task. Status is `next`, `working`, `review` or `done`. Marc sets the order.

**Goal now:** the whole story playable and pleasant from the first cast to the ending, in the shared [art direction](docs/art-direction/README.md).

## The world, begun by ChatGPT

| Status | Task | Done when |
| --- | --- | --- |
| done | Review and merge PR 1, then the teamwork PR | `main` is green |
| done | Forest lake: one hand-shaped shore with paths, hut, brook and bridge instead of round islands | The four shore functions in `scenery.gd` match what is drawn, and tests pass |
| done | Clear shallows with stones, sunken logs and plants, fading to deep water | Float, line and fish are easy to see on a phone |
| done | Four distinct maps and persistent supplies | Travel never resets pickups, each bundle gives 1–2 wood |
| done | Angler in a yellow raincoat, able to sit on the pier or stand in the boat | He faces the cast and holds the rod |
| done | Campfire, rowing boat, canoe, wood pile, signs and tackle box | Props stay out of the casting area |
| done | Preserve interrupted story milestones, boat cargo and a fully upgraded sea finale | Reloading a catch resumes once, and the final chart and gear are both required |
| done | Open Sea: replace the simple coast in `sea_coast.gd` with a real one, with swell and weather | It feels large and a little dangerous, and all shore checks pass |
| done | The boat changes with its four levels, `data.up.boat` | Each upgrade can be seen on the water |
| done | The hut on the shore changes with `data.up.hut` | Three clear stages, from drafty to proper home |
| done | Moby Dick, Kraken and Cthulhu in the water instead of a large fish shadow | You know which one it is before it bites |
| review | Tyres, sonar and lantern on the boat, and visible damage from `data.hull` | You can see at a glance how the boat is doing |
| done | Nicer boats and people in `people_boats.gd`: `build`, `figure` and the cargo functions. Keep names and places | You can tell all fifteen apart from the camera |
| review | Finn on the shore, near the fire | He is there from chapter 1 |

## The game

| Status | Task | Done when |
| --- | --- | --- |
| done | Teamwork rules, and `harbor.gd` split into focused files | Game behaves as before |
| done | Freshwater species such as trout, perch, pike and catfish, with their own size and fight | Old catches in saved games are kept |
| done | Fish book with a picture of all 32 species by water, best weights, and every catch shown on screen | Marc can see each fish he lands |
| done | Fish while sitting on the pier, with the boat unlocked later | Casting works the same from both |
| done | Something to spend coins on: rods, bait and free repairs at the hut | A new player always earns more than a trip costs |
| done | Story in five chapters, the hut as base, room for fish, upgrades for coins and wood, rod limits, map, and a playable Open Sea | The test plays from the first line to the ending |
| done | Scrap from the bottom, what it becomes, a boat that can be hurt, and the sonar | Cthulhu cannot be landed without tyres, and nobody can get stuck |
| done | Three people in boats in every water, thirty favours, and torn maps to lay as a puzzle | The test helps everyone, lays every piece and reaches the ending |
| done | Day and night inside the game, with the campfire passing time | No fish needs the real clock |

## Next

| Status | Task | Done when |
| --- | --- | --- |
| review | Seven bags, dearer upgrades and a longer chapter 1 | Chapter 1 takes about a quarter more fishing |
| review | Softer, living graphics after Marc's three pictures, and a lived-in Alder Brook | It looks like the pictures and costs less than before |
| review | Much lighter drawing, and a choice of quality in Settings | At least twice as fast here, and looks as good |
| review | From Marc's video of the sea: gulls with their own places, land to the edge of a wide screen, softer foam, room between boats | Gulls ignore the boat until it comes close, and no bare ground shows |
| review | An open sea to get lost on, boats that can be shoved, repairs that cost money, and back to the same water from the hut | Out there nothing else is in sight, one bump costs 2% of the hull, and a percent costs 90 coins |
| review | A bottom rod from Finn for scrap, and a town that says thanks for clean water | The fishing rod never finds scrap, the bottom rod does 60% of the time |
| review | One legend at a time, found with the sonar far out, all three in 3D | Never two at once, and the rules for getting away hold |
| review | A new look for every screen: own icons, new lettering, paper and painted wood | Everything can be read and hit with a thumb on his phone |
| review | Every scene, the hut from the inside and the map in 3D, and repainted puzzle maps | They look as good as the lake, and turning a page does not stutter on his phone |
| review | An icon, a title picture with everybody in it, and a button that makes everything ready for the legends | The icon is easy to spot on his phone, and one button leads to the first boss |
| review | Each legend is met once, and after the ending a hunt for a giant of every kind | The book shows best, biggest and stars, and no legend comes back |
| review | People sit on the logs, and hands hold what they carry, Cthulhu with his mug too | Nobody floats, and nothing hangs in the air |
| review | Favours in pictures, saves that survive a dead battery, a back button that goes back, and random weather | Somebody who does not read the text knows what to do, and the phone never closes the game by accident |
| review | Music, sounds and surroundings, all made for the game, with their own settings | Every water, screen and legend has its own music, and the sliders work on his phone |
| next | Marc plays on his phone, and what he finds is fixed | Casting, night, text and the puzzle feel right, and it runs smoothly |

## Later

Last of all, as finishing touches: app id and signing together with Marc. The game stays in English.
