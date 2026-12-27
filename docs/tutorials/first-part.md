# Build your first watertight part

In this tutorial you make a small mounting bracket with the `sanguine` program. You check that it is a closed solid, look at it in a picture and a drawing, and write a `.glb` file for the web and a `.3mf` file for a 3D printer. At the end you make the same bracket once more with round edges.

## Before you start

You need the `sanguine` program. [Build the programs](../README.md#build-the-programs) if you do not have it. Then make an empty folder and check that the program starts:

```bash
mkdir first-part && cd first-part
sanguine --version
```

```text output
sanguine 0.5.1
```

## Step 1: Make a plate

Write a script with one part, a plate of 4 x 2 x 0.4 units around the origin:

```bash
cat > bracket.sang <<'END'
bracket = box(4, 2, 0.4)
END
sanguine eval bracket.sang
```

`sanguine` checks every part and prints a short report:

```text output
OK [0.24ms] parts=1
- bracket: V=8 F=6 WT=ok NM=0 B=0 g=0 vol=3.200 bbox=[-2.00,-1.00,-0.20]..[2.00,1.00,0.20] size=[4.00,2.00,0.40]
  tags: back(1) bottom(1) front(1) left(1) right(1) top(1)
diff: +bracket (vol=3.200)
```

Read the second line like this:

- `V` and `F` count the corners and the faces.
- `WT=ok` means that the mesh is watertight. It is a closed solid without a gap.
- `NM=0` means that no edge has more than two faces.
- `B=0` means that no edge is open.
- `g=0` counts the holes that go through the part.
- `vol`, `bbox` and `size` are the volume, the two corners of the box around the part, and the size of that box.

The line `tags` lists names for the faces. Other operations use them, for example `bevel(top_rim, 0.1)`.

## Step 2: Cut holes and bevel the edges

A script is a pipeline. Each `|` hands the part on to the next operation. Now cut one large hole and four small ones, bevel the upright edges, and give the part a material. The last line asks for a cross-section at `z = 0`.

```bash
cat > bracket.sang <<'END'
bracket = box(4, 2, 0.4)
  | cut(cyl(0.5, 1.0))
  | cut(cyl(0.2, 1.0), at=[(-1.4, -0.5, 0), (-1.4, 0.5, 0), (1.4, -0.5, 0), (1.4, 0.5, 0)])
  | bevel(vertical, 0.12)
  | mat("anodized_slate", color=(0.35, 0.48, 0.62), metallic=0.85, roughness=0.3)
section(bracket, 0.0)
END
sanguine eval bracket.sang --out bracket.glb --render bracket.png --draw bracket.svg
```

```text output
OK [7.23ms] parts=1
- bracket: V=336 F=520 WT=ok NM=0 B=0 g=5 vol=2.677 bbox=[-2.00,-1.00,-0.20]..[2.00,1.00,0.20] size=[4.00,2.00,0.40]
  tags: back(1) bevel(4) bottom(176) front(1) left(1) right(1) side(160) top(176)
diff: +bracket (vol=2.677)
query: section(bracket, z=0.000): loops=6 area=6.6914 perim=19.8738 xy=[-2.000,-1.000]..[2.000,1.000] size=[4.000,2.000]
```

Look at what has changed:

- `g=5` says that five holes go through the part.
- `section` finds six loops: the outline and the five holes. It also gives the area of the cut.
- `WT=ok NM=0 B=0` says that the part is still a closed solid.

The three files are there:

```bash
ls bracket.*
```

```text output
bracket.glb
bracket.png
bracket.sang
bracket.svg
```

Open `bracket.png`. It shows the part from four sides. Open `bracket.svg` in a browser. It is a drawing with the sizes.

## Step 3: See what happens when something is wrong

`sanguine` stops at the first mistake and says where it is. This script cuts a hole that is larger than the part:

```bash
cat > wrong.sang <<'END'
plate = box(4, 2, 0.4) | cut(cyl(9, 1))
END
sanguine eval wrong.sang || echo "exit code $?"
```

```text output
ERR: line 1: invariant violation on 'plate': empty result: no geometry is left (for cut/intersect the tool contains the part, the operands do not overlap, or what remains is thinner than the boolean tolerance) (auto-rolled back)
exit code 3
```

No file is written after an error. [Exit codes](../reference/cli.md#exit-codes) lists what the numbers mean.

## Step 4: Work in millimetres

Without a unit, one unit is one metre. For a real part, write `units("mm")` first:

```bash
cat > bracket-mm.sang <<'END'
units("mm")
bracket = box(80, 40, 8)
  | cut(cyl(10, 20))
  | cut(cyl(3.2, 20), at=[(-30, -12, 0), (-30, 12, 0), (30, -12, 0), (30, 12, 0)])
  | bevel(vertical, 2.5)
END
sanguine eval bracket-mm.sang --out bracket-mm.3mf
```

```text output
OK [8.86ms] parts=1 unit=mm
- bracket: V=336 F=520 WT=ok NM=0 B=0 g=5 vol=21980.009 bbox=[-40.00,-20.00,-4.00]..[40.00,20.00,4.00] size=[80.00,40.00,8.00]
  tags: back(1) bevel(4) bottom(176) front(1) left(1) right(1) side(160) top(176)
diff: +bracket (vol=21980.009)
```

The `.3mf` file holds the unit too, so a slicer opens the part at its true size.

## Step 5: Round the edges

`box` and `cyl` are meshes. They are made of flat faces, and the hole is a polygon with 32 sides. For true rounds there are forms. A form is an exact shape until `mesh()` draws it. This is the same bracket with round corners, and with a round of 1 mm where each hole meets the plate:

```bash
cat > bracket-round.sang <<'END'
units("mm")
_plate = form_slab(form_rect(80, 40, 6), 8, top=1.5)
_holes = [form_rod(10, 20), form_rod(3.2, 20, at=[(-30, -12, 0), (-30, 12, 0), (30, -12, 0), (30, 12, 0)])]
bracket = _plate | cut(_holes, round=1) | mat("steel", (0.6, 0.62, 0.65), metallic=1, roughness=0.3) | mesh(tol=0.02, smallest=0.5)
camera((90, -110, 90), (0, 0, 0), fov=32)
END
sanguine eval bracket-round.sang --out bracket-round.step
sanguine render bracket-round.sang --mode photo --view camera --size 480x360 --paths 16 --out photo.png
```

`--mode photo` follows light as in a photo studio. It is slower than the other pictures.

The `.step` file holds real planes, cylinders and rings, so a CAD program can measure and change them. [Exact CAD parts](../how-to/exact-cad.md) says more about it.

## Next steps

- Let an AI agent write the scripts: [Connect AI agents](../how-to/connect-ai-agents.md).
- Make animals and plants: [Organic shapes](../how-to/organic-shapes.md).
- Look at whole models: [Examples](../../examples/README.md).
- Learn how it works inside: [Architecture](../explanation/architecture.md).
