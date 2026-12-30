# FreeWater Harbor • 0.6.0

A landscape, offline fishing adventure for Android. The active project lives in **godot/**. Open project.godot in Godot 4.5.1 or later and press F5.

## Your first morning

Tap a bundle with a gold marker to sail to it. Five pieces of wood repair the fishing hut under **Build**. Cast a line and wait for **Hook!** before tapping again. Sell fish and claim orders at the Market. **Home** brings you back to the pier and refreshes the floating supplies.

- A workshop doubles the wood in each bundle. The lighthouse doubles the market payout.
- Four fishing areas share the island layout and building progress. Each coast has its own fish list and palette.
- Adjust XP, sales and wood in Settings. Travel and construction take no real-world time.
- Tap open water to steer around headlands. Route planning is manual.

## Testing and Android

From godot/ run `godot --headless -- test` to check the opening progression. The GitHub Actions workflow runs tests, captures two in-engine views and signs an ARM64/x86_64 test APK. The application ID is dk.marcdahl.freewater.harbor, separate from the [legacy web build](WEB.md). No account, external assets or internet permission are required to play.

The Godot build starts with a new save. Progress is stored in user://harbor.save. Uninstalling clears that data. Debug keys are temporary and can differ between CI runs. This prototype does not yet include every feature of the web edition.
