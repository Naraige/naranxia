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
    if (!room) {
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
    } else {
      pivots.forEach(pv => { pv.rotation.y = t * Math.PI * 2; });
      camera.position.set(C.x, C.y + sc.dist * Math.sin(sc.elev), C.z - sc.dist * Math.cos(sc.elev));
    }
    camera.lookAt(C);
    composer.render();
    return renderer.domElement.toDataURL('image/png');
  };
};
