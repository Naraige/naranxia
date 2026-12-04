globalThis.window = globalThis; globalThis.localStorage = { getItem: () => null, setItem() {} };
globalThis.document = { createElement: () => ({ getContext: () => null, style: {} }) };
const THREE = await import("../../node_modules/three/build/three.module.js"); globalThis.THREE = THREE;
await import("./out.mjs");
const R = globalThis.__EXP.R;
R.initializeRules();
const o = { C: R.C, BT: R.BT, SH: R.SH, BSZ: R.BSZ, T: R.T, TRAIN: R.TRAIN, RT2: R.RT2, RN2: R.RN2, RPRE: R.RPRE };
const fs = await import("fs"); fs.writeFileSync("./rules.json", JSON.stringify(o));
console.log(Object.keys(R.T).join(","), "\n", Object.keys(R.C).join(","));
