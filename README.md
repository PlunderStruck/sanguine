[![BloodPkg](https://bloodpkg.org/badge/plunderstruck/sanguine.svg)](https://bloodpkg.org/pkg/plunderstruck/sanguine/)

<p align="center">
  <img src="assets/sanguine.webp" alt="Sanguine: a red-eyed tree frog sitting on a planetary gearbox. The left edge is a red chalk drawing on torn paper, the rest is a photo" width="100%">
</p>

<p align="center">
  <b>Sanguine turns a few lines of text into a solid 3D model.</b><br>
  Machine parts that are right to the micrometre. Frogs that look alive. One small program, no GPU, no window.
</p>

<p align="center">
  <a href="#gallery">See it</a> ·
  <a href="#give-it-to-your-agent">Give it to your agent</a> ·
  <a href="#what-is-new-here">What is new</a> ·
  <a href="docs/README.md">Docs</a>
</p>

---

Sanguine is a complete rewrite of [**Sculta**](https://github.com/wrong-nebula/sculta), a Rust modeling engine made for AI agents, in the [**Blood**](https://github.com/anomalyco/blood) language. It does what Sculta does: the same scripts, the same 20 file formats, the same command line, MCP server, HTTP server and web library. On top of that it has a second kind of shape, called a form, that holds true rounds and fillets and can also melt together like living things.

If you know Sculta, you know this too. Every command and option is the same under the new name: `sculta eval` is `sanguine eval`. Your `.sculta` files open as they are.

## Ten lines of steel, seventeen lines of strawberry

<table>
<tr>
<td width="50%"><img src="examples/hub.png" alt="A hub of red anodised metal with six bolt holes and a keyway"></td>
<td width="50%"><img src="examples/strawberry.png" alt="A strawberry with seeds and leaves"></td>
</tr>
<tr>
<td valign="top">

```python
units("mm")
_bolts = form_rod(4.5, 40, at=(32,0,0)) | radial(6)
hub = form_rod(42, 10, top=1, bottom=1, z0=0) \
    | add(form_rod(20, 34, top=1.5, z0=0), round=6) \
    | cut(form_rod(12, 80), chamfer=1) \
    | cut(_bolts, chamfer=0.6) \
    | cut(form_box(6, 28, 80)) \
    | mat("red anodised", (0.62,0.03,0.04),
          metallic=1, roughness=0.28) \
    | mesh(tol=0.01)
```

`round=6` is a real 6 mm fillet. In the STEP file it is a torus, not a strip of flat facets.

</td>
<td valign="top">

```python
_flesh = form_limb((0,0,4), (0,0,-10), 11, 4.5) \
    | cut(form_egg(5, 5, 2.4, at=(0,0,15.4)), soft=3)
...
berry = lay(_flesh | cut([form_ball(0.85, at=p)
    for p in _spots], soft=1)) \
    | mat("berry", (0.66,0.015,0.02),
          roughness=0.2, soak=0.4) \
    | mesh(tol=0.02, smallest=0.25)
```

`soft=1` melts each pit into the skin, and `soak` lets light into the flesh. The whole script is in [examples/strawberry.sang](examples/strawberry.sang).

</td>
</tr>
</table>

```sh
sanguine eval --scene --out hub.step examples/hub.sang
sanguine render --scene --mode photo --view camera --out berry.png examples/strawberry.sang
```

## To the published millimetre

<p align="center">
  <a href="examples/macbook.sang"><img src="assets/macbook.jpg" alt="An open 14-inch MacBook Pro in space black with a colourful wallpaper" width="100%"></a>
</p>

This MacBook Pro is a script too. It is 312.6 × 221.2 × 15.5 mm, as Apple publishes, with a 302.4 × 196.4 mm screen, 78 keys, and openings that fit the plugs that go in them. The tests measure all of that. Exported to STEP it opens in other CAD programs as solids with real planes, cylinders and fillets.

## Gallery

Every picture on this page came out of Sanguine itself, on a processor. Nothing was modeled by hand, and nothing was retouched. Each model is one readable script in [examples/](examples/), and a click on a picture opens it.

### Things that grow

<table>
<tr>
<td width="33%"><a href="examples/octopus.sang"><img src="examples/octopus.png" alt="A red octopus resting on the ground, its arms curled at the tips"></a><br><b>Octopus.</b> Eight arms that curl by one rule, and 464 cupped suckers.</td>
<td width="33%"><a href="examples/sea_turtle.sang"><img src="examples/sea_turtle.png" alt="A sea turtle with a glossy brown and orange shell and spotted flippers"></a><br><b>Sea turtle.</b> A domed shell with all its scutes, and scales painted one by one.</td>
<td width="33%"><a href="examples/chameleon.sang"><img src="examples/chameleon.png" alt="A green, blue and red chameleon on a branch"></a><br><b>Chameleon.</b> Turret eyes, pincer feet that hold the wood, a spiral tail.</td>
</tr>
<tr>
<td width="33%"><a href="examples/shark.sang"><img src="examples/shark.png" alt="A great white shark on a museum stand"></a><br><b>Great white.</b> One long cord for the body, and 62 teeth.</td>
<td width="33%"><a href="examples/stag_beetle.sang"><img src="examples/stag_beetle.png" alt="A stag beetle with red-brown jaws"></a><br><b>Stag beetle.</b> Branched jaws, split wing cases, elbowed feelers.</td>
<td width="33%"><a href="examples/snail.sang"><img src="examples/snail.png" alt="A snail on a leaf"></a><br><b>Snail.</b> A shell on a logarithmic spiral, and veins laid on a leaf.</td>
</tr>
</table>

The frog on the banner is [examples/frog.sang](examples/frog.sang).

### Things that turn

<table>
<tr>
<td width="33%"><a href="examples/jet_engine.sang"><img src="examples/jet_engine.png" alt="A model of a jet engine with a quarter cut away"></a><br><b>Jet engine.</b> A turbofan at 1:9 with a quarter cut away: fan, compressor, burner, turbine, shafts.</td>
<td width="33%"><a href="examples/radial_engine.sang"><img src="examples/radial_engine.png" alt="A seven-cylinder radial aircraft engine on a stand"></a><br><b>Radial engine.</b> Seven finned cylinders and a splined propeller shaft.</td>
<td width="33%"><a href="examples/robot_arm.sang"><img src="examples/robot_arm.png" alt="An industrial robot arm lifting a brass plug"></a><br><b>Robot arm.</b> Six axes, 800 mm of reach, and a gripper with a threaded plug.</td>
</tr>
<tr>
<td width="33%"><a href="examples/quadcopter.sang"><img src="examples/quadcopter.png" alt="A folding camera drone"></a><br><b>Camera drone.</b> 350 mm between the motors, and a gimbal with three axes.</td>
<td width="33%"><a href="examples/planetary_gears.sang"><img src="examples/planetary_gears.png" alt="Planetary gears"></a><br><b>Planetary gears.</b> True involute teeth with 0.1 mm of play.</td>
<td width="33%"><a href="examples/bearing_block.sang"><img src="examples/bearing_block.png" alt="A bearing block"></a><br><b>Bearing block.</b> Cast fillets, counterbores and a 6206 ball bearing.</td>
</tr>
</table>

### Things for a game, or a 3D printer

<table>
<tr>
<td width="33%"><a href="examples/dragon.sang"><img src="examples/dragon.png" alt="A sitting dragon with half-folded wings"></a><br><b>Dragon.</b> Horns, belly plates, a comb of spines, and half-folded wings.</td>
<td width="33%"><a href="examples/sword.sang"><img src="examples/sword.png" alt="A longsword with glowing runes, leaning on a mossy stone"></a><br><b>Rune sword.</b> A diamond blade, glowing runes, and a cut gem in the pommel.</td>
<td width="33%"><a href="examples/battle_axe.sang"><img src="examples/battle_axe.png" alt="A double-bitted battle axe stuck in a chopping block"></a><br><b>Battle axe.</b> Bright edges, silver inlays and a carved shaft.</td>
</tr>
<tr>
<td width="33%"><a href="examples/blaster.sang"><img src="examples/blaster.png" alt="A ray pistol with glowing coils on a stand"></a><br><b>Blaster.</b> Glowing coils in a steel cage, vents, cables and a rubber grip.</td>
<td width="33%"><a href="examples/potion.sang"><img src="examples/potion.png" alt="A potion bottle with a glowing green liquid"></a><br><b>Potion.</b> Thick glass, bubbles, a cork under sealing wax, and claw feet.</td>
<td width="33%"><a href="examples/screw_jar.sang"><img src="examples/screw_jar.png" alt="A jar with a screw lid"></a><br><b>Screw jar.</b> A thread with room to turn, ready for a 3D printer.</td>
</tr>
</table>

Save any of them as GLB for a game engine, 3MF for a printer or STEP for a CAD program:

```sh
sanguine eval --scene --out dragon.glb examples/dragon.sang
```

## What is new here

**Exact shapes.** A form is a recipe and not a pile of triangles. It stays exact until you ask for a mesh, as fine as you like.

- Fillets, chamfers and soft joints wherever two shapes meet: `round=`, `chamfer=`, `soft=`.
- Boxes, rods, rings, lathes, slabs from any outline, letters, limbs, eggs, and cords that can lie on another shape for veins and seams.
- `distance`, `touch` and `gap` measure the true shape, with no triangles in between.

**STEP that stays CAD.** Planes, cylinders, cones, rings and rolling-ball fillets are written as what they are. Files are checked with OpenCASCADE, the kernel inside FreeCAD.

**Copies of real things.** Name a few places in a photo, and `look` finds the camera that took it, lays the model over the photo and flags every stretch of the outline that is off, with the correction to make. A numbered grid helps to read places, and a roughly drawn line moves onto the edge in the photo. `beam` cuts lamps and windows by the pixels of the photo.

**Photos without a GPU.** `--mode photo` follows light through the scene: soft shadows, metal, gloss, and skin and wax that let light in. The grain that this leaves is taken out at the end.

**Characters that move.** Bones, poses and movements are lines of the script. The skin follows by itself, and `look` says what is wrong in a pose: a wrist bent too far, a foot in the ground, a coat that tears. `--game` turns the model into one light mesh with all fine detail in its textures, as a GLB file for game engines. Tested in Godot.

**Paint by shape.** `paint(form, color)` colours a mesh by any other form, with a clean or a soft edge.

**Fewer surprises.** Rewriting it all turned up faults in the original, and none were copied on purpose.

## What came along

Everything Sculta is loved for. Scripts end in `.sang` here:

| | |
|---|---|
| **Language** | A short pipe language with units, functions, loops, assertions, undo and named checkpoints, plus the compact dialect |
| **Modeling** | Booleans, bevels, shells, lofts, sweeps, threads, gears, subdivision, remeshing, bending, soft joints, UVs, baked colour |
| **Files in and out** | GLB, glTF, USDA, USDZ, X3D, VRML, 3MF, STL, OBJ, PLY, OFF, AMF, FBX, COLLADA, VOX, STEP, DXF, SVG |
| **Drawings** | Dimensioned three-view sheets as SVG and PDF, shaded, wire and section previews |
| **`sanguine-cad`** | Reads STEP, probes distances, checks a part for milling and turning, ISO 286 fits, screw sizes, scripts with parameters |
| **`sanguine-print`** | Checks a part for 20 printers and their materials, finds the best way to lay it down, writes 3MF |
| **`sanguine-sheet`, `sanguine-fem`** | Sheet metal that folds and unfolds, and how far a part bends under a load |
| **For programs** | An MCP server, an HTTP server, and a WebAssembly library for browsers and Node |

## Give it to your agent

```sh
curl -fsSL https://raw.githubusercontent.com/PlunderStruck/sanguine/HEAD/install.sh | sh
```

That is all. It works on Linux, in WSL, and on Macs with an Apple chip. It loads the programs, connects Claude Code, Claude Desktop, Codex, Cursor, Copilot, Gemini CLI or opencode, whichever you have, gives them a [skill](skills/sanguine/SKILL.md), and makes a small model as a test. Then start your agent anew and say what you want.

The agent works like someone who looks at what they make. After each change it is told what moved, how far and where, which flaws are new or solved, and sees a small picture of that place before and after. It can zoom in, point at a spot, correct it and compare. [More about that](docs/how-to/connect-ai-agents.md).

### Build it yourself

You need [Blood](https://github.com/anomalyco/blood) 0.0.23 and a C linker.

```sh
git clone https://github.com/PlunderStruck/sanguine
cd sanguine
tools/build_all.sh
dist/sanguine setup         # connects your agents
```

That puts seven programs and the web library into `dist/`. To build just the main one, run `tools/build_all.sh sanguine`.

## How it is tested

Blood has property tests and a fuzzer built in, and this was a good excuse to use both.

| | |
|---|---|
| **Tests** | 2,238, and all of them pass. 472 checks in there state a rule and try it on hundreds or thousands of random shapes |
| **Sculta's own tests** | More than 1,000 of its 1,122 are rewritten here and pass. The others test Rust itself or something we left out. Its end-to-end suite passed too, 206 of 206, before our commands got their own name |
| **Side by side** | Thousands of scripts, command lines and server calls went through both versions. Every difference was looked at and written down |
| **STEP** | In the last round, 466 random parts were opened in OpenCASCADE. All were closed solids with the right volume, and every face was where it belongs |
| **Other formats** | Read back by programs we did not write: Blender, MeshLab, Assimp, three.js, PrusaSlicer, lib3mf, OpenUSD, the Khronos glTF validator and more. The last round took 32,000 files |
| **Fuzzing** | 8.75 million inputs over 49 entry points, 264,000 damaged files, 1.6 million wild calls. What crashed is fixed and has a test |

That does not prove there is nothing left to find. If you find something, open an issue with the script. [CONTRIBUTING.md](CONTRIBUTING.md) says how to run the tests.

## Speed

The rewrite did not cost speed. Of 50 jobs, 45 are faster than in the Rust version, 4 take as long, and 1 is slower. Most of the gain comes from better methods, not from the language.

| | Sanguine | Sculta in Rust | |
|---|---|---|---|
| A gear with 200 teeth | 0.571 ms | 5.2 ms | **9.1×** |
| Melt two shapes together | 32 ms | 174 ms | **5.4×** |
| Join two balls of 147,000 triangles | 58.1 ms | 212 ms | **3.6×** |
| Write a 3MF of a million triangles | 51 ms | 164 ms | **3.2×** |
| Read an OBJ of a million triangles | 53.7 ms | 164 ms | **3.1×** |
| A thread with 300 turns | 11.3 ms | 28.6 ms | **2.5×** |
| A flange with 72 holes | 16.5 ms | 36.3 ms | **2.2×** |
| Draw a picture, 1024 pixels wide | 3.74 ms | 7.89 ms | **2.1×** |
| Hollow a bevelled box | 0.374 ms | 0.398 ms | **1.1×** |
| Mill slots and bores | 5.51 ms | 5.5 ms | same |
| Write a scene as STEP | 0.987 ms | 0.992 ms | same |
| Bevel a gear | 5.88 ms | 5.87 ms | same |
| Run a script of one box | 0.0042 ms | 0.0017 ms | 0.40× |

Both ran on the same four cores of a Ryzen 9 7900, and this is the best of many runs. Starting the program for a small script takes 1.4 ms, against 1.0 ms. A photo from the gallery took 9 to 35 seconds on all 12 cores.

## Known limits

- On an exact form, a fillet or bevel too large for its place is refused, and the message says where. On a mesh, `bevel()` gets narrower there. Fillets that run over other fillets can take minutes.
- Two walls or holes that touch along one line, with no thickness between them, may be refused too.
- Eggs, soft joints and bumps have no exact CAD surface, so STEP files hold them as facets. The rest of such a part stays exact with `mesh(exact=true)`.
- About one in 200 of our random parts comes out in STEP as facets all over. Such a file is closed and right, but not exact.
- A very thin, wide form takes many triangles. Use `extrude2d()` for flat sheets.
- Details smaller than `smallest` can be missed when a form is meshed. With `exact=false`, sharp edges can get tiny notches. In one of about 1,500 random parts, a spot on the surface was 0.4 mm off even with `exact=true`.
- Rounded joints between many cords, and thin fins on a form, are right but slow. `soft=` instead of `round=` is much faster.
- There is no npm package and there are no ready-made binaries yet. Sculta's Python package, Node.js programs and Blender bridge were not carried over.
- It has been built and tested on 64-bit Linux only.

## Credit and licence

Sculta was designed and written by [wrong-nebula](https://github.com/wrong-nebula) and its contributors. The language, the tools and most of the ideas here are theirs. The program is written anew in Blood. The JavaScript in `lib/` is Sculta's with small changes, and the documents and many tests started from theirs. If you want the original, with npm packages, installers and a community, go to [wrong-nebula/sculta](https://github.com/wrong-nebula/sculta).

Sanguine is free software under the same licence, [GPL-3.0-or-later](LICENSE). The built-in font is [Inter](https://rsms.me/inter/), under the [SIL Open Font License](pkg/core/inter-license.txt).
