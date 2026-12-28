# How it is built

This page is for people who want to change the code, or who want to know why the programs behave as they do.

## Packages

All code is in `pkg/`. Each folder is one Blood package.

```mermaid
flowchart LR
  cli["cli: sanguine"] --> script
  mcp["mcp: sanguine-mcp"] --> script
  server["server: sanguine-server"] --> script
  wasm["wasm: the web library"] --> script
  cad["cad: sanguine-cad"] --> script
  print["print: sanguine-print"] --> cad
  script["script: does the work of a script"] --> lang["lang: reads a script"]
  script --> core["core: geometry, files, pictures"]
  fem["fem: sanguine-fem"] --> core
  sheet["sheet: sanguine-sheet"] --> core
```

| Folder | Package | What is in it |
| --- | --- | --- |
| `core` | `sc` | Meshes, joins and cuts, bevels, forms, scenes, checks, all file formats, pictures, drawings |
| `lang` | `sc.lang` | The two dialects: reading, checking, errors, help, grammar. It knows no geometry |
| `script` | `sc.script` | Carries out what a script says on a scene |
| `cli`, `mcp`, `server`, `cad`, `print`, `fem`, `sheet` | `sc.cli` and so on | One program each |
| `wasm` | `sc.wasm` | The engine for JavaScript |
| `stdio` | `sc.stdio` | What the servers share: messages, limits, the log, the second process |
| `heap` | `sc.heap` | How the native programs get memory from the system |
| `fuzz` | `fuzz` | Random scripts, to find what breaks |

No package but `core` knows how a mesh is stored, and no package but `lang` knows the language. So all programs give the same shapes and the same messages.

## From a script to a scene

1. **Read.** `sc.lang` turns the text into tokens, a tree and then steps. It knows every operation from one table (`pkg/lang/rows_*.blood`). A row has the names, the arguments with their types, defaults and ranges, and one line of help. The checks, the messages, the help and the grammar all come from this table.
2. **Do.** For each step the language asks a service called `Host`. In the programs this is `sc.script.Stage`, which holds a scene and calls the geometry in `core`. Errors get the line number and the name of the operation on the way back.
3. **Check.** Each new part is checked: closed skin, no edge with more than two faces, faces that look outwards, some volume, no skin that goes through itself. With `--strict` a part that fails stops the script.
4. **Keep or drop.** One script is one edit. When a step fails, the scene goes back to what it was. When all steps work, the report says what changed.

A scene keeps each mesh once and never changes it. What is shown now, each undo step and each checkpoint are small tables that name meshes by number. Going back costs a table, not a copy of the meshes.

When a script fails, the language also looks for a line that would work, tries it on a copy of the scene, and puts it into the message.

## Meshes

A mesh is a list of points and a list of faces with any number of corners. Each face may have a material, tags such as `top` or `hole`, and the exact surface it belongs to: a plane, cylinder, cone, ball or ring. Joins and cuts carry all this along. That is how `mat(faces=top)` still works after ten cuts, and how a drilled hole becomes a true cylinder in a STEP file.

### Joins and cuts

`add`, `cut` and `intersect` work in four steps (`pkg/core/bool/`):

1. Find the faces of both solids that come near each other, and split them into flat patches over shared points.
2. Find all places where points, edges and patches meet. Points closer than a small distance, the reach, count as one. Cut the patches along these lines.
3. Find out for each piece how deep it lies in the other solid, and keep the pieces that bound the result.
4. Put pieces of one patch together again.

Rounding can make the pieces disagree. Then the same work is done with another reach. Only when no reach gives a sound answer is the tool moved a little. The report says so, and `--strict` refuses the result.

Only faces near the tool are cut anew. So a part with many holes does not get much slower to work on: in a plate, one hole after the other, the first took about 1 ms here and the hundredth about 2.5 ms.

## Forms

A form (`pkg/core/solid/`) is a recipe: simple shapes and how they join. For any point in space it can say how far the skin is, which way is out, and which simple shape is the nearest. A fillet is part of the recipe. It is not a row of small faces.

`mesh()` draws a form:

