// i18n_export: the game's translations (EN FR ES DE IT PT in i18n/translations.js, NL PL TR in i18n/langs/*.js)
// reduced to the keys the Roblox scripts display, plus the 9 language flags as 32x32 RLE icons (same format as icons_rle.json).
// Run from anywhere: node roblox/tools/i18n_export.mjs  ->  roblox/data/i18n.json and roblox/data/hd-localization/i18n_missing.txt
import fs from "fs";
import path from "path";
import { fileURLToPath, pathToFileURL } from "url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, "../..");
const SRC = path.join(ROOT, "packages/game/src");
const PLACE = path.join(ROOT, "roblox/place");
const imp = (p) => import(pathToFileURL(path.join(SRC, p)).href);

// the game's table: English -> [FR, ES, DE, IT, PT, NL, PL, TR] (same slotting as initializeTranslationLookup)
const T = await imp("i18n/translations.js");
T.initializeTranslations();
const { EXTRA } = await imp("i18n/langs/index.js");
const TRD = {};
for (const k in T.TRD) TRD[k] = T.TRD[k].slice(0, 5);
EXTRA.forEach((e, n) => {
  for (const k in e.tr) if (e.tr[k]) (TRD[k] || (TRD[k] = []))[5 + n] = e.tr[k];
});
const NL = 8;
const LANGS = [["English", "gb"], ["Français", "fr"], ["Español", "es"], ["Deutsch", "de"], ["Italiano", "it"], ["Português", "pt"], ...EXTRA.map((e) => [e.name, e.flag])];

// exact keys and templates, built like the game's lookup (templates sorted by their fixed text, longest first)
const TRX = new Map(), TRT = [];
for (const k in TRD) {
  if (k.indexOf("{0}") < 0) { TRX.set(k, TRD[k]); continue; }
  const ids = [];
  const re = k.replace(/[.*+?^$()|[\]\\]/g, "\\$&").replace(/\{(\d)\}/g, (m, d, off, str) => {
    ids.push(+d);
    return /(peasant|villager|sapling)$/.test(str.slice(0, off)) ? "([^\\s]{0,3})" : "(.*?)";
  });
  if (new Set(ids).size !== ids.length) continue;
  TRT.push({ k, re: new RegExp("^" + re + "$"), ids, v: TRD[k], w: k.replace(/\{\d\}/g, "").length });
}
TRT.sort((a, b) => b.w - a.w);

// the game's L() / tr0() for language li (0 = FR ... 7 = TR), recording every key it reads
let USED;
function L(s, li) {
  if (typeof s !== "string" || !s) return s;
  let e = TRX.get(s);
  if (e && e[li]) { USED.add(s); return e[li]; }
  const m = /^(\s*)([\s\S]*?)(\s*)$/.exec(s);
  if (m[2] !== s && m[2]) {
    e = TRX.get(m[2]);
    if (e && e[li]) { USED.add(m[2]); return m[1] + e[li] + m[3]; }
  }
  for (const t of TRT) {
    const mm = t.re.exec(s);
    if (!mm || !t.v[li]) continue;
    USED.add(t.k);
    const val = {};
    t.ids.forEach((d, i) => (val[d] = mm[i + 1]));
    return t.v[li].replace(/\{(\d)\}/g, (x, d) => {
      const v = val[+d];
      return v === undefined ? "" : /^[\d.,%+\- ]*$/.test(v) ? v : L(v, li);
    });
  }
  for (const sep of ["  -  ", " - ", " | ", "   "]) {
    if (s.indexOf(sep) > 0) {
      const P = s.split(sep), R = P.map((p) => L(p, li));
      if (R.some((x, i) => x !== P[i])) return R.join(sep);
    }
  }
  const hk = /^([\s\S]+?)( \[[^\]]{1,3}\])$/.exec(s);
  if (hk) { const b = L(hk[1], li); if (b !== hk[1]) return b + hk[2]; }
  if (/^[a-z]/.test(s)) {
    const K = s[0].toUpperCase() + s.slice(1);
    e = TRX.get(K);
    if (e && e[li]) { USED.add(K); return li === 2 ? e[li] : e[li][0].toLowerCase() + e[li].slice(1); }
  }
  return s;
}
// NaranxiaLang's two fallbacks after L() (Roblox texts glue a bullet or a symbol in front, or differ in case only)
const LOW = new Map();
for (const k of TRX.keys()) if (!LOW.has(k.toLowerCase())) LOW.set(k.toLowerCase(), k);
function Lr(s, li) {
  const r = L(s, li);
  if (r !== s) return r;
  const m = /^([^A-Za-z0-9]+)([A-Za-z][\s\S]*)$/.exec(s);
  if (m) { const b = L(m[2], li); if (b !== m[2]) return m[1] + b; }
  const t = s.trim(), k = LOW.get(t.toLowerCase());
  if (k && TRD[k][li]) { USED.add(k); return s.replace(t, TRD[k][li]); }
  return s;
}
// the Roblox side adds two splits the canvas game does not need: rich text tags and line breaks
const pieces = (s) => s.split(/<[^>]*>|\n/).filter((x) => /[A-Za-z]/.test(x));

