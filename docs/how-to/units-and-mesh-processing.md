# Work with units and existing meshes

Use this guide to give a model its real size, and to load, repair and thin out a mesh that comes from somewhere else.

## Say what unit your numbers are in

A script works with plain numbers. One unit is one metre when you say nothing. Put `units("mm")` at the top to change that. You can use `m`, `cm`, `mm`, `um`, `in` and `ft`.

```bash
cat > enclosure.sang <<'END'
units("mm")
enclosure = box(100, 60, 25, z0=0)
  | bevel(vertical, 4)
  | shell(2.4, open_top=true)
END
sanguine eval --out enclosure.3mf,enclosure.glb enclosure.sang
```

```text output
OK [0.54ms] parts=1 unit=mm
- enclosure: V=32 F=26 WT=ok NM=0 B=0 g=0 vol=30740.266 bbox=[-50.00,-30.00,0.00]..[50.00,30.00,25.00] size=[100.00,60.00,25.00]
  tags: back(1) bevel(4) bool:cavity(9) bottom(2) cavity(9) front(1) left(1) outer(9)
diff: +enclosure (vol=30740.266)
```

The unit can also come from outside: `--unit mm` for the program, `{ unit: "mm" }` in JavaScript and `"unit": "mm"` for the server. A `units()` in the script wins.

What each format does with the unit:

- **3MF, STEP, USD, Collada, X3D, DXF** say in the file which unit they use.
- **AMF** is always in millimetres, because slicers ignore the unit in it. The numbers are changed for you.
- **GLB and glTF** are always in metres. The numbers are changed for you, and Z up becomes Y up.
- **STL, OBJ, PLY, OFF and VRML** have no place for a unit. They hold the numbers of the script. A slicer takes them for millimetres.
- **SVG drawings** write the unit next to the measures. A flat cut has its real size in millimetres.

`sanguine inspect` reads the unit from the file and reports in metres. Give it `--unit` to see the numbers of the script:

```bash
sanguine inspect enclosure.glb | grep -o ' size=.*' | head -n 1
sanguine inspect --unit mm enclosure.glb | grep -o ' size=.*' | head -n 1
```

```text output
 size=[0.10,0.06,0.03]
 size=[100.00,60.00,25.00]
```

## Convert files

`sanguine convert` reads one file and writes one or more. The endings of the names choose the formats.

```bash
sanguine convert enclosure.glb enclosure.stl --unit mm
sanguine convert enclosure.glb --unit mm -o enclosure.step,enclosure.usdz,enclosure.png
```

```text output
OK [0.63ms] glb -> stl (m -> mm, up y -> z) parts=1 V=32 F=36 WT=ok NM=0 B=0 size=[100.00,60.00,25.00] -> enclosure.stl (3084 B)
OK [2.69ms] glb -> step (m -> mm, up y -> z) parts=1 V=32 F=36 WT=ok NM=0 B=0 size=[100.00,60.00,25.00] -> enclosure.step (23567 B)
   glb -> usdz (m -> mm, up y -> y) parts=1 V=32 F=36 WT=ok NM=0 B=0 size=[100.00,60.00,25.00] -> enclosure.usdz (3101 B)
   glb -> png (m -> mm, up y -> z) parts=1 V=32 F=36 WT=ok NM=0 B=0 size=[100.00,60.00,25.00] -> enclosure.png (19670 B)
```

A file without a unit needs to know what its numbers mean. This reads an STL in inches and writes one in millimetres:

```bash
printf 'p = box(4, 2, 1)\n' | sanguine eval --out inches.stl - > /dev/null
sanguine convert --from-unit in --to-unit mm inches.stl millimetres.stl
```

```text output
OK [0.59ms] stl -> stl (in -> mm, up z -> z) parts=1 V=8 F=12 WT=ok NM=0 B=0 size=[101.60,50.80,25.40] -> millimetres.stl (684 B)
```

A cut at one height gives a flat drawing for a laser cutter, and a flat drawing gives a plate:

```bash
sanguine convert enclosure.glb cut.dxf --unit mm --section 10
sanguine convert cut.dxf plate.stl --extrude 3
```

```text output
OK [0.67ms] glb -> dxf (m -> mm, up y -> z) parts=1 V=32 F=36 WT=ok NM=0 B=0 size=[100.00,60.00,25.00] -> cut.dxf (3306 B)
OK [0.28ms] dxf -> stl (m -> m, up z -> z) parts=1 V=64 F=96 WT=ok NM=0 B=0 size=[100.00,60.00,3.00] -> plate.stl (6484 B)
```

`--section` uses the unit that `--unit` gives. Without it, `10` would be 10 metres in this GLB file, and the program says that it finds nothing there.

STEP files are read by `sanguine-cad`, as in `sanguine-cad convert part.step -o part.glb,part.3mf`.

## Load a mesh and clean it

First a rough mesh to work with. In your own work this is a scan or a download.

```bash
cat > scan.sang <<'END'
scan = sphere(1, segs=48) | add(box(1.2, 1.2, 1, at=(0, 0, -0.8))) | deform("noise", amount=0.02, scale=3)
END
sanguine eval --out scan.obj scan.sang | grep '^- '

cat > cleanup.sang <<'END'
part = load("scan.obj")
  | remesh(voxel_size=0.05)
  | decimate(ratio=0.5)
  | smooth(angle=35, weighted=true)
  | align_z0(0)
END
sanguine eval --out clean.glb --render preview.png cleanup.sang
```

