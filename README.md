# FreeWater Harbor • 0.8.0

A landscape, offline fishing adventure for Android. The active project lives in **godot/**. Open project.godot in Godot 4.5.1 or later and press F5.

## The story

An old programmer sells everything and moves into a small hut by a lake. He learns to fish, meets Finn, borrows a boat, and works his way through five waters to the open sea and what lives there. It has an ending, and takes about five to seven hours in all.

## How it plays

- You start on the pier. Slide from **Cast** to open water and let go. Small dips are only nibbles. When the float goes under and the line runs, press and hold to pull. Let go while the fish is running.
- After three fish, Finn lends you his boat. **Sit on pier** and **Take the boat** switch between them.
- **Hut** is the base. Sell the catch, upgrade, buy tackle, choose a water on the map, and see what the next chapter asks for.
- The backpack holds 10 fish. Upgrades give room for 20 and 40.
- A chapter is done when you have caught all eight species there and have the upgrades it asks for. Species you miss grow more likely the longer you look.
- Rods have a weight limit. A fish far above it always wears the line through.
- Wood floats in the water and comes along with some catches. It is used for upgrades together with coins.
- The three legends of the sea come one at a time, in order.
- **Settings** has a sale multiplier, extra coins, and a switch that opens all waters. **Start a new story** erases progress.

Prices, needs and pace live in `progress.gd` and `gear.gd`, the words in `story.gd`. The test plays the whole story and prints how long it takes. Older saves keep their coins, catches, rods and waters, and continue at chapter 4.

## Testing and Android

From godot/ run `godot --headless -- test` to check the opening progression. The GitHub Actions workflow runs tests and captures in-engine views of all four waters. Only a manual run of FreeWater Godot signs an ARM64/x86_64 test APK. The application ID is dk.marcdahl.freewater.angling, separate from the [legacy web build](WEB.md). No account, external assets or internet permission are required to play.

The Godot build starts with a new save. Progress is stored in user://harbor.save. Uninstalling clears that data. Debug keys are temporary and can differ between CI runs. This prototype does not yet include every feature of the web edition.

See the [visual direction and three reference images](docs/art-direction/README.md) before changing the world or its palette.

Two AI agents work on this repository. Read [AGENTS.md](AGENTS.md) and [TASKS.md](TASKS.md) before changing anything.
