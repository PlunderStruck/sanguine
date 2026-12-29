# Interfaces: MCP, JavaScript and HTTP

All interfaces run the same language and give the same report. [Language, units and formats](language-and-formats.md) describes what a script can say.

## MCP

`sanguine-mcp [--root DIR]... [--log FILE] [--max-faces N] [--max-import-bytes N]` speaks JSON-RPC 2.0 on standard input and output, one message on each line.

- **Name and version:** `sanguine-mcp`, `0.8.0`.
- **Protocol versions:** `2024-11-05`, `2025-06-18` and `2025-11-25`. The server answers with the one the client asks for. For any other it answers `2024-11-05`.
- **Methods:** `initialize`, `ping`, `tools/list`, `tools/call`, `prompts/list`, `prompts/get`, `resources/list`, `resources/read`. `notifications/cancelled` stops a running script. The scene is then as it was before.
- **Prompts:** `print-ready-part`, `visual-review`, `assembly-check`.
- **Resources:** `sanguine://spec`, and `sanguine://spec/` with `patterns`, `look`, `deform`, `curves`, `forms`, `hair`, `rig`, `uv`, `normals`, `remesh`, `scene`, `stdlib` or `limits`.
- **Longest message:** 16 MiB. A longer one gets error `-32600`, and the session goes on.

### Tools

