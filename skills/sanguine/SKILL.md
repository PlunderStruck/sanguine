---
name: sanguine
description: Make, change, check, convert and photograph 3D models with Sanguine, from short scripts and without a GPU. Use it for machine parts, brackets, gears, threads, enclosures, products with rounded edges, animals, plants, props and game characters with bones and movements, for STEP, GLB, 3MF, STL and OBJ files, for converting or repairing meshes, for preview pictures and photos of models, and for drawings with measures.
---

# Sanguine

Sanguine runs a short script and gives back 3D parts. Every part is checked: it must be a closed solid.

## Start

- **MCP, if you have its tools:** `eval` (accepts inline `code` or disk `file`, plus `draft: true` for relaxed sculpting), `look`, `inspect`, `check`, `tx` and `export` of the server `sanguine`. They do everything on this page. The description of `eval` has the whole language in short, and the scene stays between calls. On strict rollback, `eval` attaches a 2-panel diagnostic PNG highlighting offending faces in magenta.
- **Shell, if you do not:** the same with `sanguine eval`, `sanguine look`, `sanguine inspect` and so on. `sanguine spec` prints the language on one page. Read it before your first script.
- **More on one subject:** `sanguine spec TOPIC` or `inspect` with `topic`: `look`, `forms`, `hair`, `rig`, `patterns`, `deform`, `curves`, `uv`, `remesh`, `scene`, `stdlib`, `limits`. `functions` lists every operation, and the name of an operation, such as `sweep`, tells all about it.

