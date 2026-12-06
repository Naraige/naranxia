import json, sys
from playwright.sync_api import sync_playwright
OUT = sys.argv[1]
JS = r"""
async () => {
  const K = (await import('/src/rendering/models/dragon.js')).dragonKit();
  const S = await import('/src/gameplay/dragon-skills.js');
  const r4 = (v) => Math.round(v * 10000) / 10000;
  const hex = (c) => '#' + c.getHexString();
  const res = { looks: S.DR_LOOKS.map((l) => l[0]), stages: S.DR_STAGES, evs: S.DR_EVS, variants: {} };
  const LKS = window.__LKS; for (const [lk, ev] of LKS) {
    const look = Object.assign({}, K.look, S.DR_LOOKS[lk][1], { ev });
    const rig = K.buildDragon(look);
    rig.root.updateMatrixWorld(true);
    const nodes = [], idx = new Map();
    const tex = res.tex = res.tex || {};
    rig.root.traverse((o) => {
      const i = nodes.length; idx.set(o, i);
      const n = { p: o.parent && idx.has(o.parent) ? idx.get(o.parent) : -1,
        t: [r4(o.position.x), r4(o.position.y), r4(o.position.z)],
        q: [r4(o.quaternion.x), r4(o.quaternion.y), r4(o.quaternion.z), r4(o.quaternion.w)] };
      if (o.scale.x !== 1 || o.scale.y !== 1 || o.scale.z !== 1) n.s = [r4(o.scale.x), r4(o.scale.y), r4(o.scale.z)];
      if (o.visible === false) n.hid = 1;
      if (o.isMesh) {
        const g = o.geometry, m = o.material;
        n.c = hex(m.color);
        if (m.map) {
          let k = null;
          // find texture key by identity through the material's map image size and uuid
          n.tx = m.map.uuid; tex[m.map.uuid] = tex[m.map.uuid] || { rep: m.map.repeat.x, w: m.map.image.width,
            px: Array.from(m.map.image.getContext('2d').getImageData(0, 0, m.map.image.width, m.map.image.height).data.filter((_, j) => j % 4 === 0)) };
        }
        if (m.type === 'MeshBasicMaterial') n.basic = 1;
        if (m.vertexColors) n.vc = 1;
        if (g.parameters && g.parameters.width !== undefined) n.box = [r4(g.parameters.width), r4(g.parameters.height), r4(g.parameters.depth)];
        else {
          const P = g.attributes.position.array, I = g.index ? Array.from(g.index.array) : null;
          n.pos = Array.from(P).map(r4); if (I) n.ix = I;
          if (g.attributes.color) n.col = Array.from(g.attributes.color.array).map((v) => Math.round(v * 255));
          if (g.attributes.uv) n.uv = Array.from(g.attributes.uv.array).map(r4);
        }
        if (m.side === 2) n.ds = 1;
        if (m.transparent) n.op = r4(m.opacity);
      }
      nodes.push(n);
    });
    // rig handles: name -> node index (or arrays / objects of them)
    const H = {};
    const enc = (v) => {
      if (v && v.isObject3D) return idx.has(v) ? idx.get(v) : null;
      if (Array.isArray(v)) return v.map(enc);
      if (v && typeof v === 'object' && !v.isQuaternion && !v.isVector3 && !v.isColor && !v.isMaterial) { const o = {}; for (const k in v) { const e = enc(v[k]); if (e !== undefined) o[k] = e; } return o; }
      if (typeof v === 'number' || typeof v === 'boolean') return v;
      if (v && v.isQuaternion) return [r4(v.x), r4(v.y), r4(v.z), r4(v.w)];
      if (v && v.isVector3) return [r4(v.x), r4(v.y), r4(v.z)];
      if (v && v.isColor) return hex(v);
      return undefined;
    };
    if (rig.rider) delete rig.rider.mdl; for (const k in rig) if (k !== 'root') { const e = enc(rig[k]); if (e !== undefined) H[k] = e; }
    if (rig.heatM) { H.heatMat = []; rig.root.traverse((o) => { if (o.isMesh && o.material === rig.heatM) H.heatMat.push(idx.get(o)); }); }
    res.variants[lk + '_' + ev] = { nodes, rig: H };
  }
  return res;
}
"""
with sync_playwright() as p:
    b = p.chromium.launch()
    pg = b.new_page()
    pg.on("console", lambda m: print("console:", m.text) if m.type == "error" else None)
    pg.route("**/cdnjs.cloudflare.com/**", lambda r: r.fulfill(path="/home/claude/naranxia/node_modules/three/build/three.min.js", content_type="application/javascript"))
    pg.route("**/fonts.googleapis.com/**", lambda r: r.fulfill(body="", content_type="text/css"))
    pg.goto("http://127.0.0.1:5179/", wait_until="load"); pg.wait_for_timeout(6000)
    import itertools
    LK=json.loads(sys.argv[2])
    pg.evaluate('(v)=>{window.__LKS=v}', LK)
    r = pg.evaluate(JS)
    json.dump(r, open(OUT, "w"))
    b.close()
print("ok")