// ---- Lua: every string literal, with the concatenation chains around it turned into samples ("Wave " .. n -> "Wave 7")
function luaTokens(src) {
  const out = [];
  let i = 0;
  const n = src.length;
  while (i < n) {
    const c = src[i];
    if (c === "-" && src[i + 1] === "-") {
      const lm = /^--\[(=*)\[/.exec(src.slice(i, i + 20));
      if (lm) { const end = src.indexOf("]" + lm[1] + "]", i); i = end < 0 ? n : end + lm[1].length + 2; }
      else { const end = src.indexOf("\n", i); i = end < 0 ? n : end; }
      continue;
    }
    if (c === '"' || c === "'") {
      let j = i + 1, s = "";
      while (j < n && src[j] !== c) {
        if (src[j] === "\\") {
          const d = src[j + 1];
          s += d === "n" ? "\n" : d === "t" ? "\t" : d;
          j += 2;
        } else s += src[j++];
      }
      out.push({ t: "S", v: s, at: i });
      i = j + 1;
      continue;
    }
    const lm = c === "[" && /^\[(=*)\[/.exec(src.slice(i, i + 20));
    if (lm) {
      const end = src.indexOf("]" + lm[1] + "]", i);
      out.push({ t: "S", v: src.slice(i + lm[0].length, end), at: i });
      i = end + lm[1].length + 2;
      continue;
    }
    if (/\s/.test(c)) { i++; continue; }
    if (src.startsWith("...", i)) { out.push({ t: "O", v: "..." }); i += 3; continue; }
    if (src.startsWith("..", i)) { out.push({ t: "C" }); i += 2; continue; }
    const w = /^[A-Za-z_][A-Za-z0-9_]*|^0x[0-9a-fA-F]+|^\d+(\.\d+)?(e-?\d+)?|^(==|~=|<=|>=|\/\/|::)/.exec(src.slice(i, i + 64));
    if (w) { out.push({ t: /^[A-Za-z_]/.test(w[0]) ? "W" : "O", v: w[0] }); i += w[0].length; continue; }
    out.push({ t: "O", v: c });
    i++;
  }
  return out;
}
const KW = new Set(["and", "or", "not", "then", "do", "end", "else", "elseif", "if", "local", "return", "function", "for", "while", "in", "until", "repeat"]);
// skip one operand of "..": unary, primary (name, number, string, (...), {...}), suffixes, then arithmetic on further primaries
function skipOperand(tk, i) {
  const bal = (j, open, close) => { let d = 0; for (; j < tk.length; j++) { if (tk[j].v === open) d++; else if (tk[j].v === close && --d === 0) return j + 1; } return j; };
  const primary = (j) => {
    while (tk[j] && (tk[j].v === "#" || tk[j].v === "-" || tk[j].v === "not")) j++;
    const t = tk[j];
    if (!t) return j;
    if (t.v === "(") j = bal(j, "(", ")");
    else if (t.v === "{") j = bal(j, "{", "}");
    else if (t.t === "W" && !KW.has(t.v)) j++;
    else if (t.t === "O" && /^[\d0]/.test(t.v)) return j + 1;
    else if (t.t === "S") return j + 1;
    else return j;
    for (;;) {
      const s = tk[j];
      if (!s) return j;
      if ((s.v === "." || s.v === ":") && tk[j + 1] && tk[j + 1].t === "W") j += 2;
      else if (s.v === "[") j = bal(j, "[", "]");
      else if (s.v === "(") j = bal(j, "(", ")");
      else if (s.t === "S" && tk[j - 1].t === "W") j++;
      else return j;
    }
  };
  let j = primary(i);
  while (tk[j] && ["+", "-", "*", "/", "%", "^", "//"].includes(tk[j].v)) j = primary(j + 1);
  return j;
}
const NUM = "7";
function luaSamples(src, file) {
  const tk = luaTokens(src), out = [];
  for (let i = 0; i < tk.length; i++) {
    if (tk[i].t !== "S") continue;
    // a chain that starts with a literal; a literal right after ".." belongs to a chain already read or starts after an operand
    let s = (tk[i - 1] && tk[i - 1].t === "C") ? NUM : "";
    let j = i, lits = [];
    for (;;) {
      if (tk[j].t === "S") { s += tk[j].v; lits.push(tk[j].v); j++; }
      else { j = Math.max(skipOperand(tk, j), j + 1); s += NUM; }
      if (!tk[j] || tk[j].t !== "C") break;
      j++;
      if (!tk[j]) break;
    }
    // string.format("...%d...") and :format: the format codes become numbers
    s = s.replace(/%[-+#0]*\d*(\.\d+)?[dsifgxq]/g, NUM).replace(/%%/g, "%");
    // the source line and the call the literal is an argument of tell code names (attributes, instances, events) from texts
    const ls = src.lastIndexOf("\n", tk[i].at) + 1, le = src.indexOf("\n", tk[i].at);
    const line = src.slice(ls, le < 0 ? src.length : le);
    const fn = tk[i - 1] && tk[i - 1].v === "(" && tk[i - 2] ? tk[i - 2].v : "";
    const code = /^(GetAttribute|SetAttribute|GetAttributeChangedSignal|FindFirstChild|WaitForChild|FindFirstChildOfClass|FindFirstChildWhichIsA|IsA|new|GetService|FireServer|FireAllClients|FireClient|BindToRenderStep|UnbindFromRenderStep|require|warn|print|error|format)$/.test(fn) && !(fn === "format" && /Text|msg|Toast/.test(line));
    out.push({ s, lits, file, line, code: code || /\b(warn|print|error)\s*\(/.test(line) });
    i = j - 1;
  }
  return out;
}

// sources: every Roblox script, plus the game's build catalogue (unit, building and research names live in ReplicatedStorage.Naranxia.Config,
// which is not in the snapshot; the catalogue holds the same English names)
const samples = [];
for (const f of fs.readdirSync(PLACE).filter((f) => f.endsWith(".lua")).sort()) samples.push(...luaSamples(fs.readFileSync(path.join(PLACE, f), "utf8"), f));
for (const m of fs.readFileSync(path.join(SRC, "ui/build-catalog.js"), "utf8").matchAll(/"((?:[^"\\]|\\.)*)"/g)) samples.push({ s: m[1], lits: [m[1]], file: "build-catalog.js" });
// texts the server reads from data files (dragon tree, achievements...) come through the Lua literals above

const keep = new Set(), missing = new Map();
const looksCode = (s) =>
  !/[A-Za-z]{2}/.test(s) || /^(rbx|https?:|Enum\.|[A-Z][A-Za-z]+(Service|Gui|Label|Button|Frame|Part|Value|Layout|Stroke|Corner|Gradient|Padding|Constraint|Sound|Event|Folder|Model|Script))$/.test(s) ||
  /^[a-z_][A-Za-z0-9_]*$/.test(s) || /^[A-Z][A-Za-z0-9]*[A-Z][A-Za-z0-9]*$/.test(s) || /^[A-Z_0-9]+$/.test(s) || /[{}=;\\]|\(\)|\.\w+\(|^#[0-9a-f]{6}$|^%|\.(png|json|ogg)$/.test(s);
for (const { s, file, line = "", code } of samples) {
  for (const p of pieces(s)) {
    let changed = false;
    for (let li = 0; li < NL; li++) {
      USED = keep;
      if (Lr(p, li) !== p) changed = true;
    }
    const tt = p.trim();
    const shown = /Text|label|[bB]utton|msg|[tT]oast|[bB]anner|[pP]anel|btn|kingSay|SetAttribute\("(Ev|Quest|Banner)/.test(line) || /\s/.test(tt);
    if (!changed && !code && shown && !looksCode(tt) && tt.replace(/[^A-Za-z]/g, "").length >= 3 && (/\s/.test(tt) || /^[A-Z][a-z]+[!.?:]?$/.test(tt)) && file !== "build-catalog.js") {
      const at = missing.get(tt) || new Set();
      at.add(file.replace(/\.(client|server|module)\.lua$/, ""));
      missing.set(tt, at);
    }
  }
}
// names never translate (game rule): drop them from the report
for (const k of [...missing.keys()]) if (/^(NARANXIA|Naranxia|Hammerdawn Studio\.?|King Naraige)$/.test(k)) missing.delete(k);

// ---- flags: the game's drawFlag (i18n/language.js) rasterised at 30 x 20 inside a 32 x 32 icon, 4 x 4 supersampled
function flagRLE(code) {
  const W = 32, S = 4, X0 = 1, Y0 = 6, FW = 30, FH = 20;
  const px = new Float32Array(W * W * 4);
  const hex = (h) => { h = h.slice(1); if (h.length === 3) h = h.replace(/./g, "$&$&"); return [0, 2, 4].map((o) => parseInt(h.slice(o, o + 2), 16)); };
  const ops = [];
  const R = (c, a, b, w, h) => ops.push((x, y) => (x >= a && x < a + w && y >= b && y < b + h ? c : null));
  const C = (c, cx, cy, r) => ops.push((x, y) => ((x - cx) * FW) ** 2 + ((y - cy) * FH) ** 2 < (r * FH) ** 2 ? c : null);
  const LN = (c, lw, ax, ay, bx, by) => ops.push((x, y) => {
    const X = x * FW, Y = y * FH, AX = ax * FW, AY = ay * FH, BX = bx * FW, BY = by * FH;
    const dx = BX - AX, dy = BY - AY, t = Math.max(0, Math.min(1, ((X - AX) * dx + (Y - AY) * dy) / (dx * dx + dy * dy)));
    return Math.hypot(X - AX - t * dx, Y - AY - t * dy) < (lw * FH) / 2 ? c : null;
  });
  if (code === "fr") { R("#0055a4", 0, 0, 1 / 3, 1); R("#fff", 1 / 3, 0, 1 / 3, 1); R("#ef4135", 2 / 3, 0, 1 / 3, 1); }
  else if (code === "it") { R("#009246", 0, 0, 1 / 3, 1); R("#fff", 1 / 3, 0, 1 / 3, 1); R("#ce2b37", 2 / 3, 0, 1 / 3, 1); }
  else if (code === "de") { R("#000", 0, 0, 1, 1 / 3); R("#dd0000", 0, 1 / 3, 1, 1 / 3); R("#ffce00", 0, 2 / 3, 1, 1 / 3); }
  else if (code === "es") { R("#aa151b", 0, 0, 1, 1); R("#f1bf00", 0, 0.25, 1, 0.5); }
  else if (code === "pt") { R("#046a38", 0, 0, 0.4, 1); R("#da291c", 0.4, 0, 0.6, 1); C("#ffe000", 0.4, 0.5, 0.22); }
  else if (code === "nl") { R("#ae1c28", 0, 0, 1, 1 / 3); R("#fff", 0, 1 / 3, 1, 1 / 3); R("#21468b", 0, 2 / 3, 1, 1 / 3); }
  else if (code === "pl") { R("#fff", 0, 0, 1, 0.5); R("#dc143c", 0, 0.5, 1, 0.5); }
  else if (code === "tr") { R("#e30a17", 0, 0, 1, 1); C("#fff", 0.38, 0.5, 0.3); C("#e30a17", 0.43, 0.5, 0.24); C("#fff", 0.6, 0.5, 0.1); }
  else {
    R("#012169", 0, 0, 1, 1);
    LN("#fff", 0.2, 0, 0, 1, 1); LN("#fff", 0.2, 1, 0, 0, 1); LN("#c8102e", 0.08, 0, 0, 1, 1); LN("#c8102e", 0.08, 1, 0, 0, 1);
    R("#fff", 0.42, 0, 0.16, 1); R("#fff", 0, 0.36, 1, 0.28); R("#c8102e", 0.45, 0, 0.1, 1); R("#c8102e", 0, 0.4, 1, 0.2);
  }
  for (let py = Y0; py < Y0 + FH; py++)
    for (let pxx = X0; pxx < X0 + FW; pxx++) {
      const acc = [0, 0, 0];
      for (let sy = 0; sy < S; sy++)
        for (let sx = 0; sx < S; sx++) {
          const x = (pxx - X0 + (sx + 0.5) / S) / FW, y = (py - Y0 + (sy + 0.5) / S) / FH;
          let col = "#000";
          for (const op of ops) { const c = op(x, y); if (c) col = c; }
          hex(col).forEach((v, k) => (acc[k] += v));
        }
      const o = (py * W + pxx) * 4;
      px[o] = acc[0] / (S * S); px[o + 1] = acc[1] / (S * S); px[o + 2] = acc[2] / (S * S); px[o + 3] = 255;
    }
  // RLE as NaranxiaIcons.decode reads it: "~NN" skips transparent pixels, "*NN" repeats the next pixel, a pixel is 4 hex RGB555 + 1 hex alpha
  let out = "", i = 0;
  const pix = (k) => { const q = (v) => Math.round((px[k + v] * 31) / 255); return ((q(0) * 1024 + q(1) * 32 + q(2)).toString(16).padStart(4, "0") + Math.round(px[k + 3] / 17).toString(16)); };
  while (i < W * W) {
    if (px[i * 4 + 3] === 0) { let n = 0; while (i < W * W && px[i * 4 + 3] === 0 && n < 255) { n++; i++; } out += "~" + n.toString(16).padStart(2, "0"); continue; }
    const p = pix(i * 4);
    let n = 1;
    while (i + n < W * W && n < 255 && px[(i + n) * 4 + 3] && pix((i + n) * 4) === p) n++;
    out += (n > 1 ? "*" + n.toString(16).padStart(2, "0") : "") + p;
    i += n;
  }
  return out;
}

// ---- write
// exact keys in "k"; templates in "t" in the game's match order (longest fixed text first, then table order)
const K = {}, TP = [];
const row = (k) => Array.from({ length: NL }, (_, i) => TRD[k][i] || "");
for (const k of [...keep].sort()) if (k.indexOf("{0}") < 0) K[k] = row(k);
for (const t of TRT) if (keep.has(t.k)) TP.push([t.k, row(t.k)]);
const flags = {};
for (const [, f] of LANGS) flags[f] = flagRLE(f);
const json = JSON.stringify({ v: 1, langs: LANGS, k: K, t: TP, flags });
fs.writeFileSync(path.join(ROOT, "roblox/data/i18n.json"), json);
fs.mkdirSync(path.join(ROOT, "roblox/data/hd-localization"), { recursive: true });
const miss = [...missing].sort((a, b) => a[0].localeCompare(b[0])).map(([s, f]) => `${[...f].join(",")}\t${s.replace(/\n/g, "\\n")}`);
fs.writeFileSync(path.join(ROOT, "roblox/data/hd-localization/i18n_missing.txt"), miss.join("\n") + "\n");
console.log(`keys ${Object.keys(K).length} + templates ${TP.length} of ${Object.keys(TRD).length}, ${json.length} bytes, untranslated ${miss.length}`);