If both are missing, [the documentation](https://github.com/PlunderStruck/sanguine/blob/HEAD/docs/README.md#install) says how to install them. `sanguine setup` connects the MCP server to the agents on a computer.

## Choose: meshes or forms

| Take | For | Looks like |
| --- | --- | --- |
| meshes | flat, boxy or low-poly things, loaded files | `box(40, 20, 6) \| bevel(vertical, 2)` |
| forms | true rounds and fillets, STEP files, everything alive | `form_box(40, 20, 6, r=2) \| cut(form_rod(4, 20), round=1) \| mesh(tol=0.02)` |

A form is an exact recipe. It shows up in pictures and files only after `mesh()`. Both kinds go into one scene.

## Rules

1. Z is up, the front looks along Y. One unit is a metre until you write `units("mm")`. Shapes stand around the origin until you give `at=` or `z0=`.
2. Names with `_` in front are helpers. Every other name is a part. `del("name")` removes one.
3. Only the part that changed last is written, unless you pass `scene: true` or `--scene`. Do not join parts only to see them together.
4. Read the report: `WT=ok NM=0 B=0` means a closed solid, `g` counts the holes that go through, `size` is the size. A script that fails changes nothing, so you need no checkpoint before each step.
5. Make cutters longer than the part, let joined shapes overlap a little, and use `bevel()` before `shell()`. When a bevel warns of cramped/pinched edges on narrow faces or tight curves, pass `bevel(..., smooth=true)` for mesh-native smooth solve-over (defaults `segs=4`, preserves thin walls, tags, and UVs; or pass `clamp=false` to block pinched bevels strictly with a magenta close-up).
6. When the size is given, check it in the script with `assert abs(size_x(part) - 40) < 0.02`.
7. `mesh()` costs time. Write `tol=0.02*fine, smallest=0.4*fine` with `fine = 3` while you work, and `fine = 1` at the end. Half of `smallest` is four times the faces.
8. A form that did not change is not drawn again, also in the next run. So make forms that you change often parts of their own.
9. Curved shells, such as car bodies and hulls, are `sheet(rows, t=, smooth=true)` or boundary-curve `patch(north, south, east, west, inner=, t=, corner=85)`. Openings in them are `cut(beam(...))`; rolled lips, bezels and seals along a surface curve are `rim(points, on=body, profile=, t=0, corner=85)` (`t=0` sweeps a closed solid cross-section; `t>0` thickens an open cross-section). Seat details flush onto curved skins with `mount(on=body, at=p, dir=d, offset=-1, flip=false)` (`offset` always shifts along the outward normal — negative embeds, even with `flip=true`; or query `point_on`/`normal_on`). Start organic or product bases quickly with `starter("head"|"body"|"car"|"bottle"|"grip", ...)` (defaults are cm for head/body, mm for car/bottle/grip; passing `height=` or `length=` alone scales proportionally) or silhouette `carve([(cam, poly_or_photo), ...])`. Built-in mechanical primitives (`cbore_hole`, `heatset_boss`, `snap_hook`, `gusset`, `pip_hinge_leaf`, `living_hinge_cuts`, `d_shaft`, `oring_groove`) can be called directly.
10. Most problems are visible. Look at a picture after each larger change, and fix single lines instead of writing the script anew. Use `draft: true` (`--draft`) while rough-sculpting if temporary folds would interrupt your flow, then fix or `remesh()` and pass `strict: true` to `export` before final delivery.

## Two ways to work

**The size is given** (a bracket, a plate): put all numbers at the top, make it in one or two calls, check it with `assert`, look at it once, write the files.

**The look is wanted** (a tool, an animal, a prop): a first rough shape is not the result.

1. Get the outline right first, with few large shapes. Look at it from all sides.
2. Split the thing into parts that are separate in reality, each with its own `mat()`. Use `inst()` for screws and other copies.
3. Add edges, joints and small details. `inspect` with `lint: true, profile: "visual"` finds gaps and parts that run into each other, as does `sanguine eval --critique --profile visual`.
4. Place a `camera()` and make a photo. Look at it, and repeat with what you see.

## The loop: required for everything you make

A script that runs without errors is a first draft. What makes a model good is many small corrections, each one looked at. **Do not hand over a model before it went through this loop**, and use all five steps. Read the topic `look` first.

1. **Look at the whole**, from at least three sides in one picture. Write down the three things that look most wrong, the largest first.
2. **Zoom in** on each of them, and on every place that people look at first. Faults hide at full size.
3. **Pick** the spot. The numbers along the edge of the picture are pixels. Never guess a coordinate: picking gives the exact point on the skin and the name of the part.
4. **Correct it.** If the whole proportion is wrong, change the shapes of the script. If one place is wrong, nudge it, with the point from step 3 and at the end of the part:
   `| nudge(at=(12, -30, 8), d=1.5, r=6, mirror=x)`
   It also takes strokes for creases and edges, and `how=` `smooth`, `swell`, `pinch`, `flatten` or `scale`. When something beside it must not move, name it: `hold=` takes lines on the skin, such as a seam or a wheel arch, and `hold_edges=true` keeps every sharp edge in reach. On a sheet or another thin skin add `through=true`, so that both sides move. A stroke with `r=40, r_left=3` is soft on its right and has a clear edge on its left: a body line, a fold, the wing of a nose.
5. **Compare** with how it was. Better: keep it. Worse or no different: take it back.

| Step | With the MCP tools | In a shell |
| --- | --- | --- |
| 1 | `look {"from": ["front", "90,0", "40,10"]}` | `sanguine look part.sang --from front --from 90,0 --from 40,10 -o a.png` |
| 2 | `look {"zoom": [300, 200, 500, 400]}` | the same, and `--zoom 300,200,500,400` |
| 3 | `look {"pick": [[412, 305]]}` | the same, and `--pick 412,305` |
| 4 | `eval`, with the part written again | change the script |
| 5 | in the answer of `eval`, or `look {"before": "last"}` | `sanguine look new.sang --before part.sang --from front -o d.png` |

**Read every answer of `eval` before you go on.** It says by itself what your change did: `changed:` how far each part went out or in and where, `solved:` and `lint[...]` which flaws went and came, and a small picture with the change painted (red out, blue in) and that place before and after. When that is not what you meant, put it right first, or `tx {"action": "undo"}`. `export` ends with `unfinished:` when there are places that nobody looked at from near or flaws that are open. Do those before you hand the model over.

Then start again at 1. Go from large to small: outline and proportions, then the main volumes, then edges and creases, then the finest details.

**You are done when** a fresh look at the whole and close-ups of every important place show nothing that you would correct. For something alive, a product or a vehicle, that takes ten rounds or more. For a part made to given sizes, `assert` proves the sizes, and one or two rounds with `look` find what is missing, buried or on the wrong side: nudge nothing there. Read every `WARN` line, and fix it or know why it is fine.

## Copies of a real thing in a photo

Match the photo as closely as you can: the whole outline, then every line inside it. Good numbers alone prove little, because the model is only held against the lines that you drew on the photo. So work in this order, and do not go on while a step is wrong.

1. **Photos you can read an edge from.** The model gets no better than they are, so this step comes first, and it is worth many tries.
   - Take one straight from the side, the front, the back and above, and two at an angle, all of the same version and state: doors shut, wheels straight.
   - Good is: the thing stands still and is sharp, its colour stands out from a plain ground, nothing stands in front of it, nobody cropped it, it was taken from far away with a long lens, and it is 2500 pixels wide or more. Good sources are press photos, auctions, museums and shops. Get the full-size original, not the preview.
   - Bad is: motion blur, a dark thing on a dark ground, glare or reflections along the edge, a busy ground, a wide lens close up, a small or enlarged picture, a drawing or another 3D model.
   - Look at ten or more before you choose. `look` shows a photo alone when there is no model yet. `zoom` in on the outline of each: if you cannot tell within 2 pixels where the thing ends, take another one.
   - **Photos from the user go through the same test. Tell them plainly when one is not good enough**, which one, why, and what to send or look for instead, for example "the side photo is blurred at the nose, so I cannot see its shape; can you send one of it standing still, from straight beside it?" Say it before you model, look for better ones yourself, and use the poor one only for what it does show.
   - Find the real sizes in more than one place.
2. **The camera, before any shape.** Every photo has perspective, so never judge a shape before the camera of that photo is known. Make a stand-in from what is certain, such as the wheels and a box of the outer size. Then `match` 6 to 12 of its places, near and far, high and low. Take sharp ones, such as the centre of a rim or a corner, and read each from a close-up with `grid`, which draws numbered lines across the photo. The answer should be 2 pixels or less, and places that you left out must fit too. Use only numbers that are certain. When one of x, y, z is not, write `null` for it, as for a tyre that stands on the ground at a known width: such a place counts half, and the answer tells the number. When it says that the places hardly tell the lens, add nearer and farther ones, or give `fov` when the lens is known: a wrong lens bends every outline. Put the line `camera(name=...)` that it gives into the script, one for each photo with a name of its own. After that `from` with this name lays the model over that photo again. When two photos disagree, suspect a camera first and the shape second.
3. **Your line on the photo.** A line read off the whole photo is easily 10 pixels wrong, and a model that fits it is wrong by as much. You can either use magnetic-lasso tracing (`trace: [[[x0,y0],[x1,y1],...]]` or `--trace 'x0,y0 x1,y1'`) with 2–6 rough anchors to walk the strongest photo edge automatically, or `zoom` in with `grid` until the picture shows 100 to 200 pixels of the photo, and read 8 to 20 places along the edge. Look again at the same zoom without the grid: **the green line must cover the edge in the photo all the way**. Where ground shows between them, or where the line runs inside the thing, read those places again. Do not take a shadow, a reflection or something behind for the edge. Then `snap` 5 moves the line the last few pixels onto the edge and tells its places, which you keep. It refines a line that is nearly right and does not choose the edge for you, so look once more. When it says that the photo has hardly an edge there, take a clearer photo. Only after that does the answer about the model count.
4. **Everything in one picture.** `look` takes all of this in one call: the camera of a photo in `from`, `zoom`, `grid`, any number of `line`s and of `match` places, and `pick`. The photo, the model and both in one then stand side by side with the same numbers in the margins. The lines lie on all three. In the last one, each matched place has the way from the model to the photo with its number of pixels, and each stretch that is off is painted with its letter. So you see where it is wrong, and read how much and which way, without a second call. A line is held against the nearest edge of the model, and that can be the edge of a neighbour. Where parts overlap or lie close together, look with `"part": "door"`: the line is then held against this part alone, now and in step 5. Draw two edges that lie close together in one call, or the second takes the place of the first.
5. **All photos at once, after every change.** One photo cannot tell depth, and a change that helps one side often spoils another. The server remembers the lines and places of every photo that you looked at. `check` `photos` holds the model against all of them, from all sides, in one picture, and says for each what it was before. Keep the change only when no photo gets worse. When it says `another camera fits better`, the camera is off and not the shape: put the `camera()` that it gives into the script first, and look whether the places and the other photos still fit. In a shell, keep the lines in a file: `[{"photo": "side.jpg", "from": "side", "line": [[[350, 756], [371, 740]]], "match": [[704, 787, 900, -1335, 327]]}, ...]`. When doors, lids or wings stand differently in the photos, give the thing bones and a `pose()` for each state, and name the one that a photo shows: `"pose": "wing_up"` in this list, `"pose": ["wing_up"]` in `look`. `"part": "door"` in this list does the same for the lines beside it as in `look`. A small number is worth nothing when the answer also says that the model has no edge near a line: then something is missing there.
6. **The outline of the model**, in every photo, before any detail. Then the large lines inside: wheel arches, windows, lamps, doors, seams. Go on until each line is within 2 pixels on average, and correct every stretch that is flagged. Change the numbers that the shape is made of, not the skin — or let `check {"kind": "solve", "with": {"vars": {"width": [15, 25], "_rows[1][2].z": [10, 40]}}}` (`sanguine solve --photos lines.json --var width=15..25 --write model.sang`) fit scalar variables and indexed 3D grid entries automatically across all calibrated photos.
7. **What no outline shows.** A crease, a shoulder or the edge of a dent can be far off while every outline fits, because it is an outline in no photo. Use `check {"kind": "epipolar", "with": {"from": "side", "at": [px, py], "to": "rear", "photo": "rear.jpg"}}` (`sanguine look model.sang --photo rear.jpg --from rear --epipolar side:px,py -o epi.png`) to project any point from photo A as a cyan guide line onto photo B and triangulate its 3D coordinates directly, or name the same place or edge in both photos under `"same": {"shoulder": [2341, 1072]}` in `check` `photos`. A photo of the other side does as well when the thing is the same on both: `"mirror": "x"`. Do this for five to ten places of a large skin before you go on.
8. **Your eyes and appearance.** Put the photo beside the finished picture, with a crop for every place that people look at, and run `check {"kind": "appearance", "with": {"photo": "ref.jpg", "from": "side", "light": "hall"}}` (`sanguine look model.sang --photo ref.jpg --from side --appearance --light hall -o app.png`) to measure per-part brightness, contrast, clipped glare, crushed blacks and color tint against the photo. `pick` also reports what each surface reflects and what lies behind glass. Compare the shape itself: where it is fullest, where it turns, how steeply it ends, how thin it is at the tip. Every bulge and curve of the model must be in the photo, and the other way round. A long edge is one clean sweep: a wobble is a fault, also when it is only a pixel. Most of them come from too many points, so take some out.
9. **Between the lines** the photo measures nothing, but the skin can be checked. `check` `bumps` finds dents, bumps and creases by itself and tells where each one is. Then look at the reflections on dark, glossy paint: they must run as long clean lines, as in the photo. Broken or wavy ones show dents.
10. **Lamps, windows, vents and seams** are cut by the pixels of the photo, with `cut(beam([(px, py), ...], camera="photo", on=body))`, after the shape under them fits. Check those pixels as in step 3. What lies in or on the skin there, such as a lamp glass, a trim strip or a groove, is a `beam` of the same pixels with `follow=true, before=, behind=`: it takes the curve of the skin and is as deep everywhere.

| Step | With the MCP tools | In a shell |
| --- | --- | --- |
| 2 | `look {"photo": "side.jpg", "from": ["90,0"], "match": [[704, 787, 900, -1335, 327], ...]}` | `sanguine look car.sang --photo side.jpg --from 90,0 --match 704,787,900,-1335,327 --match .. -o a.png` |
| 2, 3 | `look {"photo": "side.jpg", "zoom": [340, 640, 480, 770], "grid": true}` | `sanguine look --photo side.jpg --zoom 340,640,480,770 --grid -o a.png`, without a script the photo alone |
| 3 | `look {"photo": "side.jpg", "from": ["side"], "line": [[[350, 756], [371, 740], ...]], "zoom": [340, 640, 480, 770], "snap": 5}` | `sanguine look car.sang --photo side.jpg --from side -o a.png` and `--line '350,756 371,740 ..' --zoom 340,640,480,770 --snap 5` |
| 4 | `look {"photo": "side.jpg", "from": ["side"], "zoom": [340, 600, 820, 900], "grid": true, "line": [[[..]], [[..]]], "match": [[704, 787, 900, -1335, 327]]}` | the same with `--zoom`, `--grid`, and `--line` and `--match` as often as needed |
| 5, 6 | `check {"kind": "photos"}` | `sanguine look car.sang --photos lines.json -o a.png` |
| 7 | `check {"kind": "photos", "with": {"photos": [{"photo": "side.jpg", "from": "side", "same": {"shoulder": [2341, 1072]}}, {"photo": "rear.jpg", "from": "rear", "same": {"shoulder": [2239, 1020]}}]}}` | the same list in the file for `--photos` |
| 8 | `export {"path": "a.png", "view": "camera:side", "mode": "photo", "options": {"beside": "side.jpg", "crop": [[340, 600, 820, 900]]}}` | `sanguine render --scene --mode photo --view camera:side --beside side.jpg --crop 340,600,820,900 -o a.png car.sang` |

Say at the end how far off each outline is, what you could not measure, and which photo would help most to get further.

## Characters that move, and models for a game

Read the topic `rig` first. Finish the look of the model before you begin, standing at rest: it looks towards `-y`, arms a little away from the body, legs apart, hard things and things in the hand as parts of their own. Then go in this order, and **look after each step**:

| Step | In the script | Look | Go on when |
| --- | --- | --- | --- |
| 1 Bones | `human_bones(..)`, `bone("Tail", [..], parent="Hips")`, `bone("Axe", [grip, tip], parent="RightHand", held=true)` | `look {"color": "bones", "from": ["front", "90,0"]}` | each bone runs through the middle of its limb |
| 2 What follows | `bind("helmet", "Head")`, `bind("coat", [..])`, `bind("*", "Body")` for all the rest of a machine, `weight(..)` | the same, and `"color": "weights:Hips"` | hard things follow one bone, no part is guessed wrongly |
| 3 Poses | `pose("ready", aim=[..], turn=[..], reach=[..])`, and `slide=[("Drawer", (0,-30,0))]` for parts that move in and out | `look {"pose": ["ready", "strike"], "from": ["35,10", "160,10"]}`, then zoom in on hands, shoulders, hips and feet | nothing tears, hands hold what they hold, feet stand |
| 4 Movements | `animate("walk", [(0, "step"), ..], loop=true)` | `look {"pose": ["walk"]}`, and moments between the poses such as `"walk@0.4"` | the answer names nothing you would not want |
| 5 Light version | `game(faces=20000, texture=2048, lods=2, keep=[("head", 2)])` | `look {"game": true}`, close at the face, and once with a pose | it looks like the full model from where a player sees it |
| 6 File | | `export {"path": "hero.glb", "game": true}` | no `unfinished:` is left |

In a shell: `sanguine look hero.sang --bones`, `--pose ready,strike`, `--pose walk`, `--weights Hips`, `--strain`, `--game`, and `sanguine eval --scene --game --out hero.glb hero.sang`.

**The answers say what is wrong and what to do.** Work through them from the top, because the worst comes first. A line about a joint outside the body, a bent wrist, a foot below the ground or a part that comes away is a real fault. A small touch between two parts, or `nothing touches the ground` in a jump, may stay. No list finds everything: look at the pictures too, and ask of each pose whether its outline alone tells what the figure does.

## Checks that are required, by need

Find every row that fits the job, and run its check on the final model. Fix what it finds, or say in your answer why it may stay. Do not claim that something fits, prints or holds without it.

| When the model | Then you must | In a shell |
| --- | --- | --- |
| is anything at all | go through the loop above, and read every `WARN` | |
| has given sizes | `assert` each size in the script: `size_x(part)`, `distance(form, point)`, `touch(form, from, dir)` | |
| has parts that fit or move together | `assert gap(_a, _b) > 0.15` on the forms, and `inspect {"lint": true, "profile": "mechanical"}` | `sanguine eval --scene --critique --profile mechanical part.sang` |
| has a shaft in a hole | `check {"kind": "fit", "with": {"nominal_mm": 20, "hole": "H7", "shaft": "g6"}}` | `sanguine-cad fit 20 H7 g6` |
| will be 3D printed | `check {"kind": "print"}`, and `"orient"` when it needs supports | `sanguine-print check part.sang` |
| will be milled or turned | `check {"kind": "cnc", "with": {"machine": "3axis"}}` | `sanguine-cad cnc-check part.sang --machine 3axis` |
| is bent from sheet metal | `check` with `"unfold"` instead of a drawing by hand | `sanguine-sheet unfold spec.json flat.dxf` |
| has to carry a load | `check` with `"stress"`, the material, the side that is held and the force | `sanguine-fem check part.stl MATERIAL FIXED_SIDE LOAD_SIDE FX FY FZ` |
| goes out as STEP | read how many faces are flat and round, and why some are flat where round ones belong | `sanguine-cad inspect-step part.step` |
| copies a real thing in a photo | go through [Copies of a real thing in a photo](#copies-of-a-real-thing-in-a-photo), all steps, with two photos or more | `sanguine look --photo ref.jpg --match .. --line '..'`, `sanguine look --photos lines.json`, `sanguine render --mode photo --beside ref.jpg --view camera:NAME` |
| starts from a loaded file | look at it and `inspect` it before you change it, and `repair()` when it is not closed | `sanguine inspect file.glb` |
| is for a game | `game()` in the script, `look {"game": true}`, then `export` with `"game": true` | `sanguine look --game`, `sanguine eval --scene --game --out a.glb` |
| has bones | look at every pose and movement, and put right what the answers name | `sanguine look --pose NAME` |
| is for the web | count the faces in the report against the budget | `sanguine inspect part.glb` |
| has a skin that should run smoothly: a car, a hull, a phone, a bottle | `check {"kind": "bumps"}`, and put right every place that is not meant | `sanguine look part.sang --bumps -o a.png` |
| has thin layers, or many parts one in the other | `check {"kind": "hidden"}` names the parts that nobody can see and what covers them. Something that should show lies too deep | `sanguine look part.sang --hidden -o a.png` |
| is to be shown to people | a photo with `"mode": "photo"`, looked at close up, because materials and light show faults that clay hides | `--mode photo` |

`check` without `kind` tells what each one takes.

## Scripts to start from

A cast part with fillets, exact in STEP:

```sanguine
units("mm")
fine = 1
_boss = form_rod(12, 30, top=1, z0=0)
_screws = [(-24, -14, 0), (24, -14, 0), (-24, 14, 0), (24, 14, 0)]
holder = form_slab(form_rect(60, 40, 6), 8, top=1.5)
  | add(_boss, round=4)
  | cut(form_rod(7.5, 80), chamfer=1)
  | cut(form_rod(2.75, 40, at=_screws), chamfer=0.5)
  | mat("cast iron", (0.45, 0.47, 0.5), metallic=1, roughness=0.4)
  | mesh(tol=0.02*fine, smallest=0.4*fine)
assert abs(size_x(holder) - 60) < 0.02
camera((110, -150, 120), (0, 0, 10), fov=26)
```

A small animal. `soft=` melts shapes together, `paint` colours the skin, `touch` finds a point on it:

```sanguine
units("mm")
fine = 1
_body = form_join([
    form_egg(14, 20, 12, at=(0, 0, 12)),
    form_egg(7, 9, 5, rot=(35, 0, 0), at=(0, 17, 17)),
    form_ball(9.5, at=(0, -13, 30))], soft=9)
_wing = form_egg(3.5, 12, 7, rot=(20, 0, 8), at=(12.5, 2, 15)) | mirror(x)
_bill = form_egg(4.6, 7, 1.9, at=(0, -23, 28.5))
duck = _body | add(_wing, soft=2) | add(_bill, soft=1.2) | cut(form_half(), soft=0.5)
  | mat("down", (0.95, 0.74, 0.12), roughness=0.6, soak=0.4)
  | mesh(tol=0.05*fine, smallest=0.6*fine)
  | paint(_bill | grow(0.5), (0.90, 0.35, 0.05), soft=0.8)
_eye = touch(_body, (4.6, -60, 32.5), y)
eyes = form_ball(1.3, at=_eye) | mirror(x) | mat("eye", (0.02, 0.02, 0.02), roughness=0.05) | mesh(tol=0.02*fine)
camera((90, -130, 70), (0, -2, 18), fov=22)
```

Two gears that fit together:

```sanguine
units("mm")
m = 2
z1 = 12
z2 = 24
_hole = cyl(2.5, 12)
pinion = gear(z1, module=m, h=8, bore=3, z0=0)
wheel = gear(z2, module=m, h=8, bore=4, z0=0)
  | cut(_hole, at=[(13 * cos(2*pi*i/6), 13 * sin(2*pi*i/6), 4) for i in range(6)])
  | rot(0, 0, 180 / z2) | move(m * (z1 + z2) / 2, 0, 0)
```

An open box with round corners, and a screw:

```sanguine
units("mm")
case = box(80, 50, 25, z0=0) | bevel(vertical, 5, segs=4) | shell(2, open_top=true)
_head = cyl(7, 4, segs=6, z0=0)
bolt = _head | add(thread(3.2, 4, 1.25, 12) | align_z0(3.8)) | move(70, 0, 0)
```

## Files and pictures

`export {"paths": ["part.glb", "part.step"], "scene": true}` writes them, and `options` holds the finer choices. In a shell:

```bash
cat > part.sang <<'END'
units("mm")
plate = form_slab(form_rect(40, 30, 4), 6, top=1) | cut(form_rod(5, 20), round=1) | mesh(tol=0.05)
pin = cyl(4.9, 12, z0=0) | mat("steel", (0.7, 0.72, 0.76), metallic=1, roughness=0.3)
camera((70, -90, 70), (0, 0, 3), fov=30)
END
sanguine eval --scene --critique --profile visual --out part.glb,part.step --render part.png --size 1024 part.sang
sanguine render --scene --mode photo --view camera --size 480x360 --out photo.png part.sang > /dev/null
sanguine draw --scene --out part.svg part.sang > /dev/null
sanguine inspect --unit mm part.glb | head -n 1
sanguine convert --unit mm part.glb part.3mf
```

- **For machines and CAD:** `.step`. It keeps forms and simple meshes as exact faces.
- **For the web and games:** `.glb`, with materials and colours, always in metres.
- **For a printer:** `.3mf`. `sanguine-print check part.sang` looks for overhangs and thin walls.
- **Photos:** `--paths 16` for a try, 64 without it, 200 for a picture to show. Grain is taken out at the end. Skin and wax need `soak`.
- **Glass:** a pane of 2 to 4 mm with `mat("glass", (0.9,0.93,0.95), roughness=0, transmission=1)`. Its colour is what comes through, so dark glass is `(0.4,0.42,0.45)`. `roughness=0.2` blurs what is behind it, and 0.5 is frosted, for bathroom panes, ice and lamp shades. Leave `ior` alone. `film=300` gives it the rainbow sheen of a headlight, a coated lens or a soap bubble, and `film_strength=0.3` a faint one. `specular=0.3` takes shine away, for black trim that looks grey in bright light. When the lamps show as white patches in a windscreen, a bottle or black paint, take `--light overcast`, a soft sky without lamps.
- **Shine & procedural patterns:** car paint, lacquer and polished stone are nearly mirrors: `roughness=0.04`. Smooth plastic has 0.15 to 0.3, satin 0.4, rubber and cloth 0.8. Above 0.1 paint looks dull. Add micro-detail with zero external textures using `mat(..., pattern="weave"|"brushed"|"knurl"|"grid"|"hex"|"wood"|"fabric"|"noise", pattern_scale=, pattern_contrast=)` (e.g. `pattern="weave", pattern_scale=4` for 2x2 twill carbon fiber, `pattern="hex"` for honeycomb vents, `pattern="brushed"` for aluminum). Show shiny things with `--light studio`, whose lamps are mirrored with sharp edges, with `--light hall`, a dark hall with long lamps and a pale floor, or with `--light showroom`, a dark room with soft light and a polished floor. `--floor 0.3` sets how bright the floor is, which lights all that faces down. `--soft 4` makes the lamps four times as wide, for photos in which the light is broad and shadows have no clear edge. Under `overcast` they look flat. When you put a picture beside a photo, take the light that is nearest to it: for a car in a dark hall that is `hall`. A lamp mirrored with a wavy edge shows a wavy surface.
- **Even skins:** before you paint a car body, a hull, a bottle or a phone, look at it with `"mode": "stripes"` (`--mode stripes`) from the front, the side and the rear corners. The stripes should flow in long calm lines. Rings, pinches and zigzags are dents, though the shaded picture looks fine. `check {"kind": "bumps"}` (`sanguine look --bumps`) finds them by itself, the worst first, each with its place, depth and width, and marks them in the stripes. It cannot know which ones are meant: hold each against the photo or the plan. Correct the points that the skin is made of, or take a dent out with `nudge(at=, d=, r=half its width, through=true)`, then check again. It looks for faults up to about a tenth of the part's size. A hollow wider than that is a wrong shape: the photos and the lines on them show it. `with: {"at": [x,y,z], "span": 400}` looks at one area more closely. Give `sheet(.., smooth=true)` a `within=` of about a thousandth of its length (`within=4` for a car in mm). The answer then names points that stand out and where they belong: correct those in your list, and look again. Points can lie exactly on the shape and still spoil it: when a column of them swings left and right from row to row, reflections run in kinks. `within=` slides those along the surface by itself, and without it the answer names them. Fewer points make a calmer surface than many.
- **Long photos and long sessions:** a photo that takes more than 45 seconds goes on as a job. Model on, and fetch it with `check {"kind": "job", "with": {"wait": 50}}`. `"background": true` does not wait at all. `export {"path": "all.scene"}` keeps the whole scene exactly, for `load_scene("all.scene")` in a later session with the same version. Keep the script as well.
- **Many places at once:** `check {"kind": "probe", "with": {"points": [[x,y,z], ..]}}` tells for up to 500 places which part is nearest, how far it is and what kind of surface it has. Do not ask one by one.
- **STEP files in:** `sanguine-cad convert part.step -o part.glb`.

## When something goes wrong

| You see | Do this |
| --- | --- |
| `; fix:` in the message | Read the line it gives. If it says what you meant, use it |
| `WT=BAD` or `B` above 0 on a loaded file | `load("x.stl") \| repair()`, or `\| solidify(t)` for a thin sheet |
| `is a form, which is not a scene part` | Add `\| mesh()`, or start the name with `_` |
| more than 200,000 faces | A larger `smallest`, or make the fine detail a part of its own, or `--max-faces` |
| Thin walls or tips are missing | A smaller `smallest` |
| `'coat' is pulled`, `crumples` or `folds flat` | `weight()` at that place, or bend the pose less |
| `goes 2 deep into` | Move the limb, or let the outer part follow that bone more |
| `comes away from` | `bind(part, like="other")`, or make the loose piece a part of its own |
| `stays 3 away from where reach= wants it` | The limb is too short for that: a nearer target, or `move=` the body |
| `GRAZING_GAP` | Let the parts touch, or leave more room |
| warnings about contacts that are meant | `part \| intent("seated", ["foot*"])` names the parts it may touch. Then the list holds only what is wrong |
| `SANGUINE_BOOLEAN_APPROXIMATE` | Move the tool a little, so faces do not lie almost on each other |

Whole models to learn from are in `examples/` of the repository.
