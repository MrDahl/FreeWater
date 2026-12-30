import { readFileSync, writeFileSync } from "node:fs";
function read(path) {
  return readFileSync(path, "utf8");
}
const page = read("dist/index.html")
  .replace(
    /<script [^>]*src="(\/assets\/[^"]+.js)"><\/script>/,
    (_, path) =>
      '<script type="module">' +
      read("dist" + path).replace(/<\/script/gi, "<\\/script") +
      "</script>",
  )
  .replace(
    /<link [^>]*href="(\/assets\/[^"]+.css)">/,
    (_, path) => "<style>" + read("dist" + path) + "</style>",
  );
if (page.includes('="/assets/'))
  throw Error("External asset in portable build");
writeFileSync(
  "dist/FreeWater.html",
  page + "\n<!--\n" + read("node_modules/three/LICENSE") + "\n-->",
);