| Tool | Arguments | What it does |
| --- | --- | --- |
| `eval` | `code`, `file`, `draft`, `strict`, `brief`, `out`, `part`, `scene`, `size`, `view`, `mode`, `inline` | Runs a script (inline `code` or disk `file`) on the scene and reports [what changed](../how-to/connect-ai-agents.md#what-an-agent-gets-back), with a small picture of it (or a magenta fault close-up on strict rollback) |
| `look` | `from`, `zoom`, `pick`, `at`, `span`, `photo`, `match`, `fov`, `line`, `snap`, `trace`, `trace_closed`, `trace_band`, `grid`, `before`, `pose`, `game`, `part`, `color`, `size` | Shows the scene from up to 4 sides next to each other, or in poses and movements, tells what is at a pixel of the last picture (including reflections and what lies behind glass), or lays the scene over a photo |
| `inspect` | `part`, `lint`, `profile`, `topic` | Without arguments: the scene. `part`: planes, bores, symmetry and walls of one part. `lint: true`: warnings and contacts, by the rules of `profile`. `topic`: a chapter of the language description, `functions` for a list of all operations, or the name of one |
| `check` | `kind`, `part`, `with` | The work of the four programs below, on the open scene, and [bumps, places and jobs](#check). Without arguments it lists the kinds and what each takes in `with` |
| `tx` | `action`, `tag` | `checkpoint`, `rollback`, `undo` or `reset`. `tag` is `default` when you give none |
| `export` | `path` or `paths`, `game`, `part`, `scene`, `size`, `view`, `mode`, `inline`, `background`, `options` | Writes files or pictures of the scene as it is |

| Argument | Type | Meaning |
| --- | --- | --- |
| `code` | text | inline script source for `eval` (alternative to `file`) |
| `file` | text | path to a `.sang` script file on disk for `eval` (resolves `include()` relative to its directory) |
| `draft` | yes or no | relaxed sculpt mode for `eval`: keep faulty parts with warnings instead of rolling back |
| `strict` | yes or no | refuse parts that are not closed solids. On when not given |
| `brief` | yes or no | report only parts that are new, changed or faulty |
| `out`, `paths` | list of texts | files to write. The ending of the name chooses the format |
| `part` | text | only this part. Not together with `scene` |
| `scene` | yes or no | all named parts together |
| `size` | whole number | width and height of a picture in pixels, 128 to 2048. 512 when not given |
| `view` | text | `quad`, `front`, `back`, `right`, `left`, `top`, `iso` or `camera`, which is the last `camera()` of the scene, or `camera:NAME` |
| `mode` | text | `shaded`, `section`, `wire`, `scale`, `photo` or `stripes` |
| `inline` | yes or no | send pictures along with the answer. On when not given |
| `background` | yes or no | `export`: do not wait for a photo. The answer comes at once with the number of a [job](#check) |
| `options` | object | pictures: `paths` of light for a photo, `light` (`studio`, `portrait`, `overcast`, `showroom` or `hall`), `floor` (its brightness, 0 to 1) and `soft` (lamps that many times as wide, 1 to 20) for a photo, `aa`, `height`, `transparent`, `pose` such as `"walk@0.4"`, `beside`, a photo to put next to the picture, seen by the camera that `look` found for it, and `crop` such as `[[100,200,500,600]]`, boxes of the photo. Drawings: `callouts`, and `fit` such as `["20=H7"]` |
| `from` | list of texts | sides: `front`, `right`, `back`, `left`, `top`, `bottom`, `iso`, degrees to turn and tilt such as `"35,10"`, or the name of a camera |
| `zoom` | 4 numbers | the box of the last picture that is to fill the new one: left, top, right, bottom |
| `pick` | list of points | pixels of the last picture. The answer has the part, the point on its skin and the way it looks |
| `at`, `span` | 3 numbers, number | the middle of the picture and how much it shows, in units of the model |
| `photo` | text | a PNG or JPEG of the real thing. The picture shows the photo, the model seen the same way, and both in one. `zoom` and `pick` are then pixels of the photo |
| `match` | list of 5 numbers each | the same place in the photo and on the model: photo x, photo y, model x, y, z. One of the last three may be `null` when it is not known. Two or more lay the model over the photo, and the server remembers how |
| `line` | list of points | pixels of the photo along an edge, such as a jaw or a roof. The answer says how far the model's edge is from the line at each place. All of `from`, `zoom`, `grid`, `match`, `line` and `pick` go together in one call |
| `fov`, `snap`, `grid` | number, number, yes or no | with `photo`: the degrees it shows from top to bottom, when its lens is known; how many pixels a line may move onto the edge in the photo; and thin lines with their numbers in the margins |
| `before` | text | compare with `last`, the state before the last change, or with a checkpoint |
| `pose` | list of texts | poses, movements (four moments each) or moments such as `"walk@0.4"`, one beside the other. The answer says what is wrong in them |
| `game` | yes or no | `look`: the full model beside its light versions. `export`: writes the light version that `game()` describes, with bones and movements |
| `color` | text | `clay`, `own`, `wire` or `stripes`, and for a model with bones `bones`, `strain` or `weights:BONE`. `clay` when not given |

An unknown argument or a value of the wrong type is refused before anything runs. The scene and the files stay as they were.

### Check

| Kind | `with` | Answer |
| --- | --- | --- |
| `bumps` | `least` 0.5 (degrees), `at` and `span` | dents, bumps and creases of a skin that should run smoothly: how deep, how wide, on which part and where, worst first, and a picture under striped light with their numbers |
| `hidden` | `from` | the parts of which nothing shows from outside, whichever way the model is turned, what lies before each, and a picture of these alone |
| `probe` | `points`, up to 500 | one line for each place: the nearest part, the distance, the point on its skin and the kind of surface there |
| `photos` | `photos`: a list of `{"photo", "from", "line", "part", "match", "same", "mirror", "pose"}`, or the path of a JSON file with it. `"line": []` alone forgets a photo. Without it, the lines and places of every photo looked at so far | how far the model is from all of them, for each photo, curve and place, what each was at the last check, a better camera where the one of a photo stands wrong, which line has no edge of the model near it, and one picture of all. `part` holds the lines beside it against that part alone, as `look` does with `part`. `same` names places and edges that two photos or more show, as [in a shell](cli.md#look): the answer says where they lie in space. `pose` is the `pose()` that a photo shows the thing in |
| `epipolar` | `from` (camera A), `at` (`[px, py]`), `to` (camera B), `photo` (file B), optional `zoom` | projects a pixel from photo A as a cyan epipolar guide line onto photo B and lists top edge crossings with triangulated 3D points |
| `solve` | `vars` (`{name: [lo, hi]}`), optional `photos`, `script`/`file`, `targets`, `iters`, `ridge`, `apply` | runs damped Levenberg-Marquardt optimization over script scalar variables or indexed 3D grid entries (e.g. `"_rows[2][3].z"`) against all calibrated photos and optionally rewrites/evaluates the scene |
| `appearance` | `photo`, `from`, `light`, `floor`, `soft`, `paths`, `size` | compares a path-traced photo render against the reference photo per visible part (brightness, contrast, clipped glare, crushed blacks, color tint) with a 3-panel diff image |
| `job` | `id`, `wait` in seconds, up to 50 | a photo that is still being drawn, or how long it has been going. Without `id` all of them |

A photo that is not done after 45 seconds goes on as a job, so that no client gives up waiting. Modelling goes on meanwhile: the photo shows the scene as it was when you asked. The next answer after it is done says so.

### After a crash

The scene lives in a second process. When a script brings it down, or something ends it from outside, the server starts a new one and the scene is there again. A scene that took more than 2 seconds to make is kept and comes back without that work. `export {"path": "all.scene"}` writes the same to a file, for `load_scene("all.scene")` in a later session. Such a file holds everything exactly, also forms, bones, cameras and settings, but only the same version of Sanguine reads it. To keep a model for good, keep its script or a `.glb`.

### Limits on files

Without `--root` the server reads and writes wherever its user may. With `--root DIR` (you can give several) or `SANGUINE_MCP_ROOT=DIR[:DIR]` it stays inside these folders. This holds for `out`, `path`, `paths`, and for `load()` in scripts. Links and `..` are followed before the check. When one path of a call is outside, nothing of that call is written:

```bash
mkdir -p allowed
echo '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"eval","arguments":{"code":"a = box(1,1,1)","out":["../x.glb"]}}}' \
  | sanguine-mcp --root allowed | grep -o 'ERR: [^:]*'
```

```text output
ERR: output path '../x.glb' is outside the allowed --root folder(s)
```

A root that is empty or no folder stops the server with exit code 2. A relative path counts from the folder where the server starts, or from the first root when that folder is outside all roots.

`--log FILE` or `SANGUINE_MCP_LOG` writes one line of JSON for each call. `sanguine ledger FILE` adds up what the calls cost.

### Other servers

| Start | Tools |
| --- | --- |
| `sanguine-cad --mcp` | `cad_inspect_step`, `cad_import_step`, `cad_cnc_check`, `cad_iso_fit`, `cad_params`, `cad_probe`, `cad_solve_sketch`, `cad_resolve_workplane` |
| `sanguine-print --mcp` | `print_check`, `print_prep`, `print_export`, `print_profiles` |
| `sanguine-fem mcp` | `fem_materials`, `fem_check` |
| `sanguine-sheet mcp` | `sheet_bend_calc`, `sheet_unfold`, `sheet_fold` |

Agents need these only when they have no `sanguine-mcp`, whose tool `check` does the same work on the open scene. All four take `--root` after `--mcp` or `mcp`, with the same meaning, and `SANGUINE_MCP_ROOT`. The first two take `--log` as well.

## JavaScript

[Use Sanguine from JavaScript](../how-to/embed-wasm-js.md) shows how to get the library and has examples. The types are in [`lib/index.d.ts`](../../lib/index.d.ts).

| Import | File | For |
| --- | --- | --- |
| `sanguine-3d` | `lib/index.mjs`, `lib/workerd.mjs` or `lib/edge.mjs` | chosen by the runtime |
| `sanguine-3d/edge` | `lib/edge.mjs` | browsers and edge runtimes. You hand over the engine |
| `sanguine-3d/workerd` | `lib/workerd.mjs` | Cloudflare Workers |
| `sanguine-3d/sanguine.wasm` | `wasm/sanguine.wasm` | the engine |

### Functions

| Function | Returns |
| --- | --- |
| `loadSanguine(source?, { fresh? })` | the engine. The same one each time, unless `fresh` is true |
| `evalPipe(code, options?)` | the report |
| `exportMesh(code, format = "glb", options?)` | the file as `Uint8Array` |
| `renderPng(code, size = 512, options?)` | the picture as `Uint8Array` |
| `drawSvg(code, options?)` | the drawing as text |
| `getSpec({ dialect?, gbnf?, wasm? })` | the language description or the grammar |
| `getSpecTopic(topic, { wasm? })` | one chapter of it |

Options: `strict` (on when not given), `dialect` (`"pipe"` or `"compact"`), `unit`, and `wasm` for the engine. `exportMesh`, `renderPng` and `drawSvg` also take `part`, `scene`, `size`, `view`, `mode`, `transparent` and `labels`. With `completeScene: true`, `exportMesh` fails when a file of one part leaves out other objects, instead of warning. All functions return a promise.

A report has `ok`, `boolean_approximate`, `elapsed_ms`, `parts` (facts for each part by name), `diff`, `warnings` and `text`.

### Engine and session

`engine.spec(options?)`, `engine.specTopic(topic)` and `engine.createSession()`. A session has:

| Method | What it does |
| --- | --- |
| `eval(code, options?)` | runs a script on the scene and returns the report |
| `inspect()` | the report of the scene as it is |
| `inspectPart(part)` | one part as text |
| `invariants(part?)` | numbers of one part: `verts`, `faces`, `watertight`, `non_manifold_edges`, `boundary_edges`, `genus`, `volume`, `surface_area`, `bbox_min`, `bbox_max`, `size`, `tags` and more |
| `features(part?)` | planes, bores and bosses, symmetry, wall thickness |
| `lint({ profile?, includeRawBox? })` | warnings and contacts |
| `tx(action, tag?)` | `checkpoint`, `rollback`, `undo`, `reset` |
| `setUnit(unit)` | sets the unit |
| `insertAsset(name, bytes)` | gives `load("name")` a file from memory |
| `exportBytes(format, options?)` | one part as a file. Options: `part`, and for a picture `size`, `view`, `mode`, `transparent`, `labels` |
| `exportSceneBytes(format = "glb")` | all parts as one file |
| `exportViewPngBytes(options?)` | a picture. Also takes `scene`, `transparent`, `labels` and `mode` |
| `exportScenePngBytes(size?, view?)`, `exportSceneSvg()` | a picture or a drawing of all parts |
| `exportIndexedTriangles({ part?, normalize? })` | points and triangles of one part for a viewer. `normalize` fits them into a box of size 1 |
| `syncStatus()`, `markRendered()` | whether the last picture and file are older than the scene |
| `free()` | gives the memory back |

After a crash inside the engine (`WebAssembly.RuntimeError`) its sessions are gone. The next call to `loadSanguine` starts a new one.

## HTTP server

`sanguine-server [--bind ADDRESS:PORT] [--workers N] [--timeout SECONDS]`. [Run the HTTP server](../how-to/deploy-http-server.md) has examples and the settings.

| Request | Answer |
| --- | --- |
| `GET /health` | `{"status":"ok","version":"0.8.0","workers":4}` |
| `GET /spec` | the language description. `?topic=NAME` gives a chapter, `?gbnf=1` the grammar, `?dialect=compact` the short dialect |
| `POST /v1/eval` | runs a script |
| `POST /v1/process` | converts one mesh |

### `/v1/eval`

| Field | Type | Meaning |
| --- | --- | --- |
| `code` | text, needed | the script |
| `format` | text | `json` (when not given), `text`, `png`, `svg` or a mesh format such as `glb`, `step`, `3mf`, `stl` |
| `strict` | yes or no | on when not given |
| `dialect` | text | `pipe` or `compact` |
| `unit` | text | unit of the numbers |
| `part` | text | which part to write. Without it, the one that changed last |
| `size` | number | pixels of a picture |
| `assets` | object | files for `load()`: name and content as base64 |

### `/v1/process`

| Field | Type | Meaning |
| --- | --- | --- |
| `asset_base64` | text, needed | the mesh |
| `input_format`, `output_format` | text | formats. The output is `glb` when not given |
| `unit` | text | unit of the numbers |
| `yup` | yes or no | the mesh has Y up |
| `scale` | number or list of three | factor, for all directions or for each |
| `center_z0` | yes or no | set it on the floor |
| `decimate` | number | part of the triangles to keep, between 0 and 1 |
| `target_faces` | whole number | how many triangles to keep |
| `size` | number | pixels of a picture |

Files come with the headers `X-Sanguine-Exec-Ms`, `X-Sanguine-Watertight`, `X-Sanguine-NonManifold`, `X-Sanguine-Verts` and `X-Sanguine-Faces`.

### Limits and status codes

| Status | When |
| --- | --- |
| 400 | the JSON is wrong, a field has the wrong type, or two lengths do not agree |
| 404 | there is no such address |
| 408 | the request took more than 15 seconds to arrive |
| 413 | the body is larger than 16 MiB |
| 422 | the script has a mistake, breaks a rule, or takes longer than `--timeout` |
| 431 | a header line is longer than 16 KiB, or there are more than 128 lines or 64 names |
| 500 | the script brought the worker down |
| 501 | the body comes in pieces (`Transfer-Encoding`). Send a `Content-Length` |
| 503 | more than 8 requests for each worker wait, or more than 512 clients are connected |

A script on the server can have 1024 statements and reads no files from the disk.
