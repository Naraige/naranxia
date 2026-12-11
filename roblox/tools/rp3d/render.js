// Three.js renderer for the exported RP scenes (rooms as a cutaway seen from a swinging camera, items turning on the spot).
// Look: soft shadows, ambient occlusion, glow on flames and stained glass, flickering fire, embers, dust in the window light,
// light shafts, a light vignette. Every animation loops exactly over the GIF.
window.RP = function (sc, opt) {
  const W = opt.w || sc.w || 640, H = opt.h || sc.h || 400;
  const room = sc.kind === 'room';
  const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  renderer.setSize(W, H);
  renderer.setPixelRatio(1);
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  document.body.appendChild(renderer.domElement);
  const scene = new THREE.Scene();
  scene.background = new THREE.Color(room ? 0x161412 : 0xece2cc);
  const camera = new THREE.PerspectiveCamera(room ? 40 : 30, W / H, 0.5, 600);
  scene.add(new THREE.AmbientLight(0xfff4ea, room ? 0.3 : 0.6));
  scene.add(new THREE.HemisphereLight(0xfff4e6, 0x4a4036, 0.25));
  const sun = new THREE.DirectionalLight(0xfff0dc, 0.6);
  scene.add(sun); scene.add(sun.target);
  sun.castShadow = true;
  sun.shadow.mapSize.set(2048, 2048);
  sun.shadow.bias = -0.0008; sun.shadow.normalBias = 0.02;
  const SS = room ? Math.max(sc.W, sc.D) * 0.75 : 30;
  Object.assign(sun.shadow.camera, { left: -SS, right: SS, top: SS, bottom: -SS, near: 0.5, far: 400 });
  const SC = sc.center;
  sun.target.position.set(SC[0], 0, SC[2]);
  sun.position.set(SC[0] - 42, 120, SC[2] - 66);
  if (!room) {
    const ground = new THREE.Mesh(new THREE.PlaneGeometry(400, 400), new THREE.ShadowMaterial({ opacity: 0.18 }));
    ground.rotation.x = -Math.PI / 2; ground.position.y = -0.01; ground.receiveShadow = true;
    scene.add(ground);
  }

  const texCache = {};
  function tex(id, ru, rv) {
    const key = id + ':' + ru.toFixed(3) + ':' + rv.toFixed(3);
    if (texCache[key]) return texCache[key];
    const im = sc.imgs[id];
    const bin = atob(im.d);
    const a = new Uint8Array(bin.length);
    for (let i = 0; i < bin.length; i++) a[i] = bin.charCodeAt(i);
    const t = new THREE.DataTexture(a, im.w, im.h, THREE.RGBAFormat);
    t.magFilter = THREE.NearestFilter; t.minFilter = THREE.NearestFilter;
    t.generateMipmaps = false;
    t.wrapS = t.wrapT = THREE.RepeatWrapping;
    t.repeat.set(ru, rv);
    t.needsUpdate = true;
    texCache[key] = t;
    return t;
  }
  // a stable random from a number (no Math.random: every frame and every run is the same)
  function rnd(n) { const x = Math.sin(n * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); }

  const FI = { Right: 0, Left: 1, Top: 2, Bottom: 3, Back: 4, Front: 5 };
  const groups = {};
  const flames = [], flickers = [], fx = [], embersSrc = [], windows = [];
  let lights = 0, nid = 0;
  for (const p of sc.parts) {
    if (p.hide) continue;
    nid++;
    let sx = p.s[0], sy = p.s[1], sz = p.s[2];
    let py = p.p[1];
    if (p.cut) { py = py - sy / 2 + p.cut / 2; sy = p.cut; }
    if (p.name === 'WindowGlow') { windows.push(p); continue; }
    const glow = p.name === 'fire' || p.name === 'Flame' || p.name === 'glass';
    const g = new THREE.BoxGeometry(sx, sy, sz);
    const col = new THREE.Color(p.c[0], p.c[1], p.c[2]);
    const mats = [];
    const dims = [[sz, sy], [sz, sy], [sx, sz], [sx, sz], [sx, sy], [sx, sy]];
    const mk = (o) => glow ? new THREE.MeshBasicMaterial(o) : new THREE.MeshPhongMaterial(Object.assign({ shininess: 10, specular: 0x141414 }, o));
    for (let i = 0; i < 6; i++) mats.push(p.t >= 1 ? null : mk({ color: col }));
    for (const f of p.faces) {
      const i = FI[f.face];
      if (i === undefined || !sc.imgs[f.img]) continue;
      let ru = 1, rv = 1;
      if (f.kind === 'Texture' && f.spt > 0) { ru = dims[i][0] / f.spt; rv = dims[i][1] / f.spt; }
      mats[i] = mk({ map: tex(f.img, ru, rv), alphaTest: 0.5, color: p.name === 'glass' ? 0xe8e0d0 : 0xffffff });
    }
    let any = false;
    for (let i = 0; i < 6; i++) { if (!mats[i]) mats[i] = new THREE.MeshBasicMaterial({ visible: false }); else any = true; }
    if (!any) continue;
    const m = new THREE.Mesh(g, mats);
    const r = p.r;
    m.matrixAutoUpdate = false;
    m.matrix.set(r[0], r[1], r[2], p.p[0], r[3], r[4], r[5], py, r[6], r[7], r[8], p.p[2], 0, 0, 0, 1);
    m.castShadow = !glow && (!p.cut && p.t < 1 || p.faces.length > 0);
    m.receiveShadow = !glow;
    m.userData = { name: p.name, par: p.par };
    const grp = groups[p.item] || (groups[p.item] = new THREE.Group());
    grp.add(m);
    if (p.name === 'fire' || p.name === 'Flame') {
      flames.push({ m, base: m.matrix.clone(), ph: rnd(nid), h: sy });
      if (p.name === 'fire') embersSrc.push({ x: p.p[0], y: py + sy / 2, z: p.p[2], w: sx, d: sz, big: sx > 1.2 });
    }
    for (const l of p.lights) {
      if (l.kind !== 'PointLight') continue;
      if (lights >= 14 || (l.range < 15 && rnd(nid * 3) < 0.6)) continue;
      const pl = new THREE.PointLight(new THREE.Color(l.c[0], l.c[1], l.c[2]), l.br * 0.45, l.range * 1.5, 1.4);
      pl.position.set(p.p[0], py, p.p[2]);
      scene.add(pl); lights++;
      flickers.push({ l: pl, base: pl.intensity, ph: rnd(nid * 7) });
    }
  }
  const pivots = [];
  for (const k in groups) {
    const grp = groups[k];
    if (sc.kind === 'items') {
      const box = new THREE.Box3();
      grp.children.forEach(c => { c.geometry.computeBoundingBox(); box.union(c.geometry.boundingBox.clone().applyMatrix4(c.matrix)); });
      const c = box.getCenter(new THREE.Vector3());
      const pivot = new THREE.Group();
      pivot.position.set(c.x, 0, c.z);
      grp.position.set(-c.x, 0, -c.z);
      pivot.add(grp); scene.add(pivot); pivots.push(pivot);
    } else scene.add(grp);
  }

  // EFFECTS (rooms): embers over fires, light shafts and dust from the stained glass
  const particles = [];
  function cloud(n, colour, size, place) {
    const pos = new Float32Array(n * 3), cols = new Float32Array(n * 3);
    const geo = new THREE.BufferGeometry();
    geo.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    geo.setAttribute('color', new THREE.BufferAttribute(cols, 3));
    const mat = new THREE.PointsMaterial({ size, vertexColors: true, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, sizeAttenuation: true });
    const pts = new THREE.Points(geo, mat);
    pts.frustumCulled = false;
    scene.add(pts); fx.push(pts);
    particles.push({ geo, n, place, colour });
  }
  if (room) {
    embersSrc.forEach((e, k) => {
      const n = e.big ? 28 : 7, rise = e.big ? 5 : 2.2;
      cloud(n, new THREE.Color(1, 0.55, 0.15), e.big ? 0.22 : 0.14, (i, t, out) => {
        const ph = rnd(k * 100 + i), sp = 1 + Math.floor(rnd(k * 50 + i) * 2);
        const u = (ph + t * sp) % 1;
        out[0] = e.x + (rnd(i * 13 + k) - 0.5) * e.w + Math.sin((u + ph) * 6.28) * 0.15;
        out[1] = e.y + u * rise;
        out[2] = e.z + (rnd(i * 17 + k) - 0.5) * e.d;
        return 1 - u;
      });
    });
    windows.forEach((w, k) => {
      const ww = w.s[0], wh = w.s[1], L = wh * 1.6;
      const geo = new THREE.BoxGeometry(ww * 0.95, wh * 0.9, L);
      geo.translate(0, 0, -L / 2);
      const mat = new THREE.ShaderMaterial({
        transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide,
        uniforms: { L: { value: L }, col: { value: new THREE.Color(1.0, 0.82, 0.55) } },
        vertexShader: 'varying float vz; void main(){ vz = position.z; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.0); }',
        fragmentShader: 'uniform float L; uniform vec3 col; varying float vz; void main(){ float a = 0.07 * (1.0 + vz / L); gl_FragColor = vec4(col * a, a); }',
      });
      const shaft = new THREE.Mesh(geo, mat);
      shaft.position.set(w.p[0], w.p[1], w.p[2]);
      shaft.rotation.x = 0.55;
      scene.add(shaft); fx.push(shaft);
      cloud(26, new THREE.Color(1, 0.9, 0.7), 0.09, (i, t, out) => {
        const ph = rnd(k * 77 + i);
        const u = (ph + t) % 1;
        const along = rnd(i * 5 + k) * L * 0.9;
        out[0] = w.p[0] + (rnd(i * 9 + k) - 0.5) * ww + Math.sin((u + ph) * 6.28) * 0.25;
        out[1] = w.p[1] - along * Math.sin(0.55) + (rnd(i * 3 + k) - 0.5) * wh * 0.7 + Math.cos((u + ph) * 6.28) * 0.2;
        out[2] = w.p[2] - along * Math.cos(0.55);
        return 0.6 + 0.4 * Math.sin((u + ph) * 6.28);
      });
    });
  }


  // ANIMATION RIGS: the character's parts follow joints (hips, neck, shoulders), poses are functions of t that loop
  const P = 0.16, TAU = Math.PI * 2;
  const HEAD = new Set(['Head', 'Braid', 'Tail', 'Bun', 'Curls', 'BeardLong', 'Helmet', 'Helm', 'Crown', 'Prong', 'Flowers', 'Circlet', 'Hood', 'Beret', 'BeretBand', 'Feather', 'Toque', 'ToqueBand', 'Brim', 'Crest', 'Plume', 'PlumeTip', 'PlumeHolder', 'PlumeRib', 'PlumeUnder', 'PlumeTuft', 'Wing', 'WingMount', 'WingCovert', 'Fleuron', 'Point', 'Arch', 'Orb', 'Cross', 'Snout', 'Visor', 'VisorPeg', 'Rondel', 'Aventail', 'Snout']);
  const LIMB = { RightArm: 'ra', ArmorRArm: 'ra', LeftArm: 'la', ArmorLArm: 'la', RightLeg: 'rl', ArmorRLeg: 'rl', LeftLeg: 'll', ArmorLLeg: 'll' };
  const ease = (a, b, u) => a + (b - a) * (0.5 - 0.5 * Math.cos(Math.PI * Math.min(1, Math.max(0, u))));
  const seg = (t, keys) => { // keys: [[t, value], ...] smooth between keys, looping
    for (let i = 0; i < keys.length - 1; i++) if (t >= keys[i][0] && t <= keys[i + 1][0]) return ease(keys[i][1], keys[i + 1][1], (t - keys[i][0]) / (keys[i + 1][0] - keys[i][0]));
    return keys[keys.length - 1][1];
  };
  const ANIM = {
    idle: t => { const s = Math.sin(TAU * t); return { torso: [0.02 * s, 0, 0], head: [0, 0.3 * Math.sin(TAU * t), 0], ra: [0.05 * s, 0, 0.06 + 0.03 * s], la: [-0.05 * s, 0, -0.06 - 0.03 * s], root: { y: 0.25 * P * s } }; },
    walk: t => { const s = Math.sin(TAU * 2 * t); return { rl: [0.6 * s, 0, 0], ll: [-0.6 * s, 0, 0], ra: [-0.5 * s, 0, 0.05], la: [0.5 * s, 0, -0.05], head: [0, 0, 0], root: { y: 0.5 * P * Math.abs(s) } }; },
    run: t => { const s = Math.sin(TAU * 3 * t); return { rl: [1.0 * s, 0, 0], ll: [-1.0 * s, 0, 0], ra: [-0.9 * s, 0, 0.1], la: [0.9 * s, 0, -0.1], torso: [-0.18, 0, 0], root: { y: 1.0 * P * Math.abs(s) } }; },
    sit: t => { const s = Math.sin(TAU * t); return { rl: [Math.PI / 2, 0, 0.05], ll: [Math.PI / 2, 0, -0.05], ra: [0.7, 0, 0.1], la: [0.7, 0, -0.1], torso: [0.02 * s, 0, 0], head: [0, 0.4 * s, 0], root: { y: -4 * P } }; },
    sleep: t => { const s = Math.sin(TAU * t); return { torso: [0, 0, 0], ra: [0, 0, 0.08 + 0.02 * s], la: [0, 0, -0.08 - 0.02 * s], head: [0, 0.15, 0], root: { y: 11.5 * P, z: 0, rx: Math.PI / 2, lie: true, breathe: s } }; },
    wave: t => { const w = Math.sin(TAU * 3 * t); return { ra: [Math.PI - 0.35, 0, -0.35 + 0.35 * w], head: [0, -0.2, 0.08], la: [0, 0, -0.06] }; },
    bow: t => { const b = seg(t, [[0, 0], [0.2, 0], [0.45, 1], [0.7, 1], [0.95, 0], [1, 0]]); return { torso: [-0.75 * b, 0, 0], head: [-0.3 * b, 0, 0], ra: [0.9 * b, 0, 0.5 * b], la: [-0.2 * b, 0, -0.15 - 0.2 * b], rl: [0.35 * b, 0, 0], ll: [-0.1 * b, 0, 0] }; },
    applaud: t => { const c = Math.abs(Math.sin(TAU * 4 * t)); return { ra: [1.25, 0, -0.2 - 0.36 * c], la: [1.25, 0, 0.2 + 0.36 * c], head: [0.1, 0, 0], root: { y: 0.3 * P * c } }; },
    laugh: t => { const b = Math.abs(Math.sin(TAU * 5 * t)); return { torso: [0.12 + 0.08 * b, 0, 0], head: [0.35, 0, 0], ra: [0.6, 0, 0.35], la: [0.6, 0, -0.35], root: { y: 0.6 * P * b } }; },
    point: t => { const s = Math.sin(TAU * t); return { ra: [1.55, 0.05 * s, 0.0], head: [0, 0.1, 0], torso: [0, 0.1, 0], la: [0, 0, -0.06] }; },
    // guard: sword forward at chest height, shield raised in front; the cut comes over the shoulder and down across the body
    slash: t => { const up = seg(t, [[0, 0.9], [0.3, 2.8], [0.44, 0.45], [0.62, 0.45], [1, 0.9]]); const sw = seg(t, [[0, 0], [0.3, -0.2], [0.44, -0.75], [0.62, -0.75], [1, 0]]); const tw = seg(t, [[0, 0], [0.3, 0.3], [0.44, -0.45], [0.7, -0.15], [1, 0]]); const l = seg(t, [[0, 0], [0.32, 0], [0.44, 1], [0.7, 0], [1, 0]]);
      return { ra: [up, 0, sw], la: [0.55 + 0.25 * l, 0, 0.1], torso: [-0.15 * l, tw, 0], rl: [0.35 * l, 0, 0], ll: [-0.3 * l, 0, 0], root: { z: -2.5 * P * l, y: -0.5 * P * l } }; },
    chop: t => { const up = seg(t, [[0, 0.6], [0.35, 3.0], [0.48, 0.6], [0.7, 0.5], [1, 0.6]]); const l = seg(t, [[0, 0], [0.38, 0], [0.48, 1], [0.75, 0], [1, 0]]);
      return { ra: [up, 0, -0.5], la: [up - 0.15, 0, 0.62], torso: [-0.3 * l, 0, 0], head: [0.15 * l, 0, 0], rl: [0.35 * l, 0, 0], ll: [-0.25 * l, 0, 0], root: { y: -0.8 * P * l, z: -1.5 * P * l } }; },
    thrust: t => { const f = seg(t, [[0, 0], [0.3, -0.4], [0.42, 1], [0.6, 1], [1, 0]]);
      return { ra: [1.25 + 0.2 * f, 0, -0.05], la: [1.35 + 0.1 * f, 0, 0.95], torso: [-0.1 * f, -0.55 + 0.4 * f, 0], head: [0, 0.45 - 0.3 * f, 0], rl: [0.5 * f, 0, 0], ll: [-0.35 * f, 0, 0], root: { z: -4 * P * f } }; },
    shoot: t => { const d = seg(t, [[0, 0], [0.45, 1], [0.6, 1], [0.62, 0], [1, 0]]);
      return { la: [1.55, 0.3, 0.1], ra: [1.5 - 0.1 * d, 0, -0.45 - 0.65 * d], torso: [0, 0.45, 0], head: [0, -0.45, 0] }; },
    block: t => { const b = seg(t, [[0, 0], [0.25, 1], [0.75, 1], [1, 0]]);
      return { la: [0.55 + 0.75 * b, 0, 0.1 + 0.45 * b], ra: [0.9 + 0.3 * b, 0, 0.05], torso: [-0.1 * b, -0.2 * b, 0], head: [0.12 * b, 0, 0], rl: [0.2 * b, 0, 0], ll: [-0.2 * b, 0, 0], root: { y: -1.2 * P * b }, sh: [0, 0.3 * b, 0] }; },
    equip: t => { const reach = seg(t, [[0, 0], [0.2, 1], [0.3, 1], [0.45, 0], [0.7, 0], [0.82, 1], [0.92, 1], [1, 0]]); const out = seg(t, [[0, 0], [0.3, 0], [0.45, 1], [0.7, 1], [0.82, 0], [1, 0]]);
      return { ra: [0.15 + 0.1 * reach + 1.0 * out, 0, -1.2 * reach + 0.05 * out], la: [0.1 * reach, 0, -0.06], torso: [0, 0.25 * reach, 0], head: [0.25 * reach, 0.2 * reach, 0], wvis: t > 0.28 && t < 0.84 }; },
    hammer: t => { const up = seg(t, [[0, 0.7], [0.3, 2.3], [0.45, 0.6], [0.55, 0.7], [0.8, 2.3], [0.95, 0.6], [1, 0.7]]);
      return { ra: [up, 0, -0.1], la: [0.95, 0, 0.25], torso: [-0.15, 0, 0], head: [-0.35, 0, 0] }; },
    drink: t => { const u = seg(t, [[0, 0], [0.3, 1], [0.6, 1], [0.85, 0], [1, 0]]);
      return { ra: [0.6 + 1.85 * u, 0, -0.5 * u], head: [0.35 * u, 0, 0], la: [0.05, 0, -0.06], torso: [0.05 * u, 0, 0] }; },
    pray: t => { const s = Math.sin(TAU * t); return { rl: [-Math.PI / 2, 0, 0], ll: [-Math.PI / 2, 0, 0], ra: [1.0, 0, -0.42], la: [1.0, 0, 0.42], head: [-0.3 - 0.08 * s, 0, 0], torso: [-0.05 * s, 0, 0], root: { y: -10 * P } }; },
    read: t => { const s = Math.sin(TAU * t), turn = seg(t, [[0, 0], [0.6, 0], [0.7, 1], [0.8, 0], [1, 0]]); return { ra: [1.1, 0.1 + 0.5 * turn, 0.15], la: [1.1, 0, -0.15], head: [-0.35, 0.08 * s, 0], torso: [-0.05, 0, 0] }; },
  };
  const rigs = [];
  if (sc.kind === 'anim') {
    for (const rg of sc.rigs) {
      const grp = groups[rg.item];
      if (!grp) continue;
      const parts = [];
      grp.children.forEach(mesh => {
        const nm = mesh.userData.name, par = mesh.userData.par;
        let g = HEAD.has(nm) ? 'head' : (LIMB[nm] || 'torso');
        if (rg.weapon && (par === rg.weapon || par === 'battleaxe' || par === 'longbow' || par === 'warhammer' || par === 'spear' || par === 'sword' || par === 'goblet')) g = rg.hand === 'left' ? 'lw' : 'rw';
        if (par === 'Shield') g = 'sh';
        if (par === 'Sheathed') g = 'sheath';
        parts.push({ mesh, g, base: mesh.matrix.clone() });
      });
      // the shield's bracket point in the rest pose: it follows the left fist, the shield itself stays upright
      const sp = parts.filter(p => p.g === 'sh');
      let p0 = null;
      if (sp.length) { p0 = new THREE.Vector3(); sp.forEach(p => p0.add(new THREE.Vector3().setFromMatrixPosition(p.base))); p0.multiplyScalar(1 / sp.length); }
      rigs.push({ rg, parts, p0 });
    }
  }
  const M4 = () => new THREE.Matrix4();
  function about(px, py, pz, e) {
    return M4().makeTranslation(px, py, pz).multiply(M4().makeRotationFromEuler(new THREE.Euler(e[0], e[1], e[2], 'XYZ'))).multiply(M4().makeTranslation(-px, -py, -pz));
  }
  function poseRigs(t) {
    rigs.forEach(({ rg, parts, p0 }) => {
      const a = ANIM[rg.anim] ? ANIM[rg.anim](t) : {};
      const z0 = [0, 0, 0], x = rg.x, zz = rg.z;
      const r = a.root || {};
      let root = M4().makeTranslation(0, r.y || 0, r.z || 0);
      if (r.rx) root = M4().makeTranslation(x, r.y || 0, zz + (r.z || 0)).multiply(M4().makeRotationX(r.rx)).multiply(M4().makeTranslation(-x, 0, -zz));
      const torso = root.clone().multiply(about(x, 12 * P, zz, a.torso || z0));
      const head = torso.clone().multiply(about(x, 24 * P, zz, a.head || z0));
      const ra = torso.clone().multiply(about(x + 6 * P, 22 * P, zz, a.ra || z0));
      const la = torso.clone().multiply(about(x - 6 * P, 22 * P, zz, a.la || z0));
      const rl = root.clone().multiply(about(x + 2 * P, 12 * P, zz, a.rl || z0));
      const ll = root.clone().multiply(about(x - 2 * P, 12 * P, zz, a.ll || z0));
      let sh = la;
      if (p0) {
        const p1 = p0.clone().applyMatrix4(la), pt = p0.clone().applyMatrix4(torso);
        sh = M4().makeTranslation(p1.x - pt.x, p1.y - pt.y, p1.z - pt.z).multiply(torso).multiply(about(p0.x, p0.y, p0.z, a.sh || z0));
      }
      const G = { torso, head, ra, la, rl, ll, rw: ra, lw: la, sh, sheath: torso };
      parts.forEach(pt => {
        pt.mesh.matrix.copy(G[pt.g]).multiply(pt.base);
        if (pt.g === 'rw' || pt.g === 'lw') pt.mesh.visible = a.wvis === undefined ? true : a.wvis;
        if (pt.g === 'sheath') pt.mesh.visible = a.wvis === undefined ? true : !a.wvis;
      });
    });
  }

  // POST: ambient occlusion, bloom, vignette
  const composer = new THREE.EffectComposer(renderer);
  const ssao = new THREE.SSAOPass(scene, camera, W, H);
  ssao.kernelRadius = room ? 1.4 : 0.9; ssao.minDistance = 0.001; ssao.maxDistance = 0.06;
  const ro = ssao.renderOverride.bind(ssao);
  ssao.renderOverride = function (...a) { fx.forEach(o => o.visible = false); ro(...a); fx.forEach(o => o.visible = true); };
  composer.addPass(ssao);
  composer.addPass(new THREE.UnrealBloomPass(new THREE.Vector2(W, H), room ? 0.55 : 0.2, 0.35, 0.9));
  const vig = new THREE.ShaderPass(THREE.VignetteShader);
  vig.uniforms.offset.value = room ? 1.0 : 0.6; vig.uniforms.darkness.value = room ? 1.15 : 0.6;
  composer.addPass(vig);

  const C = new THREE.Vector3(SC[0], SC[1], SC[2]);
  const tmp = [0, 0, 0];
  return function frame(t) { // t in [0, 1)
    flames.forEach(f => {
      const s = 1 + 0.16 * Math.sin((t * 4 + f.ph) * 6.2832) + 0.08 * Math.sin((t * 7 + f.ph * 3) * 6.2832);
      const m = f.base.clone();
      m.multiply(new THREE.Matrix4().makeTranslation(0, (s - 1) * f.h / 2, 0)).multiply(new THREE.Matrix4().makeScale(1 - (s - 1) * 0.3, s, 1 - (s - 1) * 0.3));
      f.m.matrix.copy(m);
    });
    flickers.forEach(f => { f.l.intensity = f.base * (0.88 + 0.08 * Math.sin((t * 5 + f.ph) * 6.2832) + 0.04 * Math.sin((t * 9 + f.ph) * 6.2832)); });
    particles.forEach(pc => {
      const pos = pc.geo.attributes.position.array, cols = pc.geo.attributes.color.array;
      for (let i = 0; i < pc.n; i++) {
        const a = Math.max(0, pc.place(i, t, tmp));
        pos[i * 3] = tmp[0]; pos[i * 3 + 1] = tmp[1]; pos[i * 3 + 2] = tmp[2];
        cols[i * 3] = pc.colour.r * a; cols[i * 3 + 1] = pc.colour.g * a; cols[i * 3 + 2] = pc.colour.b * a;
      }
      pc.geo.attributes.position.needsUpdate = true; pc.geo.attributes.color.needsUpdate = true;
    });
    if (room) {
      const R = Math.max(sc.W, sc.D) * 1.25;
      const yaw = Math.sin(t * Math.PI * 2) * 0.6;
      const el = 0.62;
      camera.position.set(C.x + Math.sin(yaw) * R * Math.cos(el), C.y + R * Math.sin(el), C.z - Math.cos(yaw) * R * Math.cos(el));
    } else if (sc.kind === 'anim') {
      poseRigs(t);
      const yw = sc.yaw || 0;
      camera.position.set(C.x + Math.sin(yw) * sc.dist * Math.cos(sc.elev), C.y + sc.dist * Math.sin(sc.elev), C.z - Math.cos(yw) * sc.dist * Math.cos(sc.elev));
    } else {
      pivots.forEach(pv => { pv.rotation.y = t * Math.PI * 2; });
      camera.position.set(C.x, C.y + sc.dist * Math.sin(sc.elev), C.z - sc.dist * Math.cos(sc.elev));
    }
    camera.lookAt(C);
    composer.render();
    return renderer.domElement.toDataURL('image/png');
  };
};
