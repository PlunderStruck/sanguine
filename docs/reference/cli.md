# Command line

`sanguine` makes, checks, draws and converts models. The [other programs](#other-programs) build on it for special work. `sanguine help COMMAND` prints the options of a command.

## Commands

| Command | What it does |
| --- | --- |
| `eval` | Runs a script, prints the report, and writes the files you ask for |
| `lint` | Runs a script and reports weak points and contacts between parts |
| `render` | Runs a script and writes a picture. Needs `--out` |
| `look` | Runs a script and draws close-ups to correct it by eye. [More](#look) |
| `solve` | Automatically optimizes script variables or 3D grid points against calibrated photos (`--photos`, `--var`) |
| `draw` | Runs a script and writes a drawing with measures as SVG. Needs `--out` |
| `inspect` | Reports on a mesh file: closed or not, size, planes, bores, walls |
| `convert` | Changes a file into other formats |
| `spec` | Prints the language description |
| `ledger` | Adds up what the calls in a log of `sanguine-mcp` cost |
| `setup` | Connects the [agents](../how-to/connect-ai-agents.md) on this computer to `sanguine-mcp` and gives them the skill. `--dry-run` only says what it would do, `--remove` takes it back |
| `doctor` | Checks the surroundings: version, Node.js, `SANGUINE_MCP_ROOT` |
| `version`, `help` | Print the version and the help |

The script is a file, or standard input when you give no file or `-`. Its name ends in `.sang`. Files of Sculta that end in `.sculta` work too. Put `--` before a file whose name starts with a dash.

## Options for scripts

These work with `eval`, `lint`, `render` and `draw`.

| Option | Without it | Meaning |
| --- | --- | --- |
| `--out`, `-o FILE` | nothing is written | File to write. The ending chooses the format. `eval` and `lint` take several, with commas or by repeating the option |
| `--render FILE` | no picture | Also write a PNG or JPG |
| `--draw FILE` | no drawing | Also write an SVG drawing |
| `--scene` | only the part that changed last | Write or draw all named parts together |
| `--unit`, `-u UNIT` | `m` | `m`, `cm`, `mm`, `um`, `in` or `ft`. `units()` in the script wins |
| `--strict`, `--no-strict`, `--draft` | strict | Refuse parts that are not closed solids (`--draft` keeps faults with warnings for sculpting) |
| `--fault-out FILE` | none | Write a 2-panel magenta overview + close-up PNG if strict rollback occurs |
| `--dialect`, `-d NAME` | `pipe` | `pipe` or `compact`, see [dialects](language-and-formats.md#dialects) |
| `--chord-tol LEN` | fixed numbers of corners | Furthest distance between a circle and its corners |
| `--json` | text | Print the report as JSON |
| `--brief` | the whole report | Only parts that are new, changed or faulty, and the warnings |
| `--critique` | off | Add the warnings of `lint` to the report |
| `--profile NAME` | `general` | Limits for the warnings: `general`, `mechanical`, `print` or `visual` |
| `--raw-box` | off | Also mention a scene that is one plain box |
| `--contact-tolerance LEN` | from the size of the parts | Gap that counts as nearly touching |
| `--report-disjoint` | off | Also list pairs that do not touch |
| `--pivot WHERE` | `origin` | Origin of the parts in a GLB file: `origin`, `center` or `base` |
| `--smooth DEG` | 35 | Edges flatter than this look round. 0 shows all edges |
| `--game` | off | Write the light version that `game()` in the script describes, as `.glb` with bones and movements, and `NAME_lod1.glb` and so on for far away |
| `--callouts` | off | Write bores and hole circles into the drawing |
| `--fit SPEC` | none | Write a fit next to a bore, as `H7` or `20=H7`. Can be repeated |
| `--no-fs` | files may be read | Scripts read nothing from the disk |
| `--fs-root DIR`, `--allow-import-dir DIR` | everywhere | Scripts read only from this folder |
| `--max-faces N` | 200000 | Most faces of a part and of a loaded file |
| `--max-import-bytes N` | 33554432 | Largest file to load |

## Options for pictures

| Option | Without it | Meaning |
| --- | --- | --- |
| `--view VIEW` | `quad` | `quad` (four pictures in one), `front`, `back`, `right`, `left`, `top`, `iso`, or `camera:NAME` for a `camera()` of the script. `camera` alone is the last one |
| `--size PX` or `WxH` | 512 | Size in pixels, such as `800` or `1200x800`. Each side from 128 to 2048. One number is the width: the picture is square, or has the shape that a `camera()` of the script gives with its `size=` |
| `--mode MODE` | `shaded` | See below |
| `--paths N` | 64 | Only for photos: paths of light for each pixel. The grain that is left is taken out at the end. With more paths, fine detail in dark and glossy places gets truer |
| `--light LIGHT` | `studio` | Only for photos. `studio` is bright and even, with lamps that stand round the whole model. `portrait` is soft light from beside the camera, a bright edge from behind and a dark background. It goes where the camera goes, so it suits people, animals and close-ups. `overcast` is a soft sky without lamps. Glass and other shiny things show no white patches in it. `showroom` is a dark room with wide soft light from above and from behind the camera, and a polished floor. Paint keeps its colour in it, and the outline of a car stands out. `hall` is a dark hall with rows of long lamps under its ceiling and a pale, polished floor. Paint, lacquer and metal mirror the lamps as sharp lines and look glossy in it |
| `--floor N` | from the light | Only for photos: how bright the floor is, from 0 for black to 1 for white |
| `--soft N` | `1` | Only for photos: lamps that many times as wide, from 1 to 20, for the same light in all. Paint and glass mirror them wider and paler, and shadows get softer. `overcast` and `showroom` have no lamps |
| `--pose POSE` | at rest | The model in a pose, or at one moment of a movement such as `walk@0.4` |
| `--aa` | off | Smoother edges in the modes other than `photo` |
| `--camera FILE` | none | Only `render`: a camera from a JSON file |
| `--beside PHOTO` | none | Only `render`: the photo next to the picture that the same camera takes of the model. Needs `--camera FILE` or `--view camera:NAME`. `--size` is the width of each of the two |
| `--crop X0,Y0,X1,Y1` | the whole photo | Goes with `--beside`: only this box, in pixels of the photo. Repeat it for more boxes, one below the other |
| `--turntable N` | none | Only `render`: N pictures around the model, into the folder `--out` |

| Mode | Shows |
| --- | --- |
| `shaded` | the model with its colours and edges |
| `section` | the model cut open in the middle |
| `wire` | the mesh |
| `scale` | a view without perspective, with a ruler |
| `photo` | the model as in a photo studio, with real light, glass and metal |
| `stripes` | the skin under striped light, as car makers check a body. On an even surface the stripes run in long calm lines. They bend, pinch or close to rings at every dent, also at dents too small to see in the other pictures. Takes no longer than `shaded` |

A camera file:

```bash
cat > post.sang <<'END'
post = cyl(0.4, 2, z0=0) | mat("steel", color=(0.7, 0.72, 0.76), metallic=0.8)
END
echo '{"eye":[3,-4,2], "target":[0,0,1], "up":[0,0,1], "width":320, "height":240, "fov_y_degrees":40}' > frame.json
sanguine render --camera frame.json --out frame.png post.sang
sanguine render --turntable 4 --size 128 --out turn post.sang > /dev/null
ls turn
```

```text output
OK [0.28ms] parts=1
- post: V=64 F=34 WT=ok NM=0 B=0 g=0 vol=0.999 bbox=[-0.40,-0.40,0.00]..[0.40,0.40,2.00] size=[0.80,0.80,2.00]
  tags: bottom(1) side(32) top(1)
diff: +post (vol=0.999)
frame_0000.png
frame_0001.png
frame_0002.png
frame_0003.png
```

Give either `fov_y_degrees` or `ortho_height`, which is the height of the picture in units of the model, without perspective. `width` and `height` can be up to 2048.

## `look`

`sanguine look [OPTIONS] SCRIPT -o PICTURE` draws plain clay with pixel numbers along the edge. Its first line repeats the options for exactly the same view.

| Option | Meaning |
| --- | --- |
| `--from SIDE` | `front`, `right`, `back`, `left`, `top`, `bottom`, `iso`, `TURN,TILT` in degrees, or the name of a `camera()`. Up to six views. Four stand two by two |
| `--zoom X0,Y0,X1,Y1` | A close-up of this box of the picture that the same options draw without `--zoom` |
| `--at X,Y,Z`, `--span LEN` | The middle of the picture, and how much it shows |
| `--pick X,Y` | Which part is at this pixel, where, and the way its skin looks. May be given more than once |
| `--before OLD.sang` | Three rows: before, after, and what moved, red out and blue in |
| `--photo FILE` | A PNG or JPEG of the real thing: the photo, the model seen the same way, and both in one with the model's edges in red. Takes one `--from`. Without a script it shows the photo alone and larger, also with `--zoom`, `--grid`, `--line` and `--snap`, to judge it and to draw its edges first. All pixels, also those of `--zoom` and `--pick`, are then pixels of the photo |
| `--match PX,PY,X,Y,Z` | The same place in the photo and on the model. Two or more lay the model flat over the photo. With six or more, near and far ones, the camera of a photo with perspective is found: where it stood, how it was held, and its lens. The photo must not be cropped then. The answer says how far off each place is, and the `by=` that moves it there. It also says when the photo was taken from another side than you gave, and which place to look at again when all others fit without it. When the places hardly tell the lens, the answer says so. With `--camera FILE` they only check that camera. One of `X`, `Y`, `Z` may be `?` when it is not known, such as how far along a tyre touches the ground. Such a place counts half, and the answer tells the number |
| `--fov DEG` | With `--match`: what the photo shows from top to bottom, when its lens is known. Four places are then enough, and the camera is more certain. For a lens of F mm on full frame, or its equivalent, a level photo that nobody cropped shows 2 atan(12 / F) |
| `--line 'PX,PY PX,PY ..'` | A whole curve along an edge in the photo, such as a jaw or a roof: 8 to 20 pixels in order, nearer to each other where it bends. A corner of more than 40 degrees stays sharp. The curve is drawn in green on the photo: look with `--zoom` that it lies on the edge. All of the curve is checked, not only these places. The answer says how far the model's edge is from it, and for each stretch that is off, points along the model's edge there and the `by=` that closes the gap. In the picture these stretches are magenta and have the letters of the answer. Give it once for each curve to check many in one call. An edge of the model is its outline, the border of a part, or a sharp edge of its skin |
| `--grid` | Thin lines across the photo, with their numbers in the margins, to read places for `--match` and `--line` from. With `--zoom` they are finer, down to single pixels |
| `--snap PX` | Moves each `--line` onto the edge in the photo, 1 to 60 pixels away at most, and tells the new places. It follows the clearest change of colour that runs evenly beside the line. Small values, such as 5, refine a line that is nearly right. It also names each stretch where the photo has hardly an edge |
| `--trace 'PX,PY ...'` | Magnetic lasso (Livewire): walks the strongest photo edge between 2+ rough anchors (+/-50 px outside photo bounds allowed) and prints compact waypoints. Optional `--trace-closed` and `--trace-band PX` (8..200, default 40) |
| `--epipolar CAM:PX,PY` | Projects a pixel from calibrated camera `CAM` as a cyan epipolar guide line onto `--photo` and lists top edge crossings with triangulated 3D coordinates |
| `--appearance` | Renders a path-traced photo pass and compares brightness, contrast, highlights, crushed blacks, and color tint per visible part against `--photo` (accepts `--light`, `--floor`, `--soft`, `--paths`) |
| `--line outline` | The same for the whole outline, which is found by itself when the thing stands before a plain ground |
| `--photos FILE` | Holds the model against all photos at once, from all sides, with a line of numbers for each curve and place and one picture of all. The file is JSON: `[{"photo": "side.jpg", "from": "side", "line": [[[350, 756], [371, 740]]], "match": [[704, 787, 900, -1335, 327]]}, ...]`. `photo` is looked for beside this file, `from` is a `camera()` of the script that has the size of the photo, and `line` may be `"outline"`. Run it after every change: one that helps the side view may spoil the front. A part of a line where the nearest edge of the model is a different one is left out and named, and so is a line that no edge of the model comes near. `"part": "door"` holds the lines beside it against that part alone, for parts that overlap or lie close together. A photo may come several times in the list, with lines for several parts. When another place of the camera takes away most of the misses of a photo, the answer says so and gives the `camera()` for the script.<br>`"same": {"shoulder": [2341, 1072], "crease": [[410, 220], [480, 190]]}` marks places and edges that another photo in the list shows too, under the same names. Begin an edge at the same end in every photo. The answer says where each lies in space, how far the skin of the model is from it, and the `by=` that closes the gap. With `"mirror": "x"` the marks of a photo show the other half of a thing that is the same on both sides of x = 0.<br>`"pose": "door_open"` says in which `pose()` of the script this photo shows the thing, so photos with the door open and with the door shut go into one list |
| `--lay SCALE,ROLL,X,Y[,LENS]` | Lays the model over the photo as an earlier answer did, without `--match` |
| `--camera FILE` | Lays the model over the photo with a known camera, the JSON file of `render --camera`. A `camera()` of the script that has the size of the photo needs no file: `--from NAME`. The answer to `--match` ends with this JSON when it found one, and with the same as a `camera()` line for the script |
| `--pose NAMES` | Poses, movements (four moments each) or single moments such as `walk@0.4`, one beside the other. Says what is wrong in them. With `--photo` a single one: the model stands in this pose on the photo |
| `--bones`, `--weights BONE`, `--strain` | Paints which skin follows which bone, how much of it follows this one, or where it is stretched. Goes with `--pose` |
| `--game` | The full model beside the light versions that `game()` describes, and their triangles |
| `--part NAME` | One part alone |
| `--color`, `--wire`, `--stripes` | With its own colours, with its triangles, or under striped light that shows dents |
| `--bumps [DEG]` | Finds dents, bumps and creases of a skin that should run smoothly, and says of each how deep, how wide, where and on which part. The picture shows the skin under striped light with their numbers. `DEG` is how far a place must tilt the skin to count, 0.5 when not given. With `--at` and `--span` only that area. What tilts it by more than 12 degrees is taken for a wanted shape. It looks for places up to about a tenth of a part's size: a wider hollow is a wrong shape, which `--photos` and `--line` show |
| `--hidden` | Finds the parts of which nothing shows from outside, whichever way the model is turned, and says what lies before each. The picture shows only these. Glass and see-through things hide nothing |
| `--size PX` | Width of each view |

## `convert`

`sanguine convert [OPTIONS] INPUT OUTPUT`, or `sanguine convert [OPTIONS] INPUT -o A,B,...`. [Formats](language-and-formats.md#formats) lists what can be read and written. STEP files are read by `sanguine-cad convert`, which takes the same options.

| Option | Meaning |
| --- | --- |
| `--from FMT`, `--to FMT` | Formats, when the endings do not say them |
| `--from-unit UNIT` | Unit of the input. Needed for files that do not say it |
| `--to-unit`, `--unit`, `-u UNIT` | Unit of the output |
| `--from-up`, `--to-up` | Which way is up: `auto`, `y` or `z` |
| `--max-faces N` | Most faces of the input. 2,000,000 when not given |
| `--max-import-bytes N` | Largest input. 536,870,912 when not given |
| `--merge` | Make one mesh of all parts |
| `--repair` | Join points, close holes, turn faces |
| `--ascii`, `--binary` | Kind of STL and PLY files. Binary when not given |
| `--extrude DEPTH` | Thickness for flat drawings (DXF, SVG). 1 when not given |
| `--section Z` | Write the cut at this height as a flat drawing (DXF, SVG) |
| `--voxel-res N` | Cubes along the longest side of a VOX file, 4 to 128. 32 when not given |
| `--pivot`, `--smooth`, `--size`, `--view`, `--dialect`, `--json` | As above |

## `inspect`

`sanguine inspect [--unit UNIT] [--yup|--no-yup] [--max-faces N] [--max-import-bytes N] [--json] FILE`. It never fails on a broken mesh, it reports it. It reads up to 2,000,000 faces and 536,870,912 bytes when you do not say otherwise. Sizes are in metres unless you give `--unit`.

## `spec`

`sanguine spec functions` lists every operation, one line each. `sanguine spec NAME` tells all about one, such as `sanguine spec sweep`.

`sanguine spec` prints the language on one page. `sanguine spec TOPIC` or `--topic TOPIC` prints a chapter: `patterns`, `look`, `deform`, `curves`, `forms`, `hair`, `rig`, `uv`, `remesh`, `scene`, `stdlib` or `limits`. `--dialect compact` prints the short dialect, and `--gbnf` a grammar for [language models whose output can be held to one](../how-to/connect-ai-agents.md#hold-a-local-model-to-the-grammar).

## Exit codes

| Code | Meaning |
| --- | --- |
| 0 | Everything worked |
| 1 | A mistake in the script, a file that cannot be read or written |
| 2 | An unknown option or a missing value |
| 3 | A part is not a closed solid, and `--strict` is on |

`inspect`, `spec` and `help` never give 3. `sanguine-print check` gives 3 when a check fails.

## Warnings

`sanguine lint`, `eval --critique`, the MCP tool `inspect` with `lint: true`, and `session.lint()` in JavaScript give these. MCP's `eval` adds them by itself.

| Code | When |
| --- | --- |
| `INVALID_SOLID` | The part is not a closed solid, or has almost no volume. Its other checks are left out |
| `FLOATING_SHELL` | The part has more loose pieces than its script explains |
| `DEGENERATE_FACES` | More than 0.5% of the faces are slivers |
| `THIN_WALL` | The walls are thin for the size of the part |
| `EXTREME_ASPECT` | The part is very long and thin |
| `RAW_BOX` | Only with `--raw-box`: the scene is one plain box |
| `OVERLAPPING_SHELLS` | Pieces of one part go through each other |
| `SELF_INTERSECTION` | The skin of a part goes through itself |
| `PART_INTERSECTION` | Two parts go through each other |
| `GRAZING_GAP` | Two parts nearly touch |
| `CONTACT_CHECK_INCOMPLETE` | There are more than 4096 pairs of parts to check |
| `SANGUINE_BOOLEAN_APPROXIMATE` | A cut or a join worked only after moving the tool a little |
| `SUBSURF_SEAM_WRINKLE` | `subsurf()` made a wrinkle where parts were joined. Use `crease=true` |
| `EMPTY_SCENE` | There is nothing to check |

Limits for each profile:

| Profile | Wall, as part of the diagonal | Longest side to shortest | The same for sheets | Gap, as part of the diagonal |
| --- | ---: | ---: | ---: | ---: |
| `general` | 0.5% | 45 | 200 | 0.03% |
| `mechanical` | 0.5% | 25 | 100 | 0.05% |
| `print` | 1% | 20 | 80 | 0.05% |
| `visual` | 0.3% | 80 | 300 | 0.03% |

`visual` also lets screws and other small parts sit inside larger ones.

Every run also says when a step did nothing you can see: a tool that is beside the part, a shape that is buried in another, or a hollow inside that nothing reaches. After writing a STEP file it says how many faces are flat and round.

More than four warnings of a kind come together: one line says what they are and how many, and then come the names, by the part that has most of them. What is meant does not count as a fault when the script says so: `base | intent("seated", ["foot*"])` for contacts with all parts whose names begin with `foot`. The words are `seated` for parts that go into each other, `reveal` for narrow gaps, `sheet` for thin walls, `display` for long thin parts and `pieces` for a part of many loose pieces.

A clean report does not mean that a part can be printed. Use `sanguine-print check` for overhangs and bridges.

## Environment variables

| Variable | Read by | Meaning |
| --- | --- | --- |
| `SANGUINE_MAX_FACES` | `sanguine`, `sanguine-mcp` | As `--max-faces` |
| `SANGUINE_MAX_IMPORT_BYTES` | `sanguine`, `sanguine-mcp` | As `--max-import-bytes` |
| `SANGUINE_CACHE` | `sanguine`, `sanguine-mcp` | Folder for [drawings that are kept](#drawings-that-are-kept), or `off` |
| `SANGUINE_MCP_ROOT` | the MCP servers | Folders they may use, with `:` between them |
| `SANGUINE_MCP_LOG` | the same servers | File for the log, as `--log` |
| `SANGUINE_BIND`, `SANGUINE_WORKERS`, `SANGUINE_TIMEOUT_SECS` | `sanguine-server` | As its options |
| `BLENDER_BIN`, `BLENDER_TIMEOUT_SECS` | `sanguine`, `sanguine-mcp` | Blender for `.blend` files and for writing `.fbx` |

## Drawings that are kept

`mesh()` takes most of the time of a script with forms. A drawing that took more than a quarter of a second is kept in `~/.cache/sanguine/forms`, on a Mac in `~/Library/Caches/sanguine/forms`. The next run takes it from there when nothing about the form has changed, so only what you change is drawn again. The model is the same to the last digit either way.

The folder keeps 512 MB and drops the oldest first. You may delete it at any time. `SANGUINE_CACHE=off` keeps nothing, and neither do `--no-fs` and `sanguine-server`.

## Scripts from people you do not trust

A script cannot start programs or use the network. It can read files with `load()`, `load_json()`, `load_csv()` and `font=`, and it can use much time and memory. Exporting `.blend` and `.fbx` starts Blender on your machine.

| Program | How to limit it |
| --- | --- |
| `sanguine` | `--no-fs` lets scripts read nothing. `--fs-root DIR` lets them read one folder |
| `sanguine-mcp` and the other MCP servers | `--root DIR` keeps all reading and writing in one folder. Without it they use every file that you may use |
| `sanguine-server` | Scripts read no files. `--timeout` ends long requests. There is no login and no encryption, so [put a proxy in front](../how-to/deploy-http-server.md#put-it-on-a-network) |

None of the programs limits its memory by itself. Use a container or the limits of your system when strangers can send scripts.

## Other programs

### `sanguine-cad`

Reads STEP files and answers questions of a workshop.

```bash
cat > plate.sang <<'END'
units("mm")
width = 60  # [40..100, step=5] mm: Width of the plate
plate = box(width, 30, 8, z0=0) | cut(cyl(3, 20), at=[(-20, 0, 0), (20, 0, 0)])
END
sanguine eval --out plate.step plate.sang > /dev/null
sanguine-cad inspect-step plate.step
sanguine-cad convert plate.step -o plate.glb,plate.3mf
sanguine-cad params plate.sang --set width=80 --out wide.step
sanguine-cad probe plate.sang --point 20,3,4
sanguine-cad fit 20 H7 g6
sanguine-cad hardware M4
```

```text output
STEP AUTOMOTIVE_DESIGN { 1 0 10303 214 1 1 1 1 }  unit=mm  entities=210  solids=1  assembly_links=0  colors=0
  - plate (faces=8): Cylinder=2, Plane=6
OK step -> glb (mm -> mm) parts=1 V=104 F=208 WT=ok size=[60.00,30.00,8.00] -> plate.glb (8176 B)
OK step -> 3mf (mm -> mm) parts=1 V=104 F=208 WT=ok size=[60.00,30.00,8.00] -> plate.3mf (13943 B)
Evaluated 1 part(s) with 1 override(s)
  width : 60 -> 80 (+20.000)
Wrote wide.step (8932 bytes)
part=plate face=183 dist=0.0000 pt=(20.000,3.000,4.000) surface=Cylinder bore O6.000
ISO 286 H7/g6 (20.000 mm): Clearance
  Hole  H7: +0.0 .. +21.0 um (20.0000 .. 20.0210 mm)
  Shaft g6: -20.0 .. -7.0 um (19.9800 .. 19.9930 mm)
  Clearance: min +7.0 um .. max +41.0 um
M4 (pitch 0.70 mm): tap=3.30 mm, clearance(close/norm/loose)=4.3/4.5/4.8 mm, SHCS cbore=O7.6x4.3 mm, hex nut AF=7.0x3.2 mm
```

| Command | What it does |
| --- | --- |
| `inspect-step FILE` | Lists the solids and the kinds of their faces |
| `import-step FILE [--out FILE]` | Reads a STEP file and checks it. `--no-strict` keeps open parts |
| `convert INPUT OUTPUT` | As `sanguine convert`, and reads STEP |
| `cnc-check FILE` | Checks whether a mill can make the part. `--machine 3axis\|5axis\|lathe`, `--material alu6061\|steel304\|brass360\|delrin`, `--min-endmill-r MM`, `--scale N` |
| `fit SIZE HOLE SHAFT` | Limits of an ISO 286 fit, sizes in mm |
| `hardware [M2..M12]` | Holes for metric screws |
| `params SCRIPT [--set NAME=VALUE]...` | Lists and changes the numbers at the top of a script. A comment such as `# [40..100, step=5] mm: text` gives the limits. `--no-bounds` ignores them |
| `probe FILE --point X,Y,Z ...` | Which face is nearest to each point. Give `--point` once for each |
| `--mcp` | Starts an [MCP server](apis.md#other-servers) |

Most take `--json`.

### `sanguine-print`

Checks parts for 3D printing. This shelf sticks out too far:

```bash
cat > shelf.sang <<'END'
units("mm")
shelf = box(20, 20, 40, z0=0) | add(box(40, 20, 4, at=(20, 0, 38)))
END
sanguine-print check shelf.sang || echo "exit code $?"
sanguine-print orient shelf.sang --out turned.stl | head -n 1
sanguine-print export shelf.sang --out shelf.3mf --orient > /dev/null
```

```text output
FAIL printer=bambu_p1s material=PLA placement=auto size=50.0x20.0x40.0mm vol=18.40cm3 mass=8.0g time=11.9min swaps=0 purge=0.00g
  check bed_adhesion: pass
  check bridges: fail
  check build_volume: pass
  check clearance: pass
  check floating_islands: pass
  check material_and_swaps: pass
  check overhangs: pass
  check wall_thickness: pass
  check watertight: pass
  [Critical] bridges: unsupported downward ceiling / cantilever at z=36.00 mm (area 600.00 mm^2) requires supports
exit code 3
ORIENT printer=bambu_p1s material=PLA rotated=true source=canon_neg_y score=-36.000 rot_deg=[90.0,0.0,0.0] overhang_mm2=0.00 bed_mm2=920.00 printable=true
```

| Command | What it does |
| --- | --- |
| `check FILE` | Nine checks for a printer and a material. Exit code 3 when one fails |
| `orient FILE [--out FILE]` | Finds the side to lie on |
| `export FILE --out FILE` | Writes the part in millimetres, as 3MF with colours, a picture and settings for slicers, or as STEP, STL, OBJ or GLB |
| `fit --shaft MM --clearance MM --orientation vertical\|horizontal\|angled` | Size of a printed hole for a shaft |
| `profiles [--tech fdm\|sla\|msla\|sls]` | Lists printers and materials |
| `--mcp` | Starts an [MCP server](apis.md#other-servers) |

`--printer`, `--material`, `--layer-height`, `--nozzle`, `--unit`, `--scale` and `--json` work with most commands. `--help` prints them all.

What `export` puts into a 3MF file:

- **Layout:** for the slicer that belongs to `--printer`: PrusaSlicer for printers from Prusa, Bambu Studio and OrcaSlicer for the others.
- **Filaments:** one for each material. A material on some faces of a solid is painted on. A closed solid of its own, such as an inlay, becomes a part of the object. Colours from `paint()` do not choose a filament.
- **Modifiers:** a modifier acts on the parts that it overlaps.
- **Other programs:** Bambu Studio and OrcaSlicer read painted faces from an attribute that is not in the 3MF standard, and strict programs refuse it. For those, write the file with `sanguine eval --out part.3mf`.

### `sanguine-fem`

Finds out how far a part bends and whether it holds. It works on a grid of cubes, so the result is an estimate.

```bash
printf 'units("mm")\nbeam = box(100, 20, 10)\n' | sanguine eval --out beam.stl - > /dev/null
sanguine-fem check beam.stl alu6061 min_x max_x 0 0 -100 | grep summary
```

```text output
  "summary": "Aluminum 6061-T6: max disp=0.2880 mm, max von Mises=29.39 MPa (yield 276 MPa), SF=9.39 (target 2.00) -> PASS"
```

`sanguine-fem check MESH MATERIAL FIXED LOAD FX FY FZ`: the face `FIXED` is held, the force in newtons pulls on the face `LOAD`. Faces are `min_x`, `max_x`, `min_y`, `max_y`, `min_z` and `max_z`. Sizes are in mm. `sanguine-fem materials` lists the materials. `sanguine-fem mcp [--root DIR]` serves [the same to AI agents](apis.md#other-servers).

### `sanguine-sheet`

Unfolds and folds sheet metal.

```bash
cat > bracket.json <<'END'
{"name": "u_bracket", "width": 60, "depth": 30, "thickness": 2, "bend_radius": 2, "material": "alu5052",
 "flanges": [{"edge": "east", "length": 20}, {"edge": "west", "length": 20, "angle_deg": -90}],
 "holes": [{"x": -10, "y": 0, "diameter": 5}, {"x": 10, "y": 0, "diameter": 5}]}
END
sanguine-sheet unfold bracket.json flat.dxf | head -n 7
sanguine-sheet fold bracket.json bracket.step
sanguine-sheet bend 2 2 90 | grep bend_allowance
```

```text output
{
  "name": "u_bracket",
  "thickness": 2.0,
  "k_factor": 0.4,
  "flat_width": 92.79645943005141,
  "flat_depth": 30.0,
  "cut_perimeter": 277.00884539600077,
{"analytic_cylinders":6,"analytic_planes":10,"volume_mm3":5526.933014767518,"watertight":true}
  "bend_allowance": 4.461061568097506,
```

| Command | What it does |
| --- | --- |
| `unfold SPEC [FILE.dxf]` | Flat shape with cuts and bend lines |
| `fold SPEC [FILE.step]` | The bent part as a solid |
| `bend THICKNESS RADIUS ANGLE [K]` | Numbers for one bend |
| `materials` | Lists the materials |
| `mcp [--root DIR]` | The same [for AI agents](apis.md#other-servers) |

### `sanguine-mcp` and `sanguine-server`

See [MCP](apis.md#mcp) and [HTTP server](apis.md#http-server).
