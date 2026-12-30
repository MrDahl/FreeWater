import * as T from "three";
export function startSea(s, ui) {
  const { panel, play, save: sync } = ui;
  const sea = document.querySelector("#sea"),
    renderer = new T.WebGLRenderer({ canvas: sea, antialias: true }),
    scene = new T.Scene(),
    camera = new T.OrthographicCamera(-16, 16, 30, -30, 0.1, 240);
  renderer.setPixelRatio(Math.min(1.6, devicePixelRatio));
  let W, H;
  function resize() {
    W = sea.clientWidth;
    H = sea.clientHeight;
    let h = (16 * H) / W;
    Object.assign(camera, { top: h, bottom: -h });
    camera.updateProjectionMatrix();
    renderer.setSize(W, H, false);
  }
  resize();
  new ResizeObserver(resize).observe(sea);
  const light = new T.DirectionalLight(0xfff0ce, 2.1);
  light.position.set(-15, 26, 10);
  scene.add(light, new T.HemisphereLight(0xfffaff, 0x92b7cc, 1.9));
  function mesh(geo, color, parent = scene) {
    let o = new T.Mesh(
      geo,
      new T.MeshStandardMaterial({
        color,
        side: T.DoubleSide,
        flatShading: true,
      }),
    );
    parent.add(o);
    return o;
  }
  function model(id, color, parent = scene) {
    const shapes = {
      sandbar: () => new T.CylinderGeometry(21, 27, 3, 14),
      rock: () => new T.DodecahedronGeometry(0.09),
      stone: () => new T.IcosahedronGeometry(0.085),
      tower: () => new T.CylinderGeometry(2.6, 5, 28, 12, 16),
      sub: () => new T.CapsuleGeometry(1, 3, 5, 10).rotateX(Math.PI / 2),
      barge: () => new T.BoxGeometry(3, 2, 6),
      hull: () =>
        new T.CylinderGeometry(2.4, 1.8, 1.7, 8)
          .scale(1, 1, 1.85)
          .translate(0, 0.35, 0),
      deck: () =>
        new T.CylinderGeometry(2.1, 2.1, 0.2, 8)
          .scale(1, 1, 1.8)
          .translate(0, 1.2, 0),
      cabin: () => new T.BoxGeometry(2.6, 1.6, 2.35).translate(0, 2, 0.35),
    };
    const geo = shapes[id]();
    return mesh(geo.index ? geo.toNonIndexed() : geo, color, parent);
  }
  function at(o, x, y, z, s = 1) {
    o.position.set(x, y, z);
    o.scale.setScalar(s);
    return o;
  }
  function group(x, z) {
    let a = new T.Group();
    scene.add(a);
    return at(a, x, 0, z);
  }
  function disk(x, y, z, r, color, sy = 1) {
    let o = at(mesh(new T.CircleGeometry(r, 36), color), x, y, z);
    o.rotation.x = -Math.PI / 2;
    o.scale.y = sy;
    return o;
  }
  let islands = [
    [-6, -7, 6],
    [19, 31, 5],
    [-25, 3, 4],
    [-29, -26, 5],
    [21, -16, 7],
    [32, 10, 4],
    [-10, 27, 6],
    [3, -36, 4],
    [-35, 30, 4],
  ];
  const ocean = new T.Mesh(
    new T.PlaneGeometry(330, 330),
    new T.ShaderMaterial({
      uniforms: {
        reg: { value: 0 },
        time: { value: 0 },
        isles: { value: islands.map((a) => new T.Vector3(...a)) },
      },
      vertexShader: `varying vec2 p;void main(){p=vec2(position.x,-position.y);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}`,
      fragmentShader: `varying vec2 p;uniform float reg;uniform float time;uniform vec3 isles[9];
void main(){float d=80.;for(int i=0;i<9;i++)d=min(d,length(p-isles[i].xy)-isles[i].z);
float a=p.x+.27*sin(p.y*1.6+time),b=p.y+.15*sin(p.x*1.7+time);float n=sin(a*.5+b*1.4+time)*sin(b*3.1-time*.6)+.6*sin(a*1.4+b*4.+time);
float k=d+.36*n+.32*sin(time*1.6-d*3.);vec3 c=mix(vec3(.015,.33,.51),vec3(.02,.73,.75),exp(-max(0.,k)*.12));c=mix(c,vec3(.45,.91,.81),1.-smoothstep(.0,3.8,k));c+=.035*n+.3*smoothstep(1.36,1.59,n)+.31*(1.-smoothstep(.0,.21,abs(k-.5)));if(reg>2.5)c=c*vec3(.75,1.,.84);else if(reg>1.5)c=c*vec3(.8,.89,1.)+vec3(.08,.02,.14);else if(reg>.5)c=c*vec3(.8,.84,.72)+vec3(.025,.01,.015);gl_FragColor=vec4(c,1.);}`,
    }),
  );
  ocean.rotation.x = -Math.PI / 2;
  scene.add(ocean);
  let seed = 38;
  function rnd() {
    seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
    return seed / 4294967296;
  }
  function palm(x, z, size) {
    let root = group(x, z);
    root.scale.setScalar(size);
    for (let j = 0; j < 7; j++) {
      let leaf = mesh(
        new T.SphereGeometry(1, 6, 4),
        j % 2 ? 0x259450 : 0x46aa47,
        root,
      );
      let a = (j * Math.PI * 2) / 7;
      leaf.scale.set(0.84, 0.34, 2.75);
      leaf.position.set(-1.7 + Math.sin(a) * 1.6, 8, -1 + Math.cos(a) * 1.6);
      leaf.rotation.order = "YXZ";
      leaf.rotation.y = a;
      leaf.rotation.x = 0.3;
    }
    let trunk = mesh(new T.CylinderGeometry(0.14, 0.28, 8, 7), 0x935a32, root);
    trunk.position.set(-0.86, 4.4, -0.6);
    trunk.rotation.z = 0.21;
    trunk.rotation.x = -0.14;
  }
  function box(x, y, z, w, h, d, color, angle = 0) {
    let obj = at(mesh(new T.BoxGeometry(w, h, d), color), x, y, z);
    obj.rotation.z = angle;
    return obj;
  }
  function dock() {
    for (let i = 0; i < 17; i++)
      box(
        -6,
        0.61,
        -3 + i * 0.46,
        2.25,
        0.25,
        0.435,
        i % 2 ? 0xa66642 : 0xc98650,
      );
    for (let i = 0; i < 12; i++)
      box(-8.55 + i * 0.46, 0.61, 4.75, 0.435, 0.25, 1.3, 0xba7745);
    for (let x of [-7, -5])
      for (let z of [-2, 0.1, 2.2, 4.9]) {
        box(x, 0.68, z, 0.26, 1.36, 0.26, 0x603829);
        box(x, 1.32, z, 0.29, 0.12, 0.29, 0xffedd5);
      }
    box(-6, 2.1, -4.5, 4.5, 3.2, 3.4, 0xf3b754);
    for (let i of [-1, 1]) {
      box(-6 + i * 1.25, 4, -4.5, 3.08, 0.27, 4.45, 0xc34029, -i * 0.47);
      box(-6 + i * 1.32, 2.26, -2.76, 0.94, 1.05, 0.14, 0x2d5871);
      box(-6 + i * 1.32, 2.26, -2.65, 0.08, 1.05, 0.09, 0xffefcd);
    }
    box(-6, 1.96, -2.74, 1.03, 2.34, 0.16, 0x126675);
    box(-7.3, 4.59, -5.3, 0.57, 1.55, 0.62, 0x7d4230);
    for (let j = 0; j < 3; j++) {
      box(-6.54, 1.01, j * 0.82, 0.64, 0.65, 0.68, 0x96602f);
      box(-6.54, 1.1, j * 0.82, 0.68, 0.08, 0.72, 0xf6c86a);
    }
    let buoy = at(
      mesh(new T.TorusGeometry(0.44, 0.13, 7, 16), 0xff4226),
      -5,
      1.25,
      2.32,
    );
  }
  function pine(x, z, h, snow) {
    box(x, 1.36, z, 0.35, 2.1, 0.35, 0x614831);
    for (let j = 0; j < 3; j++)
      at(
        mesh(
          new T.ConeGeometry((1.5 - j * 0.27) * h, 2.9 * h, 7),
          snow && j > 0 ? 0xe7fbff : [0x10554e, 0x167965, 0x329265][j],
        ),
        x,
        1.5 + (1.35 + j * 1.15) * h,
        z,
      );
  }
  let worlds = [];
  for (let q = 0; q < 4; q++) {
    let first = scene.children.length;
    islands = [
      [-6, -7, 6],
      [19, 31, 5],
      [-25, 3, 4],
      [-29, -26, 5],
      [21, -16, 7],
      [32, 10, 4],
      [-10, 27, 6],
      [3, -36, 4],
      [-35, 30, 4],
    ];
    if (q)
      for (let [i, pos] of islands.entries())
        if (i > 2) {
          let [x, z, r] = pos;
          islands[i] =
            q === 3
              ? [x + 3 * Math.sin(i), z - 5 * Math.cos(i), r * 0.87]
              : q === 1
                ? [x + 4 * Math.sin(i), z + 5 * Math.cos(i), r * 0.78]
                : [x - 5 * Math.cos(i), z + 3 * Math.sin(i), r * 1.18];
        }
    dock();
    for (let [i, [x, z, r]] of islands.entries()) {
      let beach = at(
        model("sandbar", q === 2 ? 0xe4f6ff : 0xf9d58b),
        x,
        -0.34,
        z,
        r / 27,
      );
      beach.scale.y = r / 20;
      let sand = at(
        mesh(
          new T.SphereGeometry(r, 20, 8),
          [0xffdc92, 0xb7a080, 0xc2ecfc, 0xe29d67][q],
        ),
        x,
        -0.28,
        z,
      );
      sand.scale.y = 0.21;
      let grass = at(
        mesh(
          new T.SphereGeometry(r * 0.78, 16, 7),
          [0x94c94c, 0x609751, 0xebfbff, 0x43ac53][q],
        ),
        x,
        0.32,
        z,
      );
      grass.scale.y = 0.21;
      if (i === 1) {
        let tower = at(model("tower", 0xffefe3), x, 5.3, z, 0.39);
        let g = tower.geometry,
          p = g.attributes.position,
          arr = [];
        for (let j = 0; j < p.count; j += 3) {
          let y = p.getY(j),
            c = new T.Color(
              y > 14 || (y > 2 && y < 6) || (y < -4 && y > -8)
                ? 0xd53c28
                : y > 9 && y < 13
                  ? 0x334557
                  : 0xfff6dc,
            );
          for (let k = 0; k < 3; k++) arr.push(...c.toArray());
        }
        g.setAttribute("color", new T.Float32BufferAttribute(arr, 3));
        tower.material.vertexColors = true;
      } else
        for (let j = 0; j < 3; j++)
          q === 1 || q === 2
            ? pine(
                x + Math.cos(j * 2.1) * r * 0.44,
                z + Math.sin(j * 2.1) * r * 0.36,
                0.8 + rnd() * 0.8,
                q === 2,
              )
            : palm(
                x + Math.cos(j * 2.1) * r * 0.42,
                z + Math.sin(j * 2.1) * r * 0.32,
                0.56 + rnd() * 0.46,
              );
      for (let j = 0; j < 13; j++) {
        let a = rnd() * 6.28,
          b = r * (0.65 + rnd() * 0.38);
        at(
          model(j % 3 ? "rock" : "stone", j % 2 ? 0x837464 : 0xb69b77),
          x + b * Math.cos(a),
          0.12,
          z + b * Math.sin(a),
          4 + rnd() * 8,
        );
      }
    }
    at(model("sub", 0xffb629), -29, -0.25, -10, 1.1).rotation.y = 1.1;
    at(model("barge", 0xec6d35), -16, 0.04, 3, 0.94).rotation.y = 1.2;

    worlds.push({ islands, items: scene.children.slice(first) });
  }
  const ship = group(...(s.boat || [0, 6]));
  for (let [id, c] of [
    ["hull", 0xfbf8e4],
    ["deck", 0xc86c38],
    ["cabin", 0x21507a],
  ])
    model(id, c, ship);
  ship.scale.setScalar(0.68);
  ship.rotation.y = 2.6;
  let roof = mesh(new T.BoxGeometry(3, 0.23, 2.8), 0xff6330, ship);
  roof.position.set(0, 2.85, 0.35);
  let mast = mesh(new T.CylinderGeometry(0.065, 0.065, 2), 0x303641, ship);
  mast.position.set(0, 3.8, 0.5);
  let flag = mesh(new T.BoxGeometry(0.09, 0.65, 1.2), 0xffc43f, ship);
  flag.position.set(0, 4.5, -0.05);
  const schools = [],
    bubbles = [];
  for (let j = 0; j < 34; j++) {
    let x = j === 0 ? 6 : rnd() * 72 - 36,
      z = j === 0 ? 0 : rnd() * 72 - 36;
    if (islands.some(([a, b, r]) => Math.hypot(x - a, z - b) < r + 2)) continue;
    let root = group(x, z);
    for (let k = 0; k < 5; k++) {
      let o = mesh(new T.SphereGeometry(1, 7, 5), 0x08647a, root);
      o.position.set(rnd() * 3, 0.06, rnd() * 2);
      o.scale.set(0.18, 0.04, 0.62);
    }
    schools.push(root);
  }
  for (let i = 0; i < 22; i++) {
    let b = disk(0, 0.08, 0, 0.2, 0xd4fffc);
    b.visible = false;
    bubbles.push(b);
  }
  let target = null,
    keys = {},
    speed = 0,
    dist = 0,
    prev = 0,
    bi = 0,
    cast = null;
  let region = -1;
  function reposition(x, z) {
    shipPos.set(x, 0, z);
    target = null;
    cast = null;
    for (let b of bubbles) b.visible = false;
    ui.port = Math.hypot(x + 5, z - 6) < 6.5;
    s.berths[s.loc] = [x, z];
    s.boat = [x, z];
    sync();
  }
  ui.home = () => reposition(-3, 7);
  let ring = mesh(new T.RingGeometry(0.69, 0.78, 32), 0xffffff);
  ring.rotation.x = -Math.PI / 2;
  let bob = mesh(new T.SphereGeometry(0.24, 10, 8), 0xff4b12);
  const line = new T.Line(
    new T.BufferGeometry().setFromPoints([new T.Vector3(), new T.Vector3()]),
    new T.LineBasicMaterial({ color: 0xffffff }),
  );
  scene.add(line);
  line.frustumCulled = false;
  let shipPos = ship.position,
    ray = new T.Raycaster(),
    plane = new T.Plane(new T.Vector3(0, 1, 0), 0);
  function steer(e) {
    let r = sea.getBoundingClientRect();
    ray.setFromCamera(
      new T.Vector2(
        (2 * (e.clientX - r.left)) / W - 1,
        1 - (2 * (e.clientY - r.top)) / H,
      ),
      camera,
    );
    target = ray.ray.intersectPlane(plane, new T.Vector3());
    if (target) {
      target.x = T.MathUtils.clamp(target.x, -39, 39);
      target.z = T.MathUtils.clamp(target.z, -39, 39);
    }
  }
  sea.onpointerdown = (e) => {
    if (ui.phase()) {
      play();
      return;
    }
    ui.clear();
    sea.setPointerCapture(e.pointerId);
    steer(e);
  };
  sea.onpointermove = (e) => {
    if (sea.hasPointerCapture(e.pointerId) && !ui.phase()) steer(e);
  };
  window.onkeydown = (e) => {
    if (!panel.open) {
      keys[e.key.toLowerCase()] = 1;
      if (e.code === "Space" && !e.repeat && e.target === document.body) play();
    }
  };
  window.onkeyup = (e) => delete keys[e.key.toLowerCase()];
  window.onblur = () => (keys = {});
  let radar = document.querySelector("#radar").getContext("2d");
  function frame(ms) {
    let t = ms / 1000,
      dt = Math.min(0.06, t - prev);
    prev = t;
    let phase = ui.phase();
    if (region !== s.loc) {
      region = s.loc;
      worlds.forEach((v, j) =>
        v.items.forEach((o) => (o.visible = j === region)),
      );
      islands = worlds[region].islands;
      ocean.material.uniforms.isles.value = islands.map(
        (v) => new T.Vector3(...v),
      );
      ocean.material.uniforms.reg.value = region;
      reposition(...s.berths[region]);
      schools.forEach(
        (o) =>
          (o.visible = !islands.some(
            ([a, b, r]) =>
              Math.hypot(a - o.position.x, b - o.position.z) < r + 1,
          )),
      );
    }
    ocean.material.uniforms.time.value = t;
    let x = shipPos.x,
      z = shipPos.z,
      dx = (keys.d || keys.arrowright || 0) - (keys.a || keys.arrowleft || 0),
      dz = (keys.s || keys.arrowdown || 0) - (keys.w || keys.arrowup || 0);
    if (phase || panel.open) target = null;
    else if (dx || dz) target = new T.Vector3(x + dx * 3, 0, z + dz * 3);
    if (target) {
      dx = target.x - x;
      dz = target.z - z;
      let d = Math.hypot(dx, dz);
      if (d < 0.32) target = null;
      else {
        let a = Math.atan2(dx, dz);
        ship.rotation.y +=
          Math.atan2(
            Math.sin(a - ship.rotation.y),
            Math.cos(a - ship.rotation.y),
          ) * Math.min(1, dt * 7);
        let step = Math.min(d, dt * 9 * (1 + s.fleet.motor * 0.25));
        let nx = x + (dx / d) * step,
          nz = z + (dz / d) * step;
        if (
          Math.max(Math.abs(nx), Math.abs(nz)) > 39 ||
          (nz < 6.2 && nz > -3 && nx > -10 && nx < -2.1) ||
          islands.some(([a, b, r]) => Math.hypot(nx - a, nz - b) < r + 1.9)
        )
          target = null;
        else {
          shipPos.set(nx, 0, nz);
          dist += step;
          if (dist > 0.37) {
            let o = bubbles[bi++ % 22];
            o.position.set(
              x - Math.sin(ship.rotation.y) * 2 + (rnd() - 0.5) * 2,
              0.1,
              z - Math.cos(ship.rotation.y) * 2,
            );
            o.visible = true;
            o.scale.setScalar(1.6);
            dist = 0;
          }
        }
      }
    }
    if (!target && (s.boat?.[0] !== shipPos.x || s.boat?.[1] !== shipPos.z)) {
      s.boat = [shipPos.x, shipPos.z];
      s.berths[region] = s.boat;
      sync();
    }
    for (let [i, [a, b]] of [
      [0, [19, 31]],
      [1, [-29, -10]],
      [2, [-16, 3]],
    ])
      if (Math.hypot(x - a, z - b) < (i === 0 ? 11 : 5) && !s.visits?.[i]) {
        s.visits ??= {};
        s.visits[i] = true;
        sync();
      }
    for (let b of bubbles)
      if (b.visible) {
        b.scale.multiplyScalar(1 - dt * 1.8);
        if (b.scale.x < 0.18) b.visible = false;
      }
    shipPos.y = 0.05 + 0.09 * Math.sin(t * 2);
    ship.rotation.z = 0.04 * Math.sin(t * 2.5);
    let near = Infinity;
    for (let [j, o] of schools.entries()) {
      if (!o.visible) continue;
      o.rotation.y = t * 0.45 + j;
      near = Math.min(near, Math.hypot(o.position.x - x, o.position.z - z));
    }
    ui.school = near < 6;
    ui.port = Math.hypot(x + 5, z - 6) < 6.5;
    ui.location(ui.school, ui.port);
    if (phase && !cast) {
      let a = ship.rotation.y;
      cast = new T.Vector3(x + Math.sin(a) * 5, 0.12, z + Math.cos(a) * 5);
    }
    if (!phase) cast = null;
    line.visible = bob.visible = !!cast;
    ring.visible = !!(target || cast);
    if (target || cast) {
      ring.position.copy(cast || target);
      ring.position.y = 0.12;
      ring.scale.setScalar(1 + 0.2 * Math.sin(5 * t));
    }
    if (cast) {
      bob.position.copy(cast);
      bob.position.y = phase === 2 ? -0.4 : 0.23 + 0.12 * Math.sin(4 * t);
      line.geometry.attributes.position
        .setXYZ(0, x, 2, z)
        .setXYZ(1, cast.x, 0.16, cast.z);
      line.geometry.attributes.position.needsUpdate = true;
    }
    camera.position.set(x, 44, z + 32);
    camera.lookAt(x, 0, z - 4);
    renderer.render(scene, camera);
    radar.clearRect(0, 0, 180, 180);
    function dot(x, z, r, col) {
      radar.fillStyle = col;
      radar.beginPath();
      radar.arc(90 + 2 * x, 90 + 2 * z, r, 0, 7);
      radar.fill();
    }
    for (let [a, b, r] of islands) dot(a, b, 2 * r, "#e7d594");
    for (let o of schools)
      if (o.visible) dot(o.position.x, o.position.z, 2, "#62eddf");
    dot(-6, 5, 6, "white");
    dot(-29, -10, 5, "#ffcf50");
    dot(-16, 3, 5, "#fc914c");
    dot(19, 31, 5, "#ff615e");
    dot(x, z, 7, "white");
    dot(x, z, 4, "#ff6428");
  }
  window.addEventListener("pagehide", () => {
    if (ui.restoring || region < 0) return;
    s.boat = [shipPos.x, shipPos.z];
    s.berths[region] = s.boat;
    sync();
  });
  renderer.setAnimationLoop(frame);
}