1. Cut the space around the shape into cubes, and split those cubes again that the skin goes through, down to `smallest`. Cubes in which the skin is flat enough stay large.
2. Put one corner into each cube that the skin crosses, on the skin itself. Where two smooth surfaces meet in an edge, put the corner on the edge, so edges stay sharp.
3. Connect the corners of neighbouring cubes.
4. Take away triangles that are not needed for `tol`, and mend places where thin walls or sharp tips made the skin cross itself.

The mesh remembers two things. Each corner knows the true direction of the surface, so a coarse mesh still looks smooth. Each triangle knows the exact surface it came from, for STEP.

The number of triangles grows with the square of size divided by `smallest`. [Exact parts](../how-to/exact-cad.md) and [organic shapes](../how-to/organic-shapes.md) say how to choose.

## STEP files

A STEP file holds exact surfaces with exact edges. The writer (`pkg/core/step/`) makes them from a mesh and its surface names:

1. Collect neighbouring faces with the same surface into one patch.
2. Follow the border between two patches, and find the exact curve on which their surfaces meet: a line, a circle, an ellipse, or a spline through points that lie on both.
3. Join the curves to closed loops, and the loops to faces. Fillets that roll along a curve become spline surfaces.
4. Write each closed skin as a solid, with its hollows.

Where the exact way does not work, only that place is written as flat faces. The solid stays closed. This happens for soft joints, eggs, bumps and loaded meshes, which have no such surfaces, and at some corners where several fillets meet. `sanguine-cad inspect-step` counts the faces of each kind.

`sanguine-cad` has the reader for STEP files.

## Pictures

There are two ways to make a picture, and both run on the processor.

- `pkg/core/render` draws previews and SVG drawings: quick, with edges, a ruler or a cut.
- `pkg/core/trace` makes photos. It follows light from the camera through the scene, many paths for each pixel. Glass, metal, wax and soft shadows come from that. More paths mean less grain and more time. At the end `clean.blood` takes out the grain that is left: each pixel becomes a mean of the ones around it that look the same but for their grain.

## Bones and games

`rig.blood` holds what a script says: bones, what follows them, poses, movements. `rig_pose.blood` works out where the bones go. Hands and feet that must be somewhere bend the limb above them, and a thing that is held turns the hand.

**Which skin follows which bone.** Each place on the skin takes warmth from the bone it can see through the inside of the body, and the warmth spreads along the skin. Thick limbs reach farther, so a belly follows the spine and not the arm beside it. A place follows up to four bones, as game engines want it, and what a fifth would have is taken from all, so that nothing jumps. Long triangles round a joint are split first.

**What is wrong in a pose.** `rig_checks.blood` compares each pose with the model at rest: skin that is pulled, folds or crumples, parts that go into each other or come apart, joints past what a body can do, feet off the ground.

**The light version.** `game.blood` drops what nobody can see in any pose, then takes away edges, the cheapest first, over all parts at once. Joints keep enough triangles to bend. `game_bake.blood` then looks up from each point of the light mesh to the full one and writes colour, bumps, shadow, roughness and metal into one set of textures.

## Programs

- `sanguine` runs a script in its own process and ends.
- `sanguine-mcp` keeps the scene in a second process. The first one talks to the client, so it can answer and stop a script while that script runs. When the second process dies, the first starts it again and repeats the calls that made the scene.
- `sanguine-server` has one task that talks to all clients, and one process for each worker. A slow client or a crash does not hold up the others.
- The web library is the same engine as WebAssembly. JavaScript in `lib/` hands texts and bytes back and forth.

## Where it comes from

This is a rewrite of [Sculta](https://github.com/wrong-nebula/sculta) by wrong-nebula, which is written in Rust. Language, options and file formats are kept, so scripts go on working. Programs, settings and the names in exported files have the new name: `sculta-mcp` is `sanguine-mcp`, and `SCULTA_MAX_FACES` is `SANGUINE_MAX_FACES`. Files ending in `.sculta` and GLB files that Sculta wrote are still read.

The geometry inside is new. Forms, `mesh()`, `paint()`, `camera()` and photos exist only here. The JavaScript in `lib/` is Sculta's with small changes, and more than 1,000 of the tests check what Sculta's own tests check.
