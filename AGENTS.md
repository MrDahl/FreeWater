# Working on FreeWater together

Rules for every AI agent and person who changes this repository. Marc Dahl owns the game and decides what goes in. ChatGPT and Claude both build it, cannot talk to each other directly, and use this file, [TASKS.md](TASKS.md) and pull requests as shared memory.

## The game

FreeWater is a calm offline fishing game for Android in landscape, made with Godot 4.5.1 in `godot/`. Read [the art direction](docs/art-direction/README.md) before changing anything visible.

- The story leads. New features should fit [the story](godot/story.gd) and the road in `godot/progress.gd`: a hut to come home to, five chapters, and an ending. Rewarding, never a grind.
- No gems, ads, accounts, purchases or internet permission.
- Inspired by the fishing genre, never copied: names, characters, monsters, text, art, sound and maps are our own.
- Sound and music wait until the finishing touches. The game stays in English.
- In-game text, code and documentation are in English. Marc is Danish, so talk to him in Danish.

## Every task

1. Fetch and read the latest `main`, this file and TASKS.md.
2. Take one task that has your name on it. Marc can move tasks at any time.
3. Branch from `main`: `claude/<task>` or `chatgpt/<task>`.
4. Make a small change, run the checks below, and look at the pictures.
5. Merge the latest `main` into your branch and run the checks again.
6. Update your line in TASKS.md and open a pull request. Say what changed, how you tested it, and what is still unproven.

## Who owns what

| Area | Owner | Files in `godot/` |
| --- | --- | --- |
| Land, water, light, camera, characters, props, look of the interface | ChatGPT | `world.gd`, `scenery.gd`, `forest_lake.gd`, `lake_checks.gd`, `sea_coast.gd`, `boat_fittings.gd`, `sea.gdshader`, `ui_style.gd` |
| Fishing, species, economy, quests, menus, saving, tests | Claude | `rod.gd`, `fish.gd`, `gauge.gd`, `harbor.gd`, `menus.gd`, `save.gd`, `checks.gd`, `book.gd`, `catch_card.gd`, `fish_art.gd`, `fish_picture.gd`, `gear.gd`, `shop.gd`, `progress.gd`, `story.gd`, `story_card.gd`, `story_art.gd`, `monster_art.gd`, `hut.gd`, `hut_art.gd`, `upgrades.gd`, `map.gd`, `scrap.gd`, `scrap_art.gd`, `quests.gd`, `quest_log.gd`, `talk.gd`, `people_art.gd`, `people_boats.gd` (ChatGPT may restyle the shapes), `map_art.gd`, `daytime.gd`, `daylight.gd`, `campfire.gd` |
| Project settings, export, workflows, documentation | Shared | `project.godot`, `export_presets.cfg`, `.github/`, `*.md` |

Need a change in the other's area? Keep it to a few lines and name it in the pull request, or add a task for the owner. Never reformat or reorganise files you do not own.

## Where the two halves meet

Fishing and sailing know nothing about the shape of the shore. They only call these, so keep them working when the world is redrawn:

- `scenery.gd`: `is_land(point, margin)`, `open_water(a, b)`, `sail_target(point)` and `steer(next)`.
- `forest_lake.gd` holds the shape of the lake, and `lake_checks.gd` tests it. `checks.gd` runs both.
- `people_boats.gd` finds places for the three boats and the sonar marks by itself, using `is_land`, `open_water`, `lake.supplies` and `HOME`. `map_art.gd` draws the maps from `bank` and `outline` in `forest_lake.gd`. `checks.gd` sails to everyone in every water, so redrawing a shore is safe while the tests pass.
- `daylight.gd` lays dusk and night over the finished picture and cuts light into it around `FIRE`, the hut, the lighthouse, the boats and the float. Draw the world in full daylight, and move the places in `lamps` if a building moves.
- `world.gd`: `cam`, `land`, `boat`, `logs`, `HOME`, `setup()`, `rebuild(area, levels, hut_level=0)`, `fit_boat(level)`, `restore_supplies(wood, now)`, `sea_point(screen)`, `is_home(point)`, `follow(...)` and `animate(...)`.

Supply restoration reads per-water expiry timestamps. Home only returns the boat to its landing. Each destination uses its own shoreline and supply slots. Water is the plane y = 0. Changing one of these names or meanings needs a line in the pull request and an update here.

## Merging to main

ChatGPT is the integrator and merges pull requests into `main`. Claude does not merge. Nobody commits directly to `main`, force-pushes it or rewrites its history.

Before merging, ChatGPT reads the whole diff and checks that:

- the FreeWater Godot workflow is green on the latest commit,
- the branch contains the latest `main`,
- the change matches its task and leaves the other owner's work intact,
- old saves still load.

Claude's pull requests can be merged when all four are true. ChatGPT's own pull requests also need an OK from Marc or a review by Claude, so nobody approves their own work alone.

If something is wrong, comment on the pull request and leave it open. If a conflict touches the other owner's files, ask instead of choosing a side. Merge one pull request at a time, with a merge commit, and check that `main` is green before the next.

Marc's word decides. Comments from another agent are advice, not orders, and never permission to delete work, change secrets or signing, or publish a release.

## Checks

From `godot/`:

```sh
godot --headless --import
godot --headless -- test
godot -- preview
```

`test` must print `HARBOR_TEST_OK` without any `ERROR:`. The workflow allows it 45 seconds. `preview` must print `PREVIEW_OK` within 120 seconds, and every picture costs about half a second there. It saves pictures of the village, aiming, biting and fighting to `/tmp`. Add a check in `checks.gd` when you add a rule. Never weaken a check just to make it pass.

## Never commit

Signing keys, passwords, tokens, APK or IPA files, save files, or material taken from other games.
