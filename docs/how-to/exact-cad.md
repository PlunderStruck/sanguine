# Make exact parts for CAD

Use forms when a part needs true round holes, fillets and bevels, or when it goes to a CAD program as a STEP file. A form is an exact shape. `mesh()` draws it as triangles, as finely as you ask, and the mesh remembers the exact surfaces it came from. The STEP file is written from those.

You need `sanguine`, and `sanguine-cad` for looking into STEP files. See [Build the programs](../README.md#build-the-programs).

## Make the part

This is a cast foot with a boss, two ribs, a bore and four screw holes:

```bash
cat > holder.sang <<'END'
units("mm")
fine = 1

_foot = form_slab(form_rect(60, 40, 6), 8, top=1.5)
_boss = form_rod(12, 30, top=1, z0=0)
_rib = form_slab([(-26, 7), (-10, 7), (-10, 24)], 6) | rot(90, 0, 0)
_screws = [(-24, -14, 0), (24, -14, 0), (-24, 14, 0), (24, 14, 0)]
holder = _foot | add(_boss, round=4) | add(_rib | mirror(x))
  | cut(form_rod(7.5, 80), chamfer=1)
  | cut(form_rod(2.75, 40, at=_screws), chamfer=0.5)
  | mat("cast iron", (0.45, 0.47, 0.5), metallic=1, roughness=0.4)
  | mesh(tol=0.02*fine, smallest=0.4*fine)
camera((110, -150, 120), (0, 0, 10), fov=26)
END
sanguine eval --out holder.step --draw holder.svg holder.sang
sanguine render --mode photo --view camera --size 640x480 --paths 16 --out holder.png holder.sang
```

- Names that start with `_` are helpers. They are not parts, so they need no `mesh()`.
- `form_slab(outline, h, top=1.5)` pulls an outline up from `z = 0` and rounds its upper edge. Add `chamfer=true` for a bevel instead of a round.
- `add(b, round=4)` puts a fillet where the two shapes meet. `cut(b, round=1)` rounds the edge of a hole. Write `chamfer=1` for a bevel.
- `at=[...]` places a shape at many points.

A round must fit. A fillet that is larger than the wall beside it eats the wall away.

## Outlines

An outline is a list of points. `form_slab` pulls it up, and `form_lathe` turns it around the z axis.

| Write | For |
| --- | --- |
| `form_rect(w, h, r)` | a rectangle with round corners |
| `form_disc(r)` | a circle |
| `form_corners([(x, y, radius), ...])` | corners that each have their own round |
| `[(x, y), (x, y, b), ...]` | straight lines and arcs. `b` starts an arc to the next point: `1` for a half circle, `tan(angle/4)` for any other arc. |
| `[outer, inner, ...]` | an outline with holes |

```sanguine
units("mm")
washer = form_slab([form_disc(12), form_disc(6.5)], 2.5, top=0.4) | mesh(tol=0.01)
eye = form_slab([(-20,-10), (20,-10), (20,10,1), (-20,10)], 5, top=0.6) | cut(form_rod(8, 20, at=(0,10,0))) | mesh(tol=0.02)
knob = form_lathe(form_corners([(0,0), (10,0,1), (10,4,1), (6,12,1), (0,12)])) | mesh(tol=0.01)
```

For `form_lathe`, give the radius of each corner with `form_corners`, as above. `form_lathe(outline, r=1)` also rounds the corners on the axis, and that leaves a small dent in the middle of the part.

## Check the size

`assert` stops the script when something is not true. So the script itself says what the part has to be:

```bash
cat > checked.sang <<'END'
units("mm")
_block = form_box(40, 30, 20, r=4) | hollow(2) | cut(form_box(60, 60, 20, at=(0, 0, 14)))
tray = _block | mesh(tol=0.01)
_lid = form_slab(form_rect(35.6, 25.6, 1.8), 2, at=(0, 0, 2))
lid = _lid | mesh(tol=0.01)

assert abs(size_x(tray) - 40) < 0.02, "wrong length"
assert gap(_block, _lid) > 0.15, "the lid is too tight"
assert distance(_block, (0, 0, -9)) < 0, "the floor has a hole"
clearance(tray, lid)
features(lid)
END
sanguine eval checked.sang
```

```text output
OK [1203.47ms] parts=2 unit=mm
- lid: V=99 F=194 WT=ok NM=0 B=0 g=0 vol=1817.075 bbox=[-17.80,-12.80,2.00]..[17.80,12.80,4.00] size=[35.60,25.60,2.00]
- tray: V=2206 F=4408 WT=ok NM=0 B=0 g=0 vol=5078.101 bbox=[-20.00,-15.00,-10.00]..[20.00,15.00,4.00] size=[40.00,30.00,14.00]
diff: +lid (vol=1817.075); +tray (vol=5078.101)
query: clearance(tray, lid): CLEAR min_dist=0.1918 closest_a=[17.986,11.146,2.000] closest_b=[17.795,11.128,2.000]
query: features(lid): size=[35.600,25.600,2.000] center=[0.000,0.000,3.000] sym=XYZ wall_min=2.000 wall_p01=2.000 wall_med=29.206 unit=mm
  planes(16) (top 6 of 16):
    +z @ z=4.000 area=908.538 center=[0.000,0.000,4.000] span=[35.600,25.600,0.000]
    -z @ z=2.000 area=908.538 center=[0.000,0.000,2.000] span=[35.600,25.600,0.000]
    +y @ y=12.800 area=64.000 center=[0.000,12.800,3.000] span=[32.000,0.000,2.000]
    -y @ y=-12.800 area=64.000 center=[0.000,-12.800,3.000] span=[32.000,0.000,2.000]
    +x @ x=17.800 area=44.000 center=[17.800,0.000,3.000] span=[0.000,22.000,2.000]
    -x @ x=-17.800 area=44.000 center=[-17.800,0.000,3.000] span=[0.000,22.000,2.000]
```

- `distance(form, point)`, `gap(a, b)` and `touch(form, from, dir)` measure forms, before any triangle is made. `distance` is below zero inside the shape.
- `size_x`, `volume` and `clearance` measure the mesh. It differs from the true shape by at most `tol`.
- `features(part)` lists flat faces, bores and bosses with their sizes. `sanguine inspect file` does the same for a file.

`sanguine-cad` knows some standard sizes:

```bash
sanguine-cad fit 15 H7 g6
sanguine-cad hardware M5
```

```text output
ISO 286 H7/g6 (15.000 mm): Clearance
  Hole  H7: +0.0 .. +18.0 um (15.0000 .. 15.0180 mm)
  Shaft g6: -17.0 .. -6.0 um (14.9830 .. 14.9940 mm)
  Clearance: min +6.0 um .. max +35.0 um
M5 (pitch 0.80 mm): tap=4.20 mm, clearance(close/norm/loose)=5.3/5.5/5.8 mm, SHCS cbore=O9.2x5.3 mm, hex nut AF=8.0x4.0 mm
```

## Look into the STEP file

```bash
sanguine-cad inspect-step holder.step
```

```text output
STEP AUTOMOTIVE_DESIGN { 1 0 10303 214 1 1 1 1 }  unit=mm  entities=1330  solids=1  assembly_links=0  colors=1
  - holder (faces=44 color=(0.45,0.47,0.50)): Cone=10, Cylinder=14, Plane=13, Torus=7
```

The line for the part counts its faces by kind. Here the bore and the screw holes are cylinders, their bevels are cones, and the fillet around the boss is a torus. A CAD program can measure, move and change them.

Some shapes have no surface of that kind in STEP. They are written as many small flat faces, and the file is still a closed solid:

- joints made with `soft=`, eggs, `roughen()`, and cords that bend
- often, a corner where fillets run into each other
- meshes that were loaded from a file or changed freely

`Plane` then has a high number. This is the same holder with a fillet on the ribs too, so that two fillets meet:

```bash
sed 's/add(_rib | mirror(x))/add(_rib | mirror(x), round=4)/' holder.sang > rounder.sang
sanguine eval --out rounder.step rounder.sang > /dev/null
sanguine-cad inspect-step rounder.step
```

It has about 2500 planes in place of 13. The bores and the screw holes are still cylinders.

When the STEP file matters more than the look, leave out the fillet that makes the trouble, or make it a `chamfer`. Then look again.

Parts from `box`, `cyl`, `cone`, `sphere` and `torus` also get true planes, cylinders, cones, spheres and rings in STEP.

## Choose how finely to draw

`mesh(tol=, smallest=)` has two settings that matter:

- `tol` is the furthest that a triangle may be from the true surface.
- `smallest` is the size of the smallest detail that has to show. Walls thinner than it can get holes.

The number of triangles grows with the square of `size / smallest`. Half of `smallest` makes four times as many. A good start is `smallest` at half of the finest round, and `tol` at a tenth of `smallest`. Draw small things, such as screws and letters, as parts of their own with finer settings.

Put a factor in front, as `fine` in the script above. Set it to 3 while you work, and to 1 for the files you keep. The examples do the same. With a coarse mesh, small details get lost, and the STEP file gets more flat faces.

`mesh(..., exact=false)` is faster and forgets the exact surfaces. Use it for drafts and round shapes, since it can leave tiny notches on sharp edges.

Eggs, soft joints and bumps have no exact surface that a CAD file knows. A form with one of them in it comes out as flat facets all over, because that is faster. `mesh(..., exact=true)` keeps the flat and round faces it does have:

```sanguine
units("mm")
grip = form_box(40, 20, 8) | add(form_ball(6, at=(0, 0, 4)), soft=2) \
    | mesh(tol=0.05, exact=true)
```

## Two whole parts

[`bearing_block.sang`](../../examples/bearing_block.sang) is a housing with a ball bearing. It shows fillets between cast parts, counterbores, screw holes on a circle, and a bearing with nine balls. All its surfaces are exact in STEP:

```bash
sanguine eval --scene --out block.step examples/bearing_block.sang > /dev/null
sanguine-cad inspect-step block.step
```

```text output
STEP AUTOMOTIVE_DESIGN { 1 0 10303 214 1 1 1 1 }  unit=mm  entities=8320  solids=18  assembly_links=6  colors=4
  - balls_0 (faces=2 color=(0.86,0.87,0.89)): Sphere=2
  - balls_1 (faces=2 color=(0.86,0.87,0.89)): Sphere=2
  - balls_2 (faces=2 color=(0.86,0.87,0.89)): Sphere=2
  - balls_3 (faces=2 color=(0.86,0.87,0.89)): Sphere=2
  - balls_4 (faces=2 color=(0.86,0.87,0.89)): Sphere=2
  - balls_5 (faces=2 color=(0.86,0.87,0.89)): Sphere=2
  - balls_6 (faces=2 color=(0.86,0.87,0.89)): Sphere=2
  - balls_7 (faces=2 color=(0.86,0.87,0.89)): Sphere=2
  - balls_8 (faces=2 color=(0.86,0.87,0.89)): Sphere=2
  - bearing_0 (faces=10 color=(0.72,0.73,0.75)): Cylinder=3, Plane=2, Torus=5
  - bearing_1 (faces=10 color=(0.72,0.73,0.75)): Cylinder=3, Plane=2, Torus=5
  - cage (faces=21 color=(0.83,0.60,0.24)): Cylinder=2, Plane=10, Sphere=9
  - cover (faces=10 color=(0.72,0.73,0.75)): Cylinder=6, Plane=2, Torus=2
  - housing (faces=82 color=(0.02,0.15,0.24)): Cone=8, Cylinder=33, Plane=26, Torus=15
  - screws_0 (faces=13 color=(0.72,0.73,0.75)): Cylinder=2, Plane=10, Torus=1
  - screws_1 (faces=13 color=(0.72,0.73,0.75)): Cylinder=2, Plane=10, Torus=1
  - screws_2 (faces=13 color=(0.72,0.73,0.75)): Cylinder=2, Plane=10, Torus=1
  - screws_3 (faces=13 color=(0.72,0.73,0.75)): Cylinder=2, Plane=10, Torus=1
```

[`macbook.sang`](../../examples/macbook.sang) is built from the size that the maker publishes. It has 78 keys as copies of a few shapes, letters, ports and a lid. The line `open = 110` is the angle of the lid. Close it, draw it coarsely, and look at the outside. The lid ends at 15.50, the height that the maker gives:

```bash
sed 's/^open = .*/open = 0/; s/^fine = .*/fine = 3/' examples/macbook.sang > closed.sang
sanguine eval closed.sang | sed -nE 's/^- (case|lid):.* bbox/\1: bbox/p'
```

```text output
case: bbox=[-156.30,-110.60,0.90]..[156.30,110.60,11.30] size=[312.60,221.20,10.40]
lid: bbox=[-156.30,-110.60,11.45]..[156.30,110.60,15.50] size=[312.60,221.20,4.05]
```

The script says at the top which sizes were published and which were read off pictures. Do the same in your own scripts, so that others know what to trust.

## See also

- `sanguine spec forms` explains all forms.
- [Organic shapes](organic-shapes.md) uses the same forms for living things.
- [Command line](../reference/cli.md#other-programs) has the commands of `sanguine-cad`.
