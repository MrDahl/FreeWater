import "./style.css";
import { waters, catalog, catchFish, sale } from "./catalog";
import { startSea } from "./sea.js";
const el = (id: string) => document.getElementById(id)!;
const panel = el("panel") as HTMLDialogElement,
  section = document.querySelector("section")!;
const key = "freewater-v1";
const s = {
  coins: 10000,
  xp: 0,
  loc: 0,
  bag: [] as ReturnType<typeof catchFish>[],
  fleet: { motor: 0, rod: 0, box: 0 },
  berths: waters.map(() => [0, 6]),
  tally: catalog.map(() => 0),
  record: catalog.map(() => 0),
  claimed: waters.map(() => 0),
  sold: 0,
  mult: 5,
  boost: 3,
  limit: 100,
  tracking: -1,
  time: 0,
};
try {
  Object.assign(s, JSON.parse(localStorage.getItem(key) || "{}"));
} catch {}
let phase = 0,
  timer = 0,
  mode = "",
  noStorage = false;
const ui = {
  panel,
  phase: () => phase,
  play,
  save,
  school: false,
  port: true,
  home: () => {},
  clear: () => {
    el("result").hidden = true;
    mode = "";
    hud();
  },
  location: (school: boolean, port: boolean) => {
    const label = port ? "At the dock" : school ? "Fish nearby" : "Open water";
    if (label !== mode) {
      mode = label;
      hud();
    }
  },
};
const hour = () =>
  s.time === 0 ? Math.floor(Date.now() / 30000) % 24 : s.time === 1 ? 12 : 22;
const night = () => hour() < 6 || hour() >= 19;
function hud() {
  el("place").textContent = waters[s.loc];
  el("wallet").textContent =
    s.coins.toLocaleString("en-US") + " ◉ · " + s.xp + " XP";
  el("clock").textContent =
    (night() ? "☾ " : "☀ ") +
    String(hour()).padStart(2, "0") +
    ":00 · " +
    ["Auto", "Day", "Night"][s.time];
  document.body.classList.toggle("night", night());
  el("dock").classList.toggle("here", ui.port);
  el("cast").textContent = ["Cast line", "Reel in", "Hook it!"][phase];
  el("status").textContent = noStorage
    ? "Storage unavailable · session only"
    : phase === 1
      ? "Wait for a bite…"
      : phase === 2
        ? "A fish is pulling!"
        : (catalog[s.tracking]?.area === s.loc
            ? "Tracking " + catalog[s.tracking].name
            : mode || "Tap water to sail") +
          " · " +
          s.bag.length +
          "/" +
          s.limit;
}
function save() {
  try {
    localStorage.setItem(key, JSON.stringify(s));
  } catch {
    noStorage = true;
  }
  hud();
}
function stop() {
  clearTimeout(timer);
  phase = 0;
  hud();
}
function showFish(id: number) {
  const g = (el("fish") as HTMLCanvasElement).getContext("2d")!;
  g.clearRect(0, 0, 300, 96);
  g.save();
  g.translate(150, 48);
  g.scale(1, 0.65 + (id % 4) * 0.1);
  const hue = (id * 137 + 34) % 360;
  function shape(points: number[][], l: number) {
    g.fillStyle = "hsl(" + hue + ",75%," + l + "%)";
    g.beginPath();
    for (const [x, y] of points) g.lineTo(x, y);
    g.closePath();
    g.fill();
  }
  shape(
    [
      [-65, 0],
      [-115, -35],
      [-101, 0],
      [-115, 35],
    ],
    58,
  );
  shape(
    [
      [-45, -16],
      [-26, -47],
      [18, -22],
    ],
    47,
  );
  shape(
    [
      [-80, 0],
      [-25, -30],
      [50, -22],
      [96, 0],
      [44, 23],
      [-18, 28],
    ],
    64,
  );
  shape(
    [
      [-80, 0],
      [96, 0],
      [44, 23],
      [-18, 28],
    ],
    82,
  );
  shape(
    [
      [20, 0],
      [-16, 23],
      [-7, 2],
    ],
    42,
  );
  g.fillStyle = "#15364a";
  g.beginPath();
  g.arc(57, -7, 5, 0, 7);
  g.fill();
  g.restore();
  el("result").hidden = false;
}
const price = (f: ReturnType<typeof catchFish>) =>
  sale(f.price, s.mult, s.fleet.box);
