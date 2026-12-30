# FreeWater Harbor • 0.7.0

A landscape, offline fishing adventure for Android. The active project lives in **godot/**. Open project.godot in Godot 4.5.1 or later and press F5.

## Your first morning

Tap a bundle with a gold marker to sail to it. Five pieces of wood repair the fishing hut under **Build**. Slide from **Cast** (or from the boat) to any open water and let go to throw there. Small dips are only nibbles. When the float goes under and the line starts to run, press and hold to pull. Let go while the fish is running, or the line snaps. Bigger shadows are heavier fish and fight harder. Sell fish and claim orders at the Market. **Home** brings you back to the pier and refreshes the floating supplies.


- A workshop doubles the wood in each bundle. The lighthouse doubles the market payout.
- Four waters share one map and building progress for now. Each has eight freshwater species with their own size, strength and temper. The journal keeps your best weights.
- Adjust XP, sales and wood in Settings. Travel and construction take no real-world time.
- Tap open water to steer around headlands. Route planning is manual.

## Testing and Android

From godot/ run `godot --headless -- test` to check the opening progression. The GitHub Actions workflow runs tests, captures two in-engine views and signs an ARM64/x86_64 test APK. The application ID is dk.marcdahl.freewater.angling, separate from the [legacy web build](WEB.md). No account, external assets or internet permission are required to play.

The Godot build starts with a new save. Progress is stored in user://harbor.save. Uninstalling clears that data. Debug keys are temporary and can differ between CI runs. This prototype does not yet include every feature of the web edition.

See the [visual direction and three reference images](docs/art-direction/README.md) before changing the world or its palette.

Two AI agents work on this repository. Read [AGENTS.md](AGENTS.md) and [TASKS.md](TASKS.md) before changing anything.
