import fs from "fs";
const s = fs.readFileSync("/home/claude/naranxia/packages/game/src/ui/build-menu.js", "utf8");
const a = s.indexOf("const TIPS = {");
let i = s.indexOf("{", a), d = 0, j = i;
for (; j < s.length; j++) { const c = s[j]; if (c === "{") d++; else if (c === "}") { d--; if (!d) break; } }
const T = new Function("return " + s.slice(i, j + 1))();
for (const m of s.matchAll(/TIPS\["(cat:\w+)"\] = (\[[^\]]*\]);/g)) T[m[1]] = JSON.parse(m[2]);
const esc = (x) => JSON.stringify(x);
let out = "{\n";
for (const k of Object.keys(T)) if (T[k].every((x) => typeof x === "string")) out += "\t[" + esc(k) + "] = { " + T[k].map(esc).join(", ") + " },\n";
out += "}";
fs.writeFileSync("tips.lua", out);
console.log(Object.keys(T).length, Object.keys(T).filter(k=>k.startsWith("cat:")));
