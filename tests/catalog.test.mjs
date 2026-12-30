import test from "node:test";
import assert from "node:assert/strict";
import { catalog, sale, catchFish } from "../src/catalog.ts";
test("sales apply the cooler bonus", () => assert.equal(sale(100, 5, 2), 600));
test("fish respect regional, daylight and distance limits", () => {
  const seen = new Set();
  for (let a = 0; a < 4; a++)
    for (const dark of [true, false])
      for (const far of [true, false])
        for (let n = 0; n < 100; n++) {
          const f = catchFish(a, dark, true, far, -1, () => n / 100),
            item = catalog[f.id];
          assert.equal(item.area, a);
          assert.notEqual(item.index, dark ? 6 : 4);
          if (!far) assert.notEqual(item.index, 7);
          seen.add(f.id);
        }
  assert.equal(seen.size, catalog.length);
});
