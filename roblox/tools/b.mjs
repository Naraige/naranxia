import { build } from "../../node_modules/esbuild/lib/main.js";
await build({ entryPoints: ["./entry.js"], bundle: true, format: "esm", platform: "node", outfile: "./out.mjs", logLevel: "error", define: { __NX_VERSION__: '"dev"', __NX_NOTES__: '""' } });
