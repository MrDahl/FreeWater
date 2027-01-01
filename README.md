# FreeWater Harbor • 0.8.0

A landscape, offline fishing adventure for Android. The active project lives in **godot/**. Open project.godot in Godot 4.5.1 or later and press F5.

## The story

An old programmer sells everything and moves into a small hut by a lake. He learns to fish, meets Finn, borrows a boat, and works his way through five waters to the open sea and what lives there. Offline simulations suggest about five to six hours. Real play time has not been measured. From the first chapter people talk about the board in the harbour of Freewater, where the last line waits for a legend.

## How it plays

- You start on the pier. Slide from **Cast** to open water and let go. Small dips are only nibbles. When the float goes under and the line runs, press and hold to pull. Let go while the fish is running.
- After three fish, Finn lends you his boat. **Sit on pier** and **Take the boat** switch between them.
- **Hut** is the base. Sell the catch, upgrade, buy tackle, choose a water on the map, and see what the next chapter asks for.
- With nothing but his hands there is room for 5 fish. A plastic bag, cooler bag, backpack, picnic basket, duffel bag and old chest give room for 8, 11, 15, 19, 24 and 29.
- Three people wait in their boats in every water, marked with **!**. Tap one to sail over. They ask for fish, scrap, wood or, from chapter 3, a scan of marked spots with the sonar. Every favour gives a piece of the torn map to the next water. Lay the pieces yourself under **Quests**. At sea, complete the chart and fully upgrade your gear to meet the legends.
- A chapter is done when you have caught all eight species there, the map is whole and you have the upgrades it asks for. Species you miss grow more likely the longer you look.
- A day lasts 16 minutes and only passes while you are outside. Every fish bites at every hour, but each has one part of the day when it bites more. The fish book and Finn know when. **Sit by the fire**, in the hut or by tapping it, to wait for dawn, midday, dusk or night. Time can be stopped in **Settings**.
- A fish he has never caught is only a shadow. Once the species is in the book, it shows its colours in the water.
- The weather changes by itself, at random: clear, clouds, rain, storm or fog, and snow at Mountain Lake. Every fish bites in all of it, and each likes one kind a little better. The fish book says which. **Settings → Weather** can hold it still.
- What people ask for is shown as a picture with a count, in the conversation, under **Quests** and at the edge of the water. Tap a gold slip to sail over and hand it in.
- The back button, or a swipe from the edge, goes one step back. On the water it takes two to leave.
- **Settings → Sound and music** has a slider and a switch each for music, sounds and nature. All of it is made for the game by `tools/sound`.
- **Settings → Graphics** chooses between Low, Medium and High. **Show speed** shows pictures per second. Both belong to the phone and survive a new game.
- Rods have a weight limit. A fish far above it always wears the line through.
- Wood floats in the water and comes along with some catches. It is used for upgrades together with coins.
- Finn's boat adds room for 2 fish, and every new hull adds 2 more.
- The three legends of the sea come in order, and never more than one is up. When everything is upgraded, sail at least 110 m from the harbour and use the sonar. A shadow appears. It only bites on the Leviathan rod with Giant's feast. If it gets away, find it again with the sonar. After the second time it stays, and you can simply cast again. Each is met once. After the ending they are left in peace.
- The fish book shows your best of every kind against the biggest there is. At 90% it earns a star, and there are 37 to find. After the ending big fish are more common, and the sonar calls up what the book needs most. Simulations suggest about 700 catches for every star.
- Tap the bait button on the water to change bait.
- In chapter 2 Finn hands over the bottom rod. Change rods with the button at the bottom of the screen. Cast it, let it sink and hold to drag: six times out of ten it brings up scrap. The fishing rod only catches fish. The town of Freewater notices the cleaner water and says thanks after 10, 30 and 60 things. With a workshop scrap it becomes tyre fenders, a homemade sonar, a bottle lantern, tin lures and a boot garden.
- Big fish damage the boat, and tyres protect it. A boat that takes on water cannot be fished from until it is patched at the hut, for 90 coins per percent and a little wood. The pier is always safe.
- Other boats can be shoved about, just because. Each bump costs 2% of the hull, whatever boat you have. On the way to talk to someone he keeps clear.
- Hold a finger on the water to keep sailing. The open sea goes on until neither land nor boats are in sight, and a button leads back to the harbour.
- Go fishing in the hut leads back to the water you came from.
- The sonar charges with every catch and calls a big fish up beside the boat.
- The game opens with everybody in one picture. Tap it to go on from where you left.
- **Settings → Upgrade all, meet bosses** is for testing. It buys and builds everything, keeps what you have, and puts you far out at sea with the sonar ready. It needs a second tap and cannot be undone.
- **Settings** has a sale multiplier, extra coins, and a switch that opens all waters. **Start a new story** erases progress.

Prices, needs and pace live in `progress.gd` and `gear.gd`, the words in `story.gd` and `quests.gd`. The test plays the whole story and prints how long it takes. Older saves keep their coins, catches, rods and waters, and continue at chapter 4.

## Testing and Android

From godot/ run `godot --headless -- test` to check the opening progression. The GitHub Actions workflow runs tests and captures in-engine views of all four waters. Only a manual run of FreeWater Godot signs an ARM64/x86_64 test APK. Run on `main`, it also replaces the [newest test build](https://github.com/MrDahl/FreeWater/releases/download/test/FreeWater.apk). The repository secret `TEST_KEY` holds the key for test builds. It is never used for a shop. The application ID is dk.marcdahl.freewater.angling, separate from the [legacy web build](WEB.md). No account, external assets or internet permission are required to play.

The Godot build starts with a new save. Progress is stored in user://harbor.save. Uninstalling clears that data. Debug keys are temporary and can differ between CI runs. This prototype does not yet include every feature of the web edition.

See the [visual direction and three reference images](docs/art-direction/README.md) before changing the world or its palette.

Two AI agents work on this repository. Read [AGENTS.md](AGENTS.md) and [TASKS.md](TASKS.md) before changing anything.
