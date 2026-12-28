# Make organic shapes

Animals, plants and soft products are made of simple forms that melt into each other. This guide makes a small duck and then shows how the [frog](../../examples/frog.sang) and the [snail](../../examples/snail.sang) are made.

## Make a small animal

```bash
cat > duck.sang <<'END'
units("mm")
fine = 1

_body = form_join([
    form_egg(14, 20, 12, at=(0, 0, 12)),
    form_egg(7, 9, 5, rot=(35, 0, 0), at=(0, 17, 17)),
    form_ball(9.5, at=(0, -13, 30))], soft=9)
_wing = form_egg(3.5, 12, 7, rot=(20, 0, 8), at=(12.5, 2, 15)) | mirror(x)
_bill = form_egg(4.6, 7, 1.9, at=(0, -23, 28.5))
_duck = _body | add(_wing, soft=2) | add(_bill, soft=1.2)

duck = _duck | cut(form_half(), soft=0.5)
  | mat("down", (0.95, 0.74, 0.12), roughness=0.6, soak=0.4)
  | mesh(tol=0.05*fine, smallest=0.6*fine)
  | paint(_bill | grow(0.5), (0.90, 0.35, 0.05), soft=0.8)

_eye = touch(_body, (4.6, -60, 32.5), y)
eyes = form_ball(1.3, at=_eye) | mirror(x) | mat("eye", (0.02, 0.02, 0.02), roughness=0.05) | mesh(tol=0.02*fine)
camera((90, -130, 70), (0, -2, 18), fov=22)
END
sanguine render --scene --mode photo --view camera --size 640x480 --paths 16 --out duck.png duck.sang
```

```text output
OK [109.14ms] parts=2 unit=mm
- duck: V=2975 F=5946 WT=ok NM=0 B=0 g=0 vol=20448.945 bbox=[-16.32,-29.98,0.09]..[16.32,24.91,39.48] size=[32.64,54.89,39.40]
- eyes: V=1254 F=2500 WT=ok NM=0 B=0 g=0 vol=18.202 bbox=[-5.90,-22.23,31.20]..[5.90,-19.63,33.80] size=[11.79,2.60,2.60]
diff: +duck (vol=20448.945); +eyes (vol=18.202)
```

What each step does:

1. **Rough shape.** `form_join([...], soft=9)` melts an egg for the body, one for the tail and a ball for the head into one shape. A larger `soft` makes a wider, rounder joint.
2. **Parts on the body.** `add(_wing, soft=2)` joins the wings with a narrower joint, so they still show as wings. `mirror(x)` makes the other side, and keeps both.
3. **Flat bottom.** `form_half()` is everything below the floor. Cutting it off lets the duck stand.
4. **Mesh.** `mesh()` draws the shape. Everything before it is exact, everything after it works on triangles.
5. **Paint.** `paint(form, color)` colours the skin where the form covers it. Here that is the bill, made a little larger with `grow`. `soft` blurs the edge.
6. **Eyes.** `touch(form, from, dir)` finds the point where a line meets the skin. So the eye sits right on it. The eyes are a part of their own with a finer mesh.

## Correct it by eye

Look closely, find the place, move it a little, and compare:

```bash
sanguine look duck.sang --from front --from right -o a.png
sanguine look duck.sang --from front --from right --pick 384,200 -o b.png
sed 's/^  | paint(_bill/  | nudge(at=(9, -14, 27), d=1.2, r=6, mirror=x)\n&/' duck.sang > rounder.sang
sanguine look rounder.sang --before duck.sang --from front -o c.png
```

The second command prints which part is at that pixel, and the point on its skin. `nudge` then pushes the cheeks 1.2 mm out. The last picture shows before, after, and what moved.

## Skins drawn through points

For a shell, a hull or a car body, give a coarse grid of points and let `smooth=true` curve the surface through them:

```sanguine
units("mm")
def arch(x, w, h) = [(x, w * cos(rad(a)), h * sin(rad(a))) for a in [0, 45, 90, 135, 180]]
shell = sheet([arch(-60, 18, 10), arch(-30, 30, 26), arch(10, 34, 30), arch(60, 20, 12)], t=1.5, smooth=true)
  | cut(beam([(-20, -60, 14), (10, -60, 16), (12, -60, 22), (-16, -60, 21)], dir=(0, 1, 0), before=5, behind=40))
```