function play() {
  if (panel.open) return;
  if (phase === 1) {
    stop();
    return;
  }
  if (!phase) {
    if (s.bag.length >= s.limit) {
      market();
      return;
    }
    ui.clear();
    phase = 1;
    hud();
    timer = window.setTimeout(
      () => {
        phase = 2;
        hud();
        timer = window.setTimeout(stop, 4000);
      },
      (1200 + 1800 * Math.random()) * (1 - 0.15 * s.fleet.rod),
    );
    return;
  }
  stop();
  const f = catchFish(
    s.loc,
    night(),
    ui.school,
    Math.hypot(...s.berths[s.loc]) > 22,
    s.tracking,
  );
  s.bag.push(f);
  s.tally[f.id]++;
  s.record[f.id] = Math.max(s.record[f.id], f.weight);
  s.xp += s.boost * (5 + catalog[f.id].index);
  el("landing").textContent =
    catalog[f.id].name + " · " + f.weight + " kg · " + price(f) + " ◉";
  showFish(f.id);
  save();
}
function openMenu(title: string) {
  stop();
  el("heading").textContent = title;
  section.replaceChildren();
  if (!panel.open) panel.showModal();
}
function row(
  title: string,
  detail: string,
  label?: string,
  action?: () => void,
) {
  const r = document.createElement("div"),
    name = document.createElement("div"),
    d = document.createElement("small");
  r.className = "row";
  name.textContent = title;
  d.textContent = detail;
  name.append(d);
  r.append(name);
  if (label) {
    const b = document.createElement("button");
    b.textContent = label;
    b.disabled = !action;
    b.onclick = action || null;
    r.append(b);
  }
  section.append(r);
  return r;
}
function market() {
  openMenu("Market · " + s.coins + " ◉");
  if (!s.bag.length) {
    row("Empty hold", "Catch a fish to sell it here.");
    return;
  }
  row(
    "All catches",
    s.bag.length + " in your hold",
    "Sell · " + s.bag.reduce((v, f) => v + price(f), 0),
    () => sell(0, s.bag.length),
  );
  s.bag.forEach((f, i) =>
    row(catalog[f.id].name, f.weight + " kg", "Sell · " + price(f), () =>
      sell(i, 1),
    ),
  );
}
function sell(index: number, n: number) {
  for (const f of s.bag.splice(index, n)) {
    s.coins += price(f);
    s.sold++;
  }
  ui.clear();
  save();
  market();
}
function dock() {
  openMenu("Marina · " + s.coins + " ◉");
  if (!ui.port) {
    row("Free tow", "Return to the pier", "Return", () => {
      ui.home();
      dock();
    });
    return;
  }
  for (const k of ["motor", "rod", "box"] as const) {
    const a = s.fleet[k],
      cost = (a + 1) * 800;
    row(
      { motor: "Engine", rod: "Rod", box: "Cooler" }[k] + " · " + a + "/3",
      { motor: "+25% speed", rod: "15% less waiting", box: "+10% sale price" }[
        k
      ],
      a === 3 ? "Max" : cost + " ◉",
      a === 3 || s.coins < cost
        ? undefined
        : () => {
            s.coins -= cost;
            s.fleet[k]++;
            save();
            dock();
          },
    );
  }
  row("Fish market", s.bag.length + " in your hold", "Trade", market);
}
function quests() {
  openMenu("Harbor orders");
  waters.forEach((area, i) => {
    const n = s.claimed[i],
      goal = [2, 5, 10][n],
      reward = (n + 1) * 500,
      total = s.tally.slice(i * 8, i * 8 + 8).reduce((a, b) => a + b, 0);
    row(
      area,
      goal
        ? total + " / " + goal + " caught · " + reward + " ◉"
        : "All orders complete",
      goal && total >= goal ? "Claim" : undefined,
      () => {
        s.claimed[i]++;
        s.coins += reward;
        save();
        quests();
      },
    );
  });
}
function journal() {
  openMenu(
    "Journal · " + s.tally.filter(Boolean).length + "/" + catalog.length,
  );
  catalog.forEach((f, i) => {
    if (f.area === s.loc)
      row(
        f.name,
        (f.index === 7
          ? "Far offshore"
          : f.index === 6
            ? "Day"
            : f.index === 4
              ? "Night"
              : "Any time") +
          " · " +
          s.tally[i] +
          " caught" +
          (s.tally[i] ? " · " + s.record[i] + " kg best" : ""),
        s.tracking === i ? "Clear" : "Track",
        () => {
          s.tracking = s.tracking === i ? -1 : i;
          save();
          panel.close();
        },
      );
  });
}
function settings() {
  openMenu("Settings");
  for (const k of ["mult", "boost", "limit", "coins"] as const) {
    const input = document.createElement("input");
    input.type = "number";
    input.value = String(s[k]);
    input.min = String(
      k === "coins" ? 0 : k === "limit" ? Math.max(1, s.bag.length) : 1,
    );
    input.max = String(k === "coins" ? 999999999 : k === "limit" ? 999 : 100);
    input.onchange = () => {
      s[k] = Math.max(
        +input.min,
        Math.min(+input.max, Math.round(+input.value)),
      );
      input.value = String(s[k]);
      save();
    };
    const title = {
      mult: "Sale multiplier",
      boost: "XP multiplier",
      limit: "Hold capacity",
      coins: "Coins",
    }[k];
    input.setAttribute("aria-label", title);
    row(title, "").append(input);
  }
  row(
    "Travel is free",
    "Rods never wear out. Auto time advances one hour every 30 seconds.",
  );
}
el("travel").onclick = () => {
  openMenu("Free travel");
  waters.forEach((w, i) =>
    row(
      w,
      "",
      i === s.loc ? "Here" : "Sail",
      i === s.loc
        ? undefined
        : () => {
            s.loc = i;
            ui.clear();
            panel.close();
            save();
          },
    ),
  );
};
el("close").onclick = () => panel.close();
el("cast").onclick = play;
el("options").onclick = settings;
el("jobs").onclick = quests;
el("book").onclick = journal;
el("market").onclick = market;
el("dock").onclick = dock;
el("clock").onclick = () => {
  s.time = (s.time + 1) % 3;
  save();
};
setInterval(hud, 2000);
hud();
try {
  startSea(s, ui);
} catch (error) {
  console.warn(error);
  mode = "3D unavailable · dock fishing";
  hud();
}
