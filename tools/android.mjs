import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { execFileSync } from "node:child_process";
function cap(operation) {
  execFileSync(
    process.execPath,
    ["node_modules/@capacitor/cli/bin/capacitor", operation, "android"],
    { stdio: "inherit" },
  );
}
if (!existsSync("android")) cap("add");
cap("sync");
const path = "android/app/src/main/AndroidManifest.xml";
const manifest = readFileSync(path, "utf8")
  .replace(
    /<uses-permission android:name="android.permission.INTERNET"\s*\/>/g,
    "",
  )
  .replace("<application", '<application android:usesCleartextTraffic="false"')
  .replace(
    /(android:usesCleartextTraffic="false"\s*)+/g,
    'android:usesCleartextTraffic="false" ',
  )
  .replace('android:allowBackup="true"', 'android:allowBackup="false"');
if (manifest.includes("android.permission.INTERNET"))
  throw Error("Unexpected network permission");
writeFileSync(path, manifest);
