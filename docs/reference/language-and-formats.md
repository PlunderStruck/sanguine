# Language, units and formats

`sanguine spec` prints the language on one page. It is made for language models, so it is very short. This page says the same in more words, with scripts that run.

## Basics

```sanguine
units("mm")                       # one unit is a millimetre. Without this, a metre
width = 40                        # a number
_hole = cyl(3, 20)                # a helper: the _ keeps it out of files and pictures
plate = box(width, 20, 5)         # a part
  | cut(_hole)                    # an operation. A line that starts with | goes on
  | bevel(vertical, 2)

def peg(r, h=12) = cyl(r, h) | bevel(top_rim, 0.5)
pegs = union([peg(2) | move(x, 0, 8.5) for x in [-12, 12]])
size_label = "width " + width
assert size_x(plate) == width, "the plate must keep its width"
```

- **Axes:** X to the right, Y to the back, Z up. The front view looks along Y.
- **Order:** statements run one after the other. `x | op(a)` is the same as `op(x, a)`.
- **Comments** start with `#`. `//` divides and rounds down.
- **Choice and lists:** `a if test else b`, `[f(i) for i in range(n) if test]`, two `for` in one list, `for (x, z) in pairs`. Lists are joined with `+`.
- **Lists of meshes** can be given to `add` and `cut`. `union([...])` makes one part of a list.
- **Files** hold the part that changed last. `--scene`, or `scene: true`, writes all parts.
- **Parts** can be removed with `del("name")`.
- **All or nothing:** when a statement fails, the scene goes back to what it was before the script.
- **Help with mistakes:** when the program finds a line that would work, the message ends with `; fix:` and that line.

```bash
printf 'p = cube([10, 20, 5])\n' | sanguine eval - || true
```

```text output
ERR: line 1: cube(): unknown function 'cube' (did you mean 'box'?); note: box is centered on the origin; add | align(z, min, 0) to rest it on z=0; fix: p = box(10, 20, 5)
```

### Numbers

| Write | Meaning |
| --- | --- |
| `+ - * /` | as usual |
| `a // b`, `a % b` | division rounded down, and what remains. The remainder has the sign of `b`: `-1 % 3` is 2 |
| `sqrt sin cos tan asin acos atan atan2` | angles are in radians. `deg(x)` and `rad(x)` convert |
| `abs floor ceil round min max clamp(x, low, high) pow(x, y)` | halves round away from zero |
| `len(list)`, `sum(list)` | count and add |
| `rand(i, seed=0)` | a number from 0 up to 1. The same whole numbers give the same result every time |
| `noise(x, y=0, z=0, seed=0)` | smooth noise |
| `p[0]`, `p[-1]`, `p[1:]`, `p[::-1]` | one item, the last, all but the first, and the list backwards |
| `vadd(a, b)`, `vsub(a, b)`, `vmul(a, k)` | points and lists of numbers, number by number |
| `dot(a, b)`, `cross(a, b)`, `vunit(a)`, `dist(a, b)`, `lerp(a, b, t)` | products, direction with length 1, distance, and the point between |
| `"tile_" + i` | joins text and numbers |
| `pi` | 3.14159... |

```sanguine
assert -7 // 2 == -4
assert -1 % 3 == 2
assert round(2.5) == 3
assert abs(sin(rad(30)) - 0.5) < 0.000001
assert sum([1, 2, 3]) == len([4, 5, 6]) * 2
assert vadd((1, 2, 3), [3, 2, 1]) == [4, 4, 4] and dist((0, 0, 0), (3, 4, 0)) == 5
tiles = box(0.9, 0.9, 0.1, at=[(i % 3, i // 3, 0) for i in range(12)])
```

## Meshes

A mesh is made of flat faces. All of these take `at=(x, y, z)` or a list of places, `rot=(rx, ry, rz)` in degrees, and `z0=` for the height of the bottom. They stand around the origin when you give nothing.

