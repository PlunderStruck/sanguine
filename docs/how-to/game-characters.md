# Make a character that moves, for a game

This guide takes a model from a still figure to one file with bones, movements and few triangles. The same steps suit a person, an animal, a monster or a machine.

`sanguine spec rig` has the whole subject on one page. Agents read it with `inspect` and `{"topic": "rig"}`.

## Model it at rest

The figure looks towards `-y` and stands on `z=0`. Its left hand is on the `+x` side. The arms are a little away from the body, the legs apart. Hard things such as a hat, and things in the hand, are parts of their own:

```bash
cat > walker.sang <<'END'
units("cm")
fine = 2
_leg = form_join([form_limb((9,0,92),(10,-1,50),8,6), form_limb((10,-1,50),(11,2,10),6,4.5), form_egg(5.5,12,5, at=(11.5,-5,5))], soft=2)
_arm = form_join([form_limb((17,1,143),(40,2,130),6,4.5), form_limb((40,2,130),(62,0,118),4.5,3.5), form_egg(6,4,5, rot=(0,28,0), at=(68,-1,114))], soft=2)
body = form_join([form_egg(17,11,22, at=(0,0,126)), form_egg(15,11,14, at=(0,0,98)), form_limb((0,0,140),(0,0,160),6,6), form_ball(12, at=(0,-1,168))], soft=5)
  | add(_leg | mirror(x), soft=3) | add(_arm | mirror(x), soft=3) | cut(form_half(at=(0,0,0.5)))
  | mat("felt", (0.75,0.3,0.2), roughness=0.8) | mesh(tol=0.05*fine, smallest=1*fine)
hat = form_lathe([(0,0),(13,0),(9,3),(7,14),(0,16)], r=1) | stand((0,-1,177)) | mat("straw", (0.8,0.65,0.3)) | mesh(tol=0.05*fine, smallest=0.8*fine)
staff = form_rod(1.5, 150, top=1, bottom=1, at=(-70,-1,85)) | mat("wood", (0.35,0.2,0.1)) | mesh(tol=0.03*fine, smallest=0.6*fine)
END
```

## Give it bones

`human_bones` takes the joints of the left side, and the right side mirrors them. A joint lies inside the limb, in its middle. `bone` adds anything else. `held=true` is for a thing in a hand: the hand turns with it, so it never slips.

```bash
cat >> walker.sang <<'END'
human_bones(hips=(0,0,96), neck=(0,0,148), head=(0,0,157), top=(0,-1,180), shoulder=(17,1,143), elbow=(40,2,130), wrist=(62,0,118), hand=(72,-1,112), hip=(9,0,92), knee=(10,-1,50), ankle=(11,2,10), ball=(12,-11,3))
bone("Staff", [(-70,-1,114),(-70,-1,160)], parent="RightHand", held=true)
bind("hat", "Head")
bind("staff", "Staff")
END
sanguine look walker.sang --bones --from front --from 90,0 -o bones.png 2> /dev/null | grep -c 'outside the body\|near the skin' || true
```

```text output
0
```

The picture shows each bone, and which skin follows it. When a joint sits outside the body or near the skin, the answer names it and says where the middle is.

- **Parts without `bind()`** bend with the bones near them. The answer says what was guessed.
- **`bind("hat", "Head")`** holds a hard thing stiff.
- **`weight(bone, at=, r=, to=)`** corrects one place. `--weights LeftUpperArm` paints how much follows that bone.

## Pose it

A pose says which way bones point (`aim`), how they turn (`turn`) and where hands and feet must be (`reach`). A movement goes from pose to pose:

```bash
cat >> walker.sang <<'END'
_down = [("LeftUpperArm",(0.35,0,-1)), ("LeftLowerArm",(0.15,-0.3,-1)), ("RightUpperArm",(-0.3,-0.3,-1)), ("RightLowerArm",(-0.25,-1,-0.1)), ("Staff",(0,0,1))]
_feet = [("LeftFoot",(11,2,10)), ("RightFoot",(-11,2,10))]
pose("stand", aim=_down, reach=_feet)
pose("breathe", on="stand", move=(0,0,-0.6), turn=[("Chest",(-2,0,0))])
pose("step", on="stand", move=(0,0,-3), turn=[("Hips",(3,0,6)), ("Chest",(2,0,-12)), ("LeftFoot",(-15,0,0))], reach=[("LeftFoot",(10,-24,12)), ("RightFoot",(-10,26,14))])
pose("pass", on="stand", turn=[("Hips",(3,0,0))], reach=[("LeftFoot",(10,1,10)), ("RightFoot",(-10,6,24))])
pose("step_other", on="stand", move=(0,0,-3), turn=[("Hips",(3,0,-6)), ("Chest",(2,0,12)), ("RightFoot",(-15,0,0))], reach=[("RightFoot",(-10,-24,12)), ("LeftFoot",(10,26,14))])
pose("pass_other", on="stand", turn=[("Hips",(3,0,0))], reach=[("RightFoot",(-10,1,10)), ("LeftFoot",(10,6,24))])
animate("idle", [(0,"stand"),(1.5,"breathe"),(3,"stand")], loop=true)
animate("walk", [(0,"step"),(0.28,"pass"),(0.55,"step_other"),(0.83,"pass_other"),(1.1,"step")], loop=true)
game(faces=6000, texture=1024, lods=1)
END
sanguine look walker.sang --pose stand,step,pass --from 35,10 --from 160,10 -o poses.png > /dev/null 2>&1
sanguine look walker.sang --pose walk -o walk.png 2> /dev/null | tail -n 1
```

```text output
walk: a standing foot moves by (0, 98.6, 0) cm a second; it does not slide when the game moves the figure 98.58 cm a second the other way
```

`look` does not only show a pose. It also says what is wrong in it: skin that is pulled or folds, parts that run into each other or come apart, a wrist that bends too far, feet below the ground. For a movement it looks at twelve moments and names the worst one. `--strain` paints where the skin is stretched.

## Make it light

`game()` in the script says how light the version for the game is. `--game` shows it beside the full model:

```bash
sanguine look walker.sang --game --pose stand -o game.png 2> /dev/null | grep -o '^[a-z0-9]*: [0-9]* triangles'
sanguine eval --scene --game --out walker.glb walker.sang > /dev/null 2>&1
ls walker*.glb
```

```text output
game: 5999 triangles
lod1: 2399 triangles
walker.glb
walker_lod1.glb
```

All parts become one mesh, and fine detail, colours and small shadows go into its textures. Things that are held stay meshes of their own, so the game can take them away. `lods=` adds lighter versions for when the figure is far away. Where the light version looks worse, give that part more with `keep=[("head", 2)]`.

| For | Triangles |
| --- | --- |
| the main character | 15,000 to 30,000 |
| other characters | 5,000 to 10,000 |
| a thing | 500 to 3,000 |

Hair made with `hair()` is not taken along. Make the hair of a game character out of forms.

## Put it into a game

The GLB file holds the mesh, the skeleton, the textures and all movements. Godot, Unity (with a glTF package), Unreal and Blender open it.

- **Names:** the bones have the names of Godot's humanoid skeleton. Other engines map them in their import window.
- **Loops:** glTF files cannot say that a movement repeats. In Godot, end its name in `loop`, or switch it on in the import window.
- **Speed:** a walk stays on the spot. Move the figure at the speed that `look` tells, and its feet do not slide.

## See also

- [Make organic shapes](organic-shapes.md)
- [Bones, poses and movements](../reference/language-and-formats.md#bones-poses-and-movements)
- [Connect AI agents](connect-ai-agents.md)
