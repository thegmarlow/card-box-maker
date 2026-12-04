// Renders one part of card_box.scad with OpenSCAD compiled to WebAssembly.
// A fresh instance per render: an Emscripten main() can only run once per instance.
import { createOpenSCAD } from "https://cdn.jsdelivr.net/npm/openscad-wasm-prebuilt@1.2.0/dist/openscad.js";

// This build ships no fonts: give fontconfig a config pointing at our bundled Liberation Sans Bold.
const font = fetch(new URL("fonts/LiberationSans-Bold.ttf", import.meta.url)).then(r => r.arrayBuffer());
const FONTS_CONF = `<?xml version="1.0"?><!DOCTYPE fontconfig SYSTEM "fonts.dtd"><fontconfig><dir>/fonts</dir></fontconfig>`;

onmessage = async ({ data: { source, params } }) => {
  const log = [];
  try {
    const openscad = await createOpenSCAD({ noInitialRun: true, print: t => log.push(t), printErr: t => log.push(t) });
    const inst = openscad.getInstance();
    inst.FS.mkdir("/fonts");
    inst.FS.writeFile("/fonts/LiberationSans-Bold.ttf", new Uint8Array(await font));
    inst.FS.writeFile("/fonts/fonts.conf", FONTS_CONF);
    inst.FS.mkdir("/etc"); inst.FS.mkdir("/etc/fonts");
    inst.FS.writeFile("/etc/fonts/fonts.conf", FONTS_CONF);
    inst.FS.writeFile("/box.scad", source);
    // -D values are OpenSCAD expressions: strings are JSON-quoted (name is validated to safe characters by the page)
    const defs = Object.entries(params).flatMap(([k, v]) => ["-D", `${k}=${typeof v === "string" ? JSON.stringify(v) : v}`]);
    const code = inst.callMain(["/box.scad", "--export-format=binstl", "-o", "/out.stl", ...defs]);
    if (code !== 0) throw new Error(`OpenSCAD exited with code ${code}`);
    const stl = inst.FS.readFile("/out.stl", { encoding: "binary" });
    postMessage({ stl, log: log.join("\n") }, [stl.buffer]);
  } catch (e) {
    postMessage({ error: String(e.message || e), log: log.join("\n") });
  }
};
