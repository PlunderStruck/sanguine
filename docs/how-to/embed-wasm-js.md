# Use Sanguine from JavaScript

The folder `lib/` holds a small JavaScript library around the same engine, built as WebAssembly. It runs in Node.js 18 or newer, in browsers and in workers. It needs no other packages.

## Get the library

There is no package in the npm registry. Build the WebAssembly file, then install the repository folder into your project:

```bash no-run
git clone https://github.com/PlunderStruck/sanguine.git
(cd sanguine && blood pkg fetch && tools/build_all.sh web)
```

[Build the programs](../README.md#build-the-programs) says what the build needs. The next command makes a link to the folder and asks no registry. The package is called `sanguine-3d`.

```bash
npm install --no-audit --no-fund ./sanguine > /dev/null
node -e 'import("sanguine-3d").then(async s => console.log((await s.getSpec()).split("\n")[0]))'
```

```text output
Sanguine-Pipe (Z-up, watertight, default m; scalars persist; # comment, // floor-div):
```

You can also do without npm: copy `dist/web/`, which has only `lib/` and `wasm/`, and import `lib/index.mjs`.

## Make a part and its files

```js
import { writeFile } from "node:fs/promises";
import { evalPipe, exportMesh, renderPng, drawSvg } from "sanguine-3d";

const code = `
units("mm")
flange = box(80, 40, 8)
  | cut(cyl(10, 20))
  | bevel(vertical, 2.5)
  | mat("steel", color=(0.55, 0.68, 0.85), metallic=0.9, roughness=0.25)
`;

const seen = await evalPipe(code);
console.log(seen.text);

await writeFile("flange.glb", await exportMesh(code, "glb"));
await writeFile("flange.3mf", await exportMesh(code, "3mf"));
await writeFile("flange.step", await exportMesh(code, "step"));
await writeFile("flange.png", await renderPng(code, 512));
await writeFile("flange.svg", await drawSvg(code));
```

```text output
OK [36.85ms] parts=1 unit=mm
- flange: V=80 F=120 WT=ok NM=0 B=0 g=1 vol=23002.844 bbox=[-40.00,-20.00,-4.00]..[40.00,20.00,4.00] size=[80.00,40.00,8.00]
  tags: back(1) bevel(4) bottom(40) front(1) left(1) right(1) side(32) top(40)
diff: +flange (vol=23002.844)
```

Each call runs the script again. That is fine for one part. Use a session when you want several files of a large model.

`exportMesh` can write every format of `sanguine` that needs no Blender, except JPG. [Formats](../reference/language-and-formats.md#formats) lists them.

A script with a mistake, or a part that is not a closed solid, throws an error with the same text as the command line:

```js
import { evalPipe } from "sanguine-3d";

try {
  await evalPipe("p = box(4, 2");
} catch (e) {
  console.log(e.message);
}
```

```text output
line 1: expected ')', got end of input
```

## Keep a scene and change it

```js
import { writeFile } from "node:fs/promises";
import { loadSanguine } from "sanguine-3d";

const engine = await loadSanguine();
const session = engine.createSession();
try {
  session.eval('base = box(4, 4, 0.4) | mat("base", color=(0.25, 0.28, 0.34))');
  session.tx("checkpoint", "after_base");
  session.eval('post = cyl(0.4, 2.0, z0=0.4) | mat("steel", color=(0.7, 0.72, 0.76), metallic=0.8)');

  const facts = session.invariants("post");
  console.log(facts.watertight, facts.volume.toFixed(3));

  // All parts in one GLB file, each a node of its own.
  await writeFile("assembly.glb", session.exportSceneBytes());

  session.tx("rollback", "after_base");
  console.log(Object.keys(session.inspect().parts));
} finally {
  session.free();
}
```

```text output
true 0.999
[ 'base' ]
```

Call `session.free()` at the end, or the memory of the scene is not given back. `loadSanguine()` returns the same engine each time. `loadSanguine(undefined, { fresh: true })` makes a new one.

## Forms and photos

All of the language works here, also forms and `mesh()`. A photo is a PNG with the mode `photo`. It uses one thread, so keep it small:

```js
import { writeFile } from "node:fs/promises";
import { loadSanguine } from "sanguine-3d";

const session = (await loadSanguine()).createSession();
try {
  session.eval(`
units("mm")
_knob = form_rod(10, 14, top=3) | cut(form_ball(30, at=(0, 0, 42)), round=1)
knob = _knob | mat("wood", (0.55, 0.32, 0.16), roughness=0.5) | mesh(tol=0.05, smallest=0.5)
camera((40, -60, 40), (0, 0, 0), fov=25)
`);
  await writeFile("knob.png", session.exportBytes("png", { size: 160, mode: "photo", view: "camera" }));
  await writeFile("knob.step", session.exportBytes("step"));
} finally {
  session.free();
}
```

## Browsers and workers

The `exports` of `package.json` choose the entry for you:

| Where | Entry | How it gets the engine |
| --- | --- | --- |
| Node.js, Bun, Deno | `lib/index.mjs` | reads `wasm/sanguine.wasm` from the disk |
| Cloudflare Workers | `lib/workerd.mjs` | imports `sanguine.wasm` as a module |
| Browsers and other edge runtimes, or `sanguine-3d/edge` | `lib/edge.mjs` | you hand it over |

`lib/edge.mjs` uses no `node:` module. It takes a `WebAssembly.Module`, a `Response`, the bytes or an address. This runs the entry for browsers inside Node.js:

```js
import { readFile } from "node:fs/promises";
import { loadSanguine } from "sanguine-3d/edge";

const bytes = await readFile(new URL(import.meta.resolve("sanguine-3d/sanguine.wasm")));
const engine = await loadSanguine(bytes);
const session = engine.createSession();
try {
  console.log(session.eval("part = box(2, 2, 1) | bevel(vertical, 0.2)").ok);
} finally {
  session.free();
}
```

```text output
true
```

In a browser, hand over the answer of `fetch`. Serve the file as `application/wasm`, so the browser can compile it while it loads:

```js no-run
import { loadSanguine } from "./lib/edge.mjs";

const engine = await loadSanguine(fetch("/wasm/sanguine.wasm"));
```

With a bundler for edge functions:

```js no-run
import wasm from "sanguine-3d/sanguine.wasm";
import { exportMesh } from "sanguine-3d";

const glb = await exportMesh("a = box(1, 1, 1)", "glb", { wasm });
```

In a Cloudflare Worker:

```js no-run
import { exportMesh } from "sanguine-3d";

export default {
  async fetch(request) {
    const glb = await exportMesh(await request.text(), "glb");
    return new Response(glb, { headers: { "content-type": "model/gltf-binary" } });
  },
};
```

Nobody has run the last three examples in a browser or on these services yet. The library code they use runs in Node.js.

`wasm/sanguine.wasm` is a little under 10 MB, and about 3.6 MB when it is packed with gzip. Look at the size limit of your service.

When the engine runs out of memory, it throws a `WebAssembly.RuntimeError`. The library then forgets that engine, and the next call starts a new one. Sessions of the old one are gone.

## Read more

- [Interfaces: MCP, JavaScript and HTTP](../reference/apis.md)
- [Language, units and formats](../reference/language-and-formats.md)
