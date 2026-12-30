export const waters = ["Pearl Cove", "Pine Reach", "Frost Sound", "Ember Bay"];
export const catalog = [
  [
    "Damselfish",
    "Bonefish",
    "Trevally",
    "Reef ray",
    "Moon wrasse",
    "Coral grouper",
    "Copper fin",
    "Sun chaser",
  ],
  [
    "Perch",
    "White bass",
    "Brown trout",
    "Pike",
    "Lake eel",
    "Burbot",
    "Golden carp",
    "Reed giant",
  ],
  [
    "Capelin",
    "Chum salmon",
    "Halibut",
    "Cod",
    "Wolf eel",
    "Skate",
    "Ice char",
    "Aurora whale",
  ],
  [
    "Mullet",
    "Snook",
    "Mackerel",
    "Dorado",
    "Lanternfish",
    "Blue shark",
    "Sailfish",
    "Ember squid",
  ],
].flatMap((list, area) => list.map((name, index) => ({ name, area, index })));
export function catchFish(
  area: number,
  night: boolean,
  school: boolean,
  offshore: boolean,
  focus: number,
  random = Math.random,
) {
  const pool = catalog
    .map((f, id) => ({ id, ...f }))
    .filter(
      (f) =>
        f.area === area &&
        (f.index !== 4 || night) &&
        (f.index !== 6 || !night) &&
        (f.index !== 7 || offshore),
    );
  const weights = pool.map(
    (f) =>
      ((f.id === focus ? 6 : 1) * (school && f.index > 3 ? 3 : 1)) /
      (1 + f.index),
  );
  let r = random() * weights.reduce((a, b) => a + b, 0);
  const f = pool[weights.findIndex((w) => (r -= w) <= 0)]!;
  const weight = Number(
    ((0.2 + random()) * (1 + f.index * f.index)).toFixed(2),
  );
  return { id: f.id, weight, price: Math.round(10 + weight * 3 + f.index * 8) };
}
export const sale = (base: number, mult: number, box: number) =>
  Math.round(base * mult * (1 + box * 0.1));