The four arches have five points each. `beam` cuts the window as it is seen from the front. `shift=-3` makes the same surface 3 mm further in, for a lining.

## Limbs, stems and feelers

- `form_cord(points, r)` is a round cord along a curve. Give one radius for each point to make it thinner at the end: `form_cord([(0,0,0), (0,-6,8), (0,-14,10)], [3, 2, 1])`.
- `form_limb(a, b, ra, rb)` is a straight limb between two balls.
- `form_cord(points, r, on=form)` lays the cord on the skin of a form. Cut it with a small `soft` for a mouth, a wrinkle or a vein.

The frog's leg is two cords, one for the thigh and one for the shin, joined softly to a foot with five toes. The toe is a function, `def toe(root, tip) = ...`, so ten toes cost one definition. The snail's shell is one cord with 77 points on a spiral. Its radius grows with every point.

## Skin

- `roughen(amount, size)` makes bumps. The snail's skin is `roughen(0.32, 1.7)`: bumps 0.32 mm high and 1.7 mm apart.
- `soak` in `mat()` lets light into the surface, as in skin, wax and leaves. The frog has `soak=0.5`.
- `paint(form, color, cover=0.35)` covers only in part, for faint marks.
- `paint(..., detail=0.1)` splits the triangles along the edge of the paint, until their sides are 0.1 long. Use it for thin lines and for the pupil of an eye.

A form for painting does not have to be part of the body. The bars on the frog's side are seven thin boxes. They colour the skin where they pass through it.

## Work in small steps

1. Start with the body only, at `fine = 3`, and look at it from all sides:

   ```bash
   sed 's/^fine = .*/fine = 3/' duck.sang > draft.sang
   sanguine render --scene --size 800 --out draft.png draft.sang
   ```

   ```text output
   OK [58.22ms] parts=2 unit=mm
   - duck: V=1076 F=2148 WT=ok NM=0 B=0 g=0 vol=20332.030 bbox=[-16.28,-29.95,0.14]..[16.31,24.84,39.45] size=[32.60,54.79,39.32]
   - eyes: V=1042 F=2076 WT=ok NM=0 B=0 g=0 vol=18.159 bbox=[-5.90,-22.22,31.20]..[5.90,-19.63,33.80] size=[11.79,2.59,2.59]
   diff: +duck (vol=20332.030); +eyes (vol=18.159)
   ```

2. Get the large shapes right first. No detail saves a wrong outline.
3. Add limbs, then the face, then paint.
4. Place a camera with `camera(eye, target, fov=)` and make a photo with few paths, such as `--paths 16`. Use 200 or more for a picture to show.
5. Set `fine = 1` for the last picture and the files.

A wide `soft` blurs small things. When a detail gets lost, join it later in the pipeline, with a smaller `soft`.

## The two whole animals

This draws both as drafts, which takes some seconds:

```bash
for name in frog snail; do
  sed 's/^fine = .*/fine = 3/' examples/$name.sang > $name.sang
  sanguine render --scene --mode photo --view camera --size 360x260 --paths 8 --out $name.png $name.sang | grep '^- ' | cut -d' ' -f1-5
done
```

```text output
- eyes: V=11650 F=23292 WT=ok
- frog: V=13395 F=26786 WT=ok
- leaf: V=1127 F=2250 WT=ok
- shell: V=8240 F=16476 WT=ok
- snail: V=2095 F=4186 WT=ok
```

Read the scripts from top to bottom. Each part has a comment that says what it is.

## Files

Soft shapes have no exact surfaces in STEP, so write `.glb` for the web and games, and `.3mf` or `.stl` for a printer. Both `.glb` and `.3mf` keep the paint, as a colour for each corner. `.stl` has no colours.

```bash
sanguine eval --scene --out duck.glb,duck.3mf duck.sang > /dev/null
ls duck.*
```

```text output
duck.3mf
duck.glb
duck.png
duck.sang
```

## See also

- [Make a character that moves, for a game](game-characters.md)
- `sanguine spec forms` explains all forms.
- [Exact parts for CAD](exact-cad.md) uses the same forms for machine parts.
