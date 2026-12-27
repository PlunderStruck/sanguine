---
name: sanguine
description: Make, change, check, convert and photograph 3D models with Sanguine, from short scripts and without a GPU. Use it for machine parts, brackets, gears, threads, enclosures, products with rounded edges, animals, plants and props, for STEP, GLB, 3MF, STL and OBJ files, for converting or repairing meshes, for preview pictures and photos of models, and for drawings with measures.
---

# Sanguine

Sanguine runs a short script and gives back 3D parts. Every part is checked: it must be a closed solid.

## Start

- **MCP, if there is one:** the tools `eval`, `inspect`, `tx` and `export` of `sanguine-mcp`. The description of `eval` has the whole language in short. The scene stays between calls.
- **Shell:** `sanguine eval`, `sanguine render`, `sanguine convert`, `sanguine inspect`. `sanguine spec` prints the language on one page. Read it before your first script.
- **More on one subject:** `sanguine spec TOPIC` or `inspect` with `topic`: `forms`, `patterns`, `deform`, `curves`, `uv`, `remesh`, `scene`, `stdlib`, `limits`.

If the programs are missing, [the documentation](https://github.com/PlunderStruck/sanguine/blob/HEAD/docs/README.md#build-the-programs) says how to build them.

## Choose: meshes or forms

| Take | For | Looks like |
| --- | --- | --- |
| meshes | flat, boxy or low-poly things, loaded files | `box(40, 20, 6) \| bevel(vertical, 2)` |
| forms | true rounds and fillets, STEP files, everything alive | `form_box(40, 20, 6, r=2) \| cut(form_rod(4, 20), round=1) \| mesh(tol=0.02)` |

A form is an exact recipe. It shows up in pictures and files only after `mesh()`. Both kinds go into one scene.

## Rules

1. Z is up, the front looks along Y. One unit is a metre until you write `units("mm")`. Shapes stand around the origin until you give `at=` or `z0=`.
2. Names with `_` in front are helpers. Every other name is a part. `del("name")` removes one.
3. Only the part that changed last is written, unless you pass `--scene` or `scene: true`. Do not join parts only to see them together.
4. Read the report: `WT=ok NM=0 B=0` means a closed solid, `g` counts the holes that go through, `size` is the size. A script that fails changes nothing, so you need no checkpoint before each step.
5. Make cutters longer than the part, let joined shapes overlap a little, and use `bevel()` before `shell()`.
6. When the size is given, check it in the script with `assert abs(size_x(part) - 40) < 0.02`.
7. `mesh()` costs time. Write `tol=0.02*fine, smallest=0.4*fine` with `fine = 3` while you work, and `fine = 1` at the end. Half of `smallest` is four times the faces.
8. Most problems are visible. Look at a picture after each larger change, and fix single lines instead of writing the script anew.

## Two ways to work

**The size is given** (a bracket, a plate): put all numbers at the top, make it in one or two calls, check it with `assert`, look at it once, write the files.

**The look is wanted** (a tool, an animal, a prop): a first rough shape is not the result.

1. Get the outline right first, with few large shapes. Look at it from all sides with `--view quad --size 1024`.
2. Split the thing into parts that are separate in reality, each with its own `mat()`. Use `inst()` for screws and other copies.
3. Add edges, joints and small details. Use `--critique --profile visual` to find gaps and parts that run into each other.
4. Place a `camera()` and make a photo. Look at it, and repeat with what you see.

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
- **Photos:** `--paths 16` for a try, 64 without it, 200 for a picture to show. Grain is taken out at the end. Glass needs `transmission`, skin and wax need `soak`.
- **STEP files in:** `sanguine-cad convert part.step -o part.glb`.

## When something goes wrong

| You see | Do this |
| --- | --- |
| `; fix:` in the message | Read the line it gives. If it says what you meant, use it |
| `WT=BAD` or `B` above 0 on a loaded file | `load("x.stl") \| repair()`, or `\| solidify(t)` for a thin sheet |
| `is a form, which is not a scene part` | Add `\| mesh()`, or start the name with `_` |
| more than 200,000 faces | A larger `smallest`, or make the fine detail a part of its own, or `--max-faces` |
| Thin walls or tips are missing | A smaller `smallest` |
| `GRAZING_GAP` | Let the parts touch, or leave more room |
| `SANGUINE_BOOLEAN_APPROXIMATE` | Move the tool a little, so faces do not lie almost on each other |

Whole models to learn from are in `examples/` of the repository.
