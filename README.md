# FreeWater Harbor • 0.8.0

A landscape, offline fishing adventure for Android. The active project lives in **godot/**. Open project.godot in Godot 4.5.1 or later and press F5.

## Your first morning

You start on the pier. Catch three fish there, and Finn lends you his boat. **Sit on pier** and **Take the boat** switch between them. Tap a bundle with a gold marker to sail to it. Five pieces of wood repair the fishing hut under **Build**. Slide from **Cast** (or from the boat) to any open water and let go to throw there. Small dips are only nibbles. When the float goes under and the line starts to run, press and hold to pull. Let go while the fish is running, or the line snaps. Bigger shadows are heavier fish and fight harder. Sell fish and claim orders at the Market. **Home** brings you back to the landing in your current water. Choosing the current destination does nothing.


- Each of four bundles per water gives 1–2 wood, always 2 with the workshop. Each returns after 15 minutes away from the pickup spot. The lighthouse doubles the market payout.
- Forest Lake, Alder Brook, Mountain Lake and Mist Marsh have separate banks, fish populations and wood timers. The village is at Forest Lake and upgrades apply everywhere. Caught fish leave their slot empty for two minutes. Local timers continue while the game is closed. Each has eight freshwater species with their own size, strength and temper. Every catch is shown on screen, and the fish book keeps a picture, a count and your best weight for each species.
- **Tackle** sells three better rods and three kinds of bait. Bread is always free. Rods wear slowly and never break, and Finn mends them for free at Forest Lake.
- Adjust XP and sales in Settings. Travel and construction take no real-world time.
- Tap open water to steer around headlands. Route planning is manual.

## Testing and Android

From godot/ run `godot --headless -- test` to check the opening progression. The GitHub Actions workflow runs tests and captures in-engine views of all four waters. Only a manual run of FreeWater Godot signs an ARM64/x86_64 test APK. The application ID is dk.marcdahl.freewater.angling, separate from the [legacy web build](WEB.md). No account, external assets or internet permission are required to play.

The Godot build starts with a new save. Progress is stored in user://harbor.save. Uninstalling clears that data. Debug keys are temporary and can differ between CI runs. This prototype does not yet include every feature of the web edition.

See the [visual direction and three reference images](docs/art-direction/README.md) before changing the world or its palette.

Two AI agents work on this repository. Read [AGENTS.md](AGENTS.md) and [TASKS.md](TASKS.md) before changing anything.
