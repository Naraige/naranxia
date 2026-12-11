// Three.js renderer for the exported RP scenes: rooms as a cutaway seen from a swinging camera, items turning on the spot.
window.RP = function (sc, opt) {
  const W = opt.w || sc.w || 640, H = opt.h || sc.h || 400;
  const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  renderer.setSize(W, H);
  renderer.setPixelRatio(1);
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  document.body.appendChild(renderer.domElement);
  const scene = new THREE.Scene();
  scene.background = new THREE.Color(sc.kind === 'room' ? 0x1c1a18 : 0xece2cc);
  const camera = new THREE.PerspectiveCamera(sc.kind === 'room' ? 40 : 30, W / H, 0.1, 2000);
  scene.add(new THREE.AmbientLight(0xffffff, sc.kind === 'room' ? 0.36 : 0.62));
  const sun = new THREE.DirectionalLight(0xfff2e0, sc.kind === 'room' ? 0.6 : 0.6);
  sun.position.set(-0.5, 1, -0.8);
  scene.add(sun);
  scene.add(sun.target);
  sun.castShadow = true;
  sun.shadow.mapSize.set(2048, 2048);
  sun.shadow.bias = -0.0008;
  sun.shadow.normalBias = 0.02;
  const SS = sc.kind === 'room' ? Math.max(sc.W, sc.D) * 0.75 : 30;
  sun.shadow.camera.left = -SS; sun.shadow.camera.right = SS; sun.shadow.camera.top = SS; sun.shadow.camera.bottom = -SS;
  sun.shadow.camera.near = 0.5; sun.shadow.camera.far = 400;
  const SC = sc.center;
  sun.target.position.set(SC[0], 0, SC[2]);
  sun.position.set(SC[0] - 0.35 * 120, 120, SC[2] - 0.55 * 120);
  if (sc.kind === 'items') {
    const ground = new THREE.Mesh(new THREE.PlaneGeometry(400, 400), new THREE.ShadowMaterial({ opacity: 0.18 }));
    ground.rotation.x = -Math.PI / 2; ground.position.y = -0.01; ground.receiveShadow = true;
    scene.add(ground);
  }
  const hemi = new THREE.HemisphereLight(0xfff4e6, 0x4a4036, 0.25);
  scene.add(hemi);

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
  const FI = { Right: 0, Left: 1, Top: 2, Bottom: 3, Back: 4, Front: 5 };
  const groups = {};
  let lights = 0;
  for (const p of sc.parts) {
    if (p.hide) continue;
    let sx = p.s[0], sy = p.s[1], sz = p.s[2];
    let py = p.p[1];
    if (p.cut) { py = py - sy / 2 + p.cut / 2; sy = p.cut; }
    const g = new THREE.BoxGeometry(sx, sy, sz);
    const col = new THREE.Color(p.c[0], p.c[1], p.c[2]);
    const mats = [];
    const dims = [[sz, sy], [sz, sy], [sx, sz], [sx, sz], [sx, sy], [sx, sy]];
    for (let i = 0; i < 6; i++) mats.push(p.t >= 1 ? null : new THREE.MeshLambertMaterial({ color: col }));
    for (const f of p.faces) {
      const i = FI[f.face];
      if (i === undefined || !sc.imgs[f.img]) continue;
      let ru = 1, rv = 1;
      if (f.kind === 'Texture' && f.spt > 0) { ru = dims[i][0] / f.spt; rv = dims[i][1] / f.spt; }
      mats[i] = new THREE.MeshLambertMaterial({ map: tex(f.img, ru, rv), transparent: false, alphaTest: 0.5, side: THREE.FrontSide });
    }
    let any = false;
    for (let i = 0; i < 6; i++) { if (!mats[i]) mats[i] = new THREE.MeshBasicMaterial({ visible: false }); else any = true; }
    if (!any) continue;
    const m = new THREE.Mesh(g, mats);
    m.castShadow = !p.cut && p.t < 1 || p.faces.length > 0;
    m.receiveShadow = true;
    const r = p.r;
    const mx = new THREE.Matrix4().set(r[0], r[1], r[2], p.p[0], r[3], r[4], r[5], py, r[6], r[7], r[8], p.p[2], 0, 0, 0, 1);
    m.matrixAutoUpdate = false;
    m.matrix.copy(mx);
    const grp = groups[p.item] || (groups[p.item] = new THREE.Group());
    grp.add(m);
    for (const l of p.lights) {
      if (l.kind !== 'PointLight' || lights >= 14 || (l.range < 15 && Math.random() < 0.6)) continue;
      const pl = new THREE.PointLight(new THREE.Color(l.c[0], l.c[1], l.c[2]), l.br * 0.45, l.range * 1.5, 1.4);
      pl.position.set(p.p[0], py, p.p[2]);
      scene.add(pl); lights++;
    }
  }
  // items turn around their own centre
  const pivots = [];
  for (const k in groups) {
    const grp = groups[k];
    if (sc.kind === 'items') {
      const box = new THREE.Box3();
      grp.children.forEach(c => { c.geometry.computeBoundingBox(); const b = c.geometry.boundingBox.clone().applyMatrix4(c.matrix); box.union(b); });
      const c = box.getCenter(new THREE.Vector3());
      const pivot = new THREE.Group();
      pivot.position.set(c.x, 0, c.z);
      grp.position.set(-c.x, 0, -c.z);
      pivot.add(grp);
      scene.add(pivot);
      pivots.push(pivot);
    } else scene.add(grp);
  }
  const C = new THREE.Vector3(sc.center[0], sc.center[1], sc.center[2]);
  return function frame(t) { // t in [0, 1)
    if (sc.kind === 'room') {
      const R = Math.max(sc.W, sc.D) * 1.25;
      const yaw = Math.sin(t * Math.PI * 2) * 0.6;
      const el = 0.62;
      camera.position.set(C.x + Math.sin(yaw) * R * Math.cos(el), C.y + R * Math.sin(el), C.z - Math.cos(yaw) * R * Math.cos(el));
      camera.lookAt(C);
    } else {
      pivots.forEach(pv => { pv.rotation.y = t * Math.PI * 2; });
      camera.position.set(C.x, C.y + sc.dist * Math.sin(sc.elev), C.z - sc.dist * Math.cos(sc.elev));
      camera.lookAt(C);
    }
    renderer.render(scene, camera);
    return renderer.domElement.toDataURL('image/png');
  };
};