| Shape | Notes |
| --- | --- |
| `box(sx, sy, sz)` | |
| `cyl(r, h, segs=32, axis=z)` | `segs=6` makes a hexagon |
| `cone(r0, r1, h, segs=32)` | from radius `r0` at the bottom to `r1` at the top |
| `sphere(r, segs=32, rings=)` | |
| `icosphere(r, subdiv=1)` | triangles of nearly the same size. `subdiv` 0 to 5 |
| `torus(R, r, segs=32, rings=)` | a ring |
| `pipe(ro, ri, h)` | outer and inner radius |
| `revolve([(r, z), ...], segs=32)` | turns an outline around Z. It closes itself at the axis. Repeat the first point to get a ring |
| `extrude2d([(x, y), ...], d0, d1, holes=, plane="xy")` | an outline with thickness. `plane` can be `"xz"` or `"yz"` |
| `loft([(z, [(x, y), ...]), ...])` | a skin over outlines at several heights |
| `sheet([[(x, y, z), ...], ...], t=0.02)` | a surface through a grid of points, with thickness. `smooth=true` curves it through a coarse grid, `steps=6` pieces between two points. `shift=` moves it along its normals. `within=2` lets a smooth surface pass up to 2 beside its points, which takes out the dents that points read from a picture leave in shiny paint, and names points that stand out. Points that swing to and fro from row to row are slid along the surface. Without `within=` they are only named |
| `patch(north, south, east, west, inner=, t=0.02, steps=12, corner=85)` | a Coons/Gordon boundary-curve surface smoothly blending 4 (or 3, `south=[]` or `[apex]`) 3D boundary curves and optional internal guide curves into a watertight thickened shell |
| `carve([(cam, poly_or_photo), ...], res=48, box=, smooth=true)` | multi-view visual-hull carving from 2+ calibrated `camera()` silhouettes into a watertight starter volume |
| `rim(points, on=body, profile=, t=0, closed=false, camera=, corner=85)` | sweeps a 2D cross-section locked to the normal frame of `on=` along a 3D or photo-projected curve: `t=0` sweeps a closed profile loop as a solid bar/ring; `t>0` thickens an open profile into rolled lips, seals, bezels or recessed troughs |
| `starter("head"|"body"|"car"|"bottle"|"grip", ...)` | watertight parametric starter bases with semantic sliders (`width`, `height`, `length`, `jaw`, `wheelbase`, `curve`, ...); defaults are cm for `head`/`body` and mm for `car`/`bottle`/`grip`, and passing `height=` or `length=` alone scales omitted dimensions proportionally |
| `cbore_hole`, `heatset_boss`, `snap_hook`, `gusset`, `pip_hinge_leaf`, `living_hinge_cuts`, `d_shaft`, `oring_groove` | built-in watertight mechanical standard-library parts and cutters |
| `beam(points, dir=(0, 1, 0), before=, behind=)` | a solid that covers an outline as it is seen from one side, to cut lamps and windows. `width=` takes a line. `eye=` or `camera=` see it with perspective. Pixels that slip past an edge and show something far behind are named, and taken to be as deep as the others. With `follow=true, on=body` it takes the curve of the skin of `body`, and `before` and `behind` count from there: a lamp glass, a trim strip, or with `cut` a groove of even depth. A warning names the place where the skin drops by more than the strip is deep |
| `facets(points, faces, t=)` | a solid from corners and faces |
| `tube([(x, y, z), ...], r=)` | a round tube along points |
| `arc_tube(center=, rx=, rz=, start=-90, end=90, r=)` | a tube along part of an ellipse |
| `sweep(outline, path, scale_end=1, twist=0, closed=false)` | an outline moved along a path |
| `thread(r0, r1, pitch, turns)` | a screw thread, inner and outer radius |
| `gear(teeth, module=1, h=1, pressure_angle=20, bore=0)` | a gear with involute teeth. The first tooth points along X |
| `text3d("TEXT", height=0.5, depth=0.1)` | capitals only. `font="file.ttf"` takes another font |
| `hull(a, b)` | the tightest skin around meshes |
| `load("file")` | a mesh from a file, see [formats](#formats) |

```sanguine
units("mm")
a = box(10, 10, 5, z0=0)
b = cyl(3, 10, segs=6, at=(20, 0, 0))
c = cone(4, 1, 8, at=(40, 0, 0))
d = sphere(5, at=[(60, 0, 0), (60, 20, 0)])
e = icosphere(5, subdiv=2, at=(80, 0, 0))
f = torus(5, 1.5, at=(100, 0, 0))
g = pipe(5, 4, 10, at=(120, 0, 0))
h = revolve([(5, 0), (10, 0), (10, 5), (5, 5), (5, 0)]) | move(145, 0, 0)
i = extrude2d([(0, 0), (10, 0), (0, 10)], 0, 3, holes=[[(2, 2), (4, 2), (2, 4)]]) | move(165, 0, 0)
j = loft([(0, rect2d(10, 10)), (10, circle2d(3))]) | move(190, 0, 0)
k = sheet([[(x, y, sin(x / 3)) for x in range(10)] for y in range(6)], t=0.5) | move(205, 0, 0)
l = facets([(0, 0, 0), (9, 0, 0), (0, 9, 0), (0, 0, 9)], [(0, 2, 1), (0, 1, 3), (1, 2, 3), (2, 0, 3)]) | move(225, 0, 0)
m = tube([(0, 0, 0), (0, 0, 10), (8, 0, 14)], r=1) | move(245, 0, 0)
n = arc_tube(center=(265, 0, 0), rx=6, rz=8, start=0, end=180, r=1)
o = sweep(rect2d(3, 3), bezier([(0, 0, 0), (0, 0, 10), (10, 0, 10)]), scale_end=0.5, twist=45) | move(285, 0, 0)
p = thread(4, 5, 1.5, 6) | move(310, 0, 0)
q = gear(20, module=1, h=4, bore=3) | move(335, 0, 0)
r = text3d("OK", height=8, depth=2) | move(360, 0, 0)
s = hull(sphere(3), sphere(1.5, at=(8, 0, 0))) | move(385, 0, 0)
```

Two gears fit together when they have the same `module` and stand `module * (z1 + z2) / 2` apart. Turn the second one by `180 / z2` degrees when its number of teeth `z2` is even.

### Outlines and paths

| Write | Gives |
| --- | --- |
| `rect2d(w, h, r=0)`, `circle2d(r)`, `ellipse2d(rx, ry)`, `slot2d(length, width)`, `regpoly2d(n, r)` | an outline. All take `at=(x, y)` |
| `fillet2d(r)`, `chamfer2d(d)`, `offset2d(d, join="miter")` | the outline with round or cut corners, or larger. `fillet2d([(x, y, r), ...])` rounds each corner on its own |
| `union2d(b)`, `cut2d(b)`, `intersect2d(b)` | two outlines together |
| `bezier(points, segs=24)`, `nurbs(points, degree=3, segs=32, weights=)` | a smooth path in space, drawn towards the points |
| `spline(points, segs=12, closed=false)` | a smooth path through all the points, flat or in space |

```sanguine
units("mm")
plate = rect2d(60, 40) | fillet2d(6) | cut2d(slot2d(20, 8)) | extrude2d(0, 5)
star = regpoly2d(5, 10) | offset2d(2, join="round") | chamfer2d(0.5) | extrude2d(0, 3) | move(50, 0, 0)
grip = extrude2d(fillet2d([(0, 0, 2), (30, 0, 2), (30, 10, 5), (0, 14, 6)]), -5, 5, plane="xz") | move(-15, 40, 0)
rail = tube(nurbs([(0, 0, 0), (10, 0, 8), (20, 0, -8), (30, 0, 0)]), r=1) | move(-15, -40, 0)
```

### Operations

| Group | Operations |
| --- | --- |
| Together | `add(b, at=)`, `cut(b, at=)`, `intersect(b)`, `union([a, b])`. `at` can be a list. `merge([a, b])` puts meshes side by side without joining them |
| Soft | `smooth_add(b, r)`, `smooth_cut(b, r)`, `smooth_intersect(b, r)`. For better results use [forms](#forms) |
| Edges | `bevel(edges, width, segs=1, smooth=false, clamp=true)`, with more `segs` it gets round; `smooth=true` uses mesh-native smooth solve-over (defaults `segs=4`, preserves UVs/tags/thin walls); `clamp=false` blocks severely pinched bevels |
| Faces | `extrude(faces, d)`, `inset(faces, amount, depth=0)`. `grid_on(faces, du=, dv=)` gives a grid of bars that lies on the face, without the part |
| Walls | `shell(t, open_top=true)`, `solidify(t)` |
| Copies | `mirror(x)`, `array(n, (dx, dy, dz))`, `radial(n, r=, axis=z)` |
| Place | `move(x, y, z)`, `rot(rx, ry, rz)` and `scale(sx, sy, sz)`, both with `about=(x, y, z)` for another point than the origin, `align(x, center, 0)`, `align_z0(z)`, `on(base, gap=0)`, `mount(on=body, at=p, dir=d, offset=0, anchor="base", spin=0, flip=false)` (seats a part flush to `on=`'s surface frame; negative `offset` embeds; query with `point_on`/`normal_on`) |
| Shape | `deform("bend")` and others, `subsurf(levels=1, crease=false)`, `map_surface(target, mode="wrap")` |
| Mesh | `repair()`, `remesh(voxel_size=)`, `decimate(ratio=)`, `bisect(normal=, offset=)` |
| Look | `mat(name, color=, ...)`, `color(r, g, b)`, `smooth(angle)`, `flat()`, `vcolor()`, `unwrap()`, `tangents()` |

- **Edges** for `bevel`: `vertical`, `horizontal`, `top_rim`, `bottom_rim`, `outer_rim`, `sharp`, `sharp:30`, `seam`, `between(top, sides)`, `on(top)`, `all`. Where a place has no room for the whole `width`, only that place gets less, and a warning says how much and where.
- **Faces** for `extrude`, `inset` and `mat`: `top`, `bottom`, `front`, `back`, `left`, `right`, `sides`, `all`.
- `on(base)` only sets the height: the lowest point of the part comes to the highest point of `base`. It does not centre the part.
- `deform` takes `"bend"`, `"twist"`, `"taper"`, `"shear"`, `"curve"`, `"lattice"` and `"noise"`. `sanguine spec deform` has the arguments.

```sanguine
units("mm")
base = box(40, 30, 6, z0=0) | bevel(vertical, 3, segs=4) | bevel(top_rim, 1)
tray = box(40, 30, 12, z0=0) | shell(2, open_top=true) | move(0, 50, 0)
ribs = box(2, 30, 5) | array(6, (6, 0, 0)) | align(x, center, 0) | on(base)
crown = box(3, 3, 8) | radial(8, r=12) | add(pipe(14, 10, 4)) | move(60, 0, 0)
twisted = box(6, 6, 30, z0=0) | deform("twist", axis=z, angle=90) | move(60, 50, 0)
soft = box(10, 10, 10) | subsurf(2) | scale(1, 1, 0.5) | move(90, 0, 0)
raised = box(20, 20, 4) | inset(top, 3, depth=1) | extrude(top, 2) | move(90, 50, 0)
blob = sphere(5) | smooth_add(box(4, 4, 16), 2) | move(120, 0, 0)
half = sphere(5) | bisect(normal=(0, 0, 1), offset=0) | mirror(x) | move(120, 50, 0)
```

### Materials

`mat(name, color=(r, g, b), metallic=0, roughness=0.5, alpha=1, transmission=0, ior=1.5, emissive=(r, g, b), emissive_strength=1, double_sided=false, soak=0, film=0, film_strength=1, specular=1, pattern="", pattern_scale=1, pattern_contrast=0.35, faces=)`

Colours go from 0 to 1, as on a screen, or are codes such as `"#b01818"`. `alpha` below 1 shows what is behind, as if a part of the surface were missing. `transmission=1` makes glass, which mirrors and bends light, and lets its own colour through. Glass is clear unless you give it a `roughness`: 0.2 blurs what is seen through it, and 0.5 is frosted glass. Only photos show the blur. `soak` lets light into the surface, as in skin and wax, and only shows in photos. `film` is the thickness in nanometres of a thin coat on glass. It mirrors in rainbow bands, as soap bubbles, lenses and headlights do: 200 gives broad bands, 500 narrow and paler ones. `film_strength` weakens these colours, from 1 down to 0. `specular` does the same with the shine of everything that is not metal, so `specular=0.3` keeps black trim black in bright light. `pattern` adds deterministic triplanar procedural detail in photos with no external image files: `"weave"` (2x2 twill carbon fiber), `"brushed"`, `"knurl"`, `"grid"`, `"hex"`, `"wood"`, `"fabric"`, or `"noise"`, with `pattern_scale` in model units and `pattern_contrast` from 0 to 1. `faces=top` colours only some faces.

## Forms

A form is a recipe and has no faces. It stays exact until `mesh()` draws it. Use forms for true rounds and fillets, for STEP files, and for living things. [Exact parts](../how-to/exact-cad.md) and [organic shapes](../how-to/organic-shapes.md) show how to work with them.

| Form | Notes |
| --- | --- |
| `form_box(sx, sy, sz, r=0)` | `r` rounds all edges |
| `form_ball(r)`, `form_egg(rx, ry, rz)` | |
| `form_rod(r, h, top=0, bottom=0, chamfer=false, axis=z)` | `top` and `bottom` round the rims, or cut them with `chamfer=true` |
| `form_ring(R, r)` | |
| `form_limb(a, b, ra, rb)` | two balls and the skin between them |
| `form_cord(points, r, smooth=true, on=)` | one radius, or one for each point. `on=form` lays it on a skin |
| `form_slab(outline, h, top=0, bottom=0, r=0)` | an outline with thickness |
| `form_lathe(outline, r=0)` | an outline turned around Z |
| `form_text("T", size, h, align="left")` | letters of the font Inter |
| `form_half(at=(0, 0, 0), up=(0, 0, 1))` | everything below a plane |
| `form_join([a, b, ...], soft=)` | many forms at once |

Outlines are `form_rect(w, h, r=0, at=(x, y))`, `form_disc(r, at=(x, y))`, `form_corners([(x, y, radius), ...])`, or a list of points. A third number in a point starts an arc: 1 is a half circle. A list of outlines makes holes.

| Operation | Notes |
| --- | --- |
| `add(b)`, `cut(b)`, `intersect(b)` | with `round=r` for a fillet, `chamfer=w` for a bevel or `soft=d` for a soft joint |
| `grow(d)`, `hollow(t)`, `roughen(amount, size, seed=0)` | larger, with a wall, with bumps |
| `move`, `rot`, `scale`, `mirror`, `array`, `radial`, `stand(at, up)` | place and repeat. `mirror` keeps both halves |
| `mat`, `color` | as for meshes |
| `mesh(tol=, smallest=, largest=, turn=12, exact=)` | draws it. `tol` is the largest distance to the true surface. `exact=true` keeps the exact faces of a form that also has eggs, bumps or soft joints |

`distance(form, point)`, `touch(form, from, dir)` and `gap(a, b)` measure without drawing. `paint(form, color)` colours a mesh where the form covers it.

`nudge(at, d, r)` moves the skin of a mesh near one place, or along a stroke when `at` is a list of points: a round curve through them, with a corner where it turns by more than 60 degrees. It finds the nearest skin, so it stays in place when the shape below changes.

| Option | Meaning |
| --- | --- |
| `d`, or `by=(dx,dy,dz)` | How far out (below 0 in), or which way |
| `r` | Nothing further away than this moves |
| `r_left` | Another reach for the left side of a stroke, going along it with the skin facing you. `r` is then the right side. `r=40, r_left=3` makes a body line: soft on one side, a clear edge on the other |
| `how` | `push`, `swell`, `smooth`, `flatten`, `pinch` or `scale` |
| `edge` | `soft`, `sharp` or `flat` |
| `ends` | `fade`, or `full` for a stroke that keeps its strength to the ends |
| `mirror` | `x`, `y` or `z`: the same on the other side |
| `hold` | A line on the skin, or a list of lines, that stays exactly where it is, such as a seam or a wheel arch |
| `hold_edges=true` | The same for all edges in reach: sharp bends, open rims, and where the material changes |
| `through=true` | Takes the other side of a thin part along, so that a sheet keeps its thickness. Without it only the side at the place moves, and a dent deeper than the sheet is thick comes out at the back |
| `detail` | Longest side of the triangles there |

`hair(guides, width, where=form, locks=, hairs=)` grows hair or fur on a mesh and gives it back as a part of its own. A photo shows every single hair; other pictures and files hold the locks. `sanguine spec hair` explains guides, partings, curls and colours.

```sanguine
units("mm")
_body = form_slab(form_rect(60, 40, 8), 10, top=2, bottom=2) | cut(form_rod(6, 30), round=1)
_post = form_rod(5, 20, top=1, at=(18, 0, 12)) | mirror(x)
bracket = _body | add(_post, round=3) | mesh(tol=0.05)
_knob = form_lathe(form_corners([(0, 0), (12, 0, 2), (12, 8, 3), (5, 14, 2), (0, 14)])) | hollow(1.5)
knob = _knob | move(60, 0, 0) | mesh(tol=0.05)
label = form_text("Ag 7", 12, 2, align="center") | move(0, 40, 0) | mesh(tol=0.05)
pebble = form_join([form_ball(6), form_egg(9, 5, 4, at=(7, 0, 0)), form_limb((0, 0, 0), (0, 0, 10), 3, 2)], soft=3)
  | roughen(0.3, 2) | move(60, 40, 0) | mesh(tol=0.05) | paint(form_ball(5, at=(60, 40, 10)), (0.8, 0.2, 0.1), soft=0.5)
assert distance(_body, (0, 0, 0)) > 0, "the hole goes through"
```

## Scenes

```sanguine
units("mm")
def handle(x) = tube([(x, -16, 4), (x, -20, 4), (x, -20, 12), (x, -16, 12)], r=0.8)
case = box(60, 30, 20, z0=0) | mat("shell", color=(0.2, 0.25, 0.3)) | group("cabinet")
door = box(28, 1, 18, at=(-15, -15.5, 10)) | group("cabinet/door", pivot=(-29, -15.5, 0))
pull = handle(-3) | group("cabinet/door")
_screw = cyl(1, 2, axis=y)
screws = inst(_screw, at=[(x, -17, z) for x in [-27, -20] for z in [3, 17]], group="cabinet/door")
camera((80, -120, 70), (0, 0, 10), fov=30, name="front")
assert grounded(case)
assert clearance(case, door) < 0.001, "the door touches the case"
```

| Write | Meaning |
| --- | --- |
| `group("a/b")`, `pivot=` | puts the part under parents in GLB files. `pivot` is `"origin"`, `"center"`, `"base"` or a point, such as a hinge |
| `inst(mesh, at=[...], rot=, scale=, group=, name=)` | many copies that share one mesh. Without `name=` they are named after the part (`bolt`), and a second set in the same script gets a number (`bolt2`) |
| `pivot("base")` | origin of the parts in GLB files, for all parts or after `\|` for one |
| `camera(eye, target, fov=35, name="front")` | a view for `--view camera:front`. `size=(w, h)` is that of the photo it belongs to, for `beam(camera=)`, and the shape of its pictures |
| `intent("seated")` | says that a contact is meant, so `lint` does not warn. Also `"reveal"`, `"display"`, `"sheet"` and `"pieces"`. `intent("seated", ["foot*"])` means only contacts with these parts. [Warnings](cli.md#warnings) says which word goes with which |
| `checkpoint("a")`, `rollback("a")`, `undo()` | go back within a script or a session |
| `load_scene("file.glb")` | loads parts, names and groups. `frames=true` keeps the turned frames of the groups. A `.scene` file replaces all that is there |

### Questions and tests

`assert TEST, "message"` stops the script when the test is false. It takes `and`, `or` and `not` too, but when a single comparison fails, the error shows both values. So write one `assert` for each fact. `==` is exact. Measures that were computed or loaded can be off in the last digits. Compare those with `abs(a - b) < 0.001`.

Tests can use:

| Question | Answer |
| --- | --- |
| `clearance(a, b)` | smallest distance |
| `volume(p)`, `size_x(p)`, `size_y(p)`, `size_z(p)` | numbers |
| `section_loops(p, z)`, `section_area(p, z)` | the cut at a height |
| `grounded(p, z=0)`, `connected([p])` | stands on the floor, is one piece |
| `swing_clear(moving, other, origin=, axis=, deg=)` | nothing is hit while it turns |
| `slide_clear(moving, other, dir=, dist=)` | nothing is hit while it slides |

`section(p, z)` and `features(p)` print what they find into the report.

## Bones, poses and movements

These lines come after the parts. They change nothing in the model itself. [Make a character that moves](../how-to/game-characters.md) shows them in use, and `sanguine spec rig` has all details.

| Line | Meaning |
| --- | --- |
| `human_bones(hips=, neck=, head=, top=, shoulder=, elbow=, wrist=, hand=, hip=, knee=, ankle=, ball=)` | the 22 bones of anything built like a person. `toe=` and `fingers=` are free. One point is the left side, and the right mirrors it |
| `bone(name, [joint, end], parent=, held=false)` | one bone. More points make a chain. `held=true` is a thing in the grip of its parent |
| `bind(parts, bones, like=, pieces=false)` | what parts follow: one bone holds them stiff, several bend them, `like=` moves them as another part, `pieces=true` keeps each loose piece stiff |
| `weight(bone, at=, r=, to=1, part=, mirror=false)` | corrects how much the skin round a place follows a bone |
| `pose(name, aim=, turn=, reach=, move=, on=, mirror=)` | remembers a pose |
| `animate(name, [(seconds, pose), ...], loop=false)` | a movement from pose to pose. `"rest"` is the model as it stands |
| `game(faces=20000, texture=2048, lods=0, keep=)` | how light the version for a game is, which `--game` writes |

A GLB file of the whole scene then holds the skeleton and the movements. In every other format the model stands at rest.

## The report

```text
- plate: V=80 F=120 WT=ok NM=0 B=0 g=1 vol=4327.436 bbox=[...]..[...] size=[40.00,20.00,6.00]
```

| Key | Meaning |
| --- | --- |
| `V`, `F` | corners and faces |
| `WT` | `ok` when the skin is closed |
| `NM` | edges with more than two faces. Must be 0 |
| `B` | open edges. Must be 0 |
| `g` | number of holes that go through |
| `vol`, `bbox`, `size` | volume, corners of the box around it, and its size, in your unit |
| `tags` | names of face groups and their numbers of faces |

`--strict` also wants all faces to look outwards, no wrong numbers, some volume, and a skin that does not go through itself. More keys appear when one of these is wrong.

## Limits

| What | Most |
| --- | --- |
| Statements in one script | 4096, on the HTTP server 1024 |
| Faces of one part | 200000, more with `--max-faces` |
| Items in one list, steps in all lists | 16384 and 1048576 |
| Places in one `at=[...]`, or tools times places in one `cut` | 512 |
| Copies in `array` and `radial` | 256, or 64 when they overlap. Use `inst` for more |
| Functions inside functions, all calls | 16 and 262144 |
| `subsurf` levels, `icosphere` subdiv, `bevel` segs | 4, 5 and 8 |
| Size and faces of a loaded file | 32 MB and 200000, more with options |

## Dialects

The scripts above are in the dialect `pipe`. The short dialect `compact` writes one command on each line. `sanguine spec --dialect compact` describes it. It has no forms.

```bash
sanguine eval --dialect compact - <<'END'
units mm
new plate box 40 20 6
sub plate cyl 3 20 @ -12 0 0, 12 0 0
bev plate vertical 2
END
```

```text output
OK [1.72ms] parts=1 unit=mm
- plate: V=144 F=220 WT=ok NM=0 B=0 g=2 vol=4414.884 bbox=[-20.00,-10.00,-3.00]..[20.00,10.00,3.00] size=[40.00,20.00,6.00]
  tags: back(1) bevel(4) bottom(74) front(1) left(1) right(1) side(64) top(74)
diff: +plate (vol=4414.884)
```

## Units

`units("mm")` in the script, or `--unit mm` outside of it. The names are `um`, `mm`, `cm`, `m`, `in` and `ft`. Long names such as `millimeter`, `inches` and `feet` work too. Changing the unit does not change numbers that are there already.

## Formats

`eval` writes and `convert` reads and writes these. `load()` in a script reads all that say yes under "Read".

| Format | Read | Write | Unit | Notes |
| --- | --- | --- | --- | --- |
| `.glb`, `.gltf` | yes | yes | always metres | Names, groups, materials, copies, colours, texture coordinates. Y up in the file |
| `.scene` | `load_scene` | yes | in the file | All of a scene exactly as it is, also forms, bones and cameras. Only for the same version of Sanguine |
| `.obj` | yes | yes | none | Names, normals, texture coordinates. No colours |
| `.stl` | yes | yes | none | Triangles only. `--ascii` with `convert` |
| `.3mf` | yes | yes | in the file | Names, materials, corner colours. `sanguine-print export` adds what a printer needs |
| `.ply`, `.off` | yes | yes | none | One mesh, with colours |
| `.usda`, `.usdz` | yes | yes | in the file | Names, materials, corner colours |
| `.dae` | yes | yes | in the file | Names, materials, corner colours |
| `.amf` | yes | yes | written in mm | Names, materials, a colour for each triangle |
| `.x3d` | yes | yes | in the file | Names, materials, corner colours. Y up |
| `.wrl` | yes | yes | none | The same as `.x3d` |
| `.fbx` | yes | with Blender | in the file | |
| `.vox` | yes | yes | cubes | A model made of cubes, 32 along the longest side. `--voxel-res` with `convert` |
| `.dxf` | flat | yes | in the file | Reads flat outlines and gives them thickness. Writes a mesh, or a flat cut with `convert --section` |
| `.svg` | flat | yes | cuts in mm | Reads flat outlines. Writes a drawing with `sanguine draw`, or a flat cut with `convert --section` |
| `.step`, `.stp` | `sanguine-cad` | yes | in the file | Exact faces for forms, simple meshes and what is made of them. Flat faces for the rest |
| `.pdf` | no | yes | | Pictures and drawing on pages |
| `.png`, `.jpg` | no | yes | | Pictures |
| `.blend` | with Blender | with Blender | | |

### What to expect in other programs

Files are checked in Blender, MeshLab, PrusaSlicer, three.js, Assimp and the libraries of the formats, for size, volume, names, holes and colours. `tools/check_exports.py` does that. This is what a format cannot hold, or what a program makes of it:

- **Units:** a slicer takes the numbers in STL and OBJ files for millimetres. So write those from a script in `mm`, or write 3MF. AMF files are always in millimetres, because slicers ignore the unit in them. Some programs ignore the unit in X3D files.
- **One mesh:** STL, PLY and OFF hold no parts and no names. All parts become one mesh.
- **OBJ:** no colours and no materials. Faces with more than four corners are cut, because slicers refuse them.
- **AMF:** one colour for each triangle, so a colour that runs over a triangle becomes its middle. Programs that use Assimp show only the first of several solids in a part.
- **3MF:** wants closed solids. Slicers mend or refuse an open sheet. Give it a thickness with `solidify(t)`.
- **GLB:** the back of an open sheet is not drawn, as in `sanguine render`. Give it a material with `double_sided=true`.
- **VOX:** a wall thinner than a cube can be missing.
- **Far from the origin:** most programs count in 32-bit numbers, which hold about seven digits. A part 1 mm wide that stands 10 km away loses its shape.

### What a GLB file keeps

When you load a GLB file and write it again:

- **Kept:** points and faces, names of materials and their numbers, pictures for base colour and light (PNG and JPG, one set of texture coordinates), corner colours, and which faces are round.
- **Made anew:** normals and tangents.
- **Lost:** pictures for bumps, roughness and shadows, bones, movement, cameras and lights.

`load()` makes one mesh of the file. `load_scene()` keeps parts and groups.