```text output
- scan: V=937 F=925 WT=ok NM=0 B=0 g=0 vol=4.785 bbox=[-1.00,-1.00,-1.30]..[1.00,1.00,1.00] size=[2.01,2.00,2.30]
OK [131.17ms] parts=1
- part: V=4167 F=8330 WT=ok NM=0 B=0 g=0 vol=4.783 bbox=[-1.00,-1.00,0.00]..[1.00,1.00,2.30] size=[2.00,2.00,2.30]
  tags: remesh(8330)
diff: +part (vol=4.783)
```

Which operation helps with which trouble:

| Trouble | Operation | What it does |
| --- | --- | --- |
| Double points, faces that look the wrong way, holes | `repair()` | Joins points, turns faces and closes holes. Keeps the sharp edges. |
| Several shells that cross, or a mesh full of errors | `remesh(voxel_size=0.08)` | Draws the whole shape anew from small cubes. Details smaller than a cube get lost. |
| An open sheet without thickness | `solidify(0.1)` | Gives the sheet a wall |
| The bottom is not flat, or you need only one half | `bisect(normal=(0, 0, 1), offset=0.0)` | Cuts at a plane and closes the cut |
| Too many triangles | `decimate(ratio=0.5)` or `decimate(faces=2000)` | Takes triangles away where the shape is flattest |
| No texture coordinates | `unwrap(angle=45, margin=0.01)` | Lays the faces out flat |

A form can also be joined to a loaded mesh. Draw it with `mesh()` first.

## Open meshes and `--strict`

A solid has no holes in its skin. `sanguine` checks this and stops with exit code 3 when a part is open. Here is a box without a lid:

```bash
cat > open_box.obj <<'END'
v 0 0 0
v 1 0 0
v 1 1 0
v 0 1 0
v 0 0 1
v 1 0 1
v 1 1 1
v 0 1 1
f 1 4 3 2
f 1 2 6 5
f 2 3 7 6
f 3 4 8 7
f 4 1 5 8
END
printf 'cup = load("open_box.obj")\n' | sanguine eval - || echo "exit code $?"
```

```text output
ERR: line 1: invariant violation on 'cup': non-manifold result (WT=false, CW=true, NM=0, NMV=0, B=4, NaN=0); at (0.500, 0.500, 1.000) [4 bad edges, coplanar at z=1.000]. The imported surface is open. Use | repair() to cap holes or | solidify(t) to give it thickness (auto-rolled back)
exit code 3
```

The message names the place and two ways out. `solidify` keeps the box open and gives it walls. `repair` puts a lid on it:

```bash
printf 'cup = load("open_box.obj") | solidify(0.1)\nclosed = load("open_box.obj") | repair()\n' | sanguine eval -
```

```text output
OK [0.93ms] parts=2
- closed: V=8 F=7 WT=ok NM=0 B=0 g=0 vol=1.000 bbox=[0.00,0.00,0.00]..[1.00,1.00,1.00] size=[1.00,1.00,1.00]
  tags: imported(5) repaired(2)
- cup: V=16 F=14 WT=ok NM=0 B=0 g=0 vol=0.424 bbox=[0.00,0.00,0.00]..[1.00,1.00,1.00] size=[1.00,1.00,1.00]
  tags: cavity(5) imported(5) outer(5) rim(4)
diff: +closed (vol=1.000); +cup (vol=0.424)
query: repair(closed): WT=ok NM=0->0 B=4->0 (welded=0 degen=0 dup=0 tjunc=0 flipped=0 holes=1 fill_tris=2)
```

With `--no-strict` the program goes on with a warning. Use this to look at a broken mesh or to pass it on. Do not build on it: `cut`, `add`, `shell` and `bevel` need to know what is inside and what is outside.

```bash
printf 'cup = load("open_box.obj")\n' | sanguine eval --no-strict --out open_box.glb -
```

```text output
ERR [0.70ms] parts=1
- cup: V=8 F=5 WT=BAD NM=0 B=4 g=0 vol=0.833 bbox=[0.00,0.00,0.00]..[1.00,1.00,1.00] size=[1.00,1.00,1.00]
  tags: imported(5)
diff: +cup (vol=0.833)
WARN: part 'cup' invalid solid (WT=false CW=true NM=0 B=4 vol=8.333e-1) at (0.500, 0.500, 1.000) [4 bad edges, coplanar at z=1.000]. The imported surface is open. Use | repair() to cap holes or | solidify(t) to give it thickness
```

`sanguine inspect` never fails on an open mesh. It reports what it finds.

How to read the report: `WT` says whether the skin is closed, `B` counts open edges, and `NM` counts edges with more than two faces. Three more appear only when something is wrong: `NMV` counts points where two skins touch, `CW=BAD` means that some faces look the wrong way, and `NaN` counts points without a proper position.

## Without a script

The HTTP server can do the common steps in one request: turn Y up into Z up, scale, set on the floor and thin out. See [Run the HTTP server](deploy-http-server.md#send-a-mesh-along).

## Read more

- [Language, units and formats](../reference/language-and-formats.md)
- [Command line](../reference/cli.md)
