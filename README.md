# FreeWater

An offline fishing game for the browser and Android. Sail from Pearl Cove, find schools on the radar and build a journal across four fishing areas. Travel is free and the market pays five times the base price by default.

## Play

Tap the water to steer. Select **Cast line** and wait for **Hook it!** before tapping again. Sell catches at the Market, upgrade the boat at the Marina and choose a species to track in the Journal. Settings let you adjust the economy. Devices without WebGL can fish from the dock.

Progress stays in local browser or app storage. Clearing that storage or uninstalling the app can erase your game. Local HTML saves may depend on the browser and file path.

## Development

Use Node.js 24 and npm. The initial dependency download requires a connection.

```sh
npm ci
npm test
npm run dev
```

- Run `npm run portable` to create the self-contained file `dist/FreeWater.html`.
- Edit `src/catalog.ts` for fish and catch rules, `src/main.ts` for gameplay and `src/sea.js` for the Three.js scene.
- Run `npm run android` to build the web app, generate or sync the Capacitor project and remove the Internet permission from the app manifest.
- With JDK 21 and Android SDK 35 installed, run `cd android && ./gradlew assembleDebug`. On Windows use `gradlew.bat assembleDebug` inside the android folder. The output is `android/app/build/outputs/apk/debug/app-debug.apk`.

The Android debug workflow produces a test APK. Debug keys may differ between builds. Keep a stable private signing key for releases.

## Scope of 0.5.0

This English prototype uses procedural scenery and 32 fish. It starts a fresh save. Earlier private catalogs, artwork, save codes and line tension are outside this version. No account or game server is required.
