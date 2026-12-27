# Examples

Each script makes one whole model. Together they show most of what forms can do. The help text on them is `sanguine spec forms`.

| Script | What it is | Look here for |
|---|---|---|
| [hub.sang](hub.sang) | a hub with a fillet, bolt holes and a keyway, in ten lines | the shortest way to a machine part, STEP |
| [strawberry.sang](strawberry.sang) | a strawberry with 150 seeds, in under 20 lines | soft joints, things placed on a skin with `touch` |
| [macbook.sang](macbook.sang) | a 14-inch MacBook Pro to Apple's published size, with 78 keys, all ports and a lid that opens | outlines with a radius at each corner, letters, copies with `inst`, a painted screen |
| [bearing_block.sang](bearing_block.sang) | a cast housing with a 6206 ball bearing | true fillets, bosses, counterbores, holes, STEP |
| [planetary_gears.sang](planetary_gears.sang) | a sun, three planets and a ring of module 2 | involute teeth as arcs, play between the teeth |
| [screw_jar.sang](screw_jar.sang) | a jar and its lid for a 3D printer | a thread as a cord, room between parts that turn |
| [radial_engine.sang](radial_engine.sang) | a seven-cylinder radial aircraft engine on its stand | finned cylinders, a splined shaft, one cylinder used seven times |
| [jet_engine.sang](jet_engine.sang) | a turbofan at 1:9 with a quarter cut away | rows of twisted blades, a cut through a whole assembly |
| [robot_arm.sang](robot_arm.sang) | a six-axis robot arm that lifts a threaded plug | castings, joints that turn, a thread that fits |
| [quadcopter.sang](quadcopter.sang) | a folding camera drone | propellers with a real pitch, copies that are mirrored |
| [frog.sang](frog.sang) | a red-eyed tree frog | soft joints, cords as limbs, paint by form |
| [snail.sang](snail.sang) | a garden snail on a leaf | a spiral shell, wrinkles, veins laid on a skin |
| [octopus.sang](octopus.sang) | an octopus with 464 suckers | arms as cords that follow one rule, blotchy skin |
| [sea_turtle.sang](sea_turtle.sang) | a sea turtle | plates and scales placed on a skin and painted |
| [stag_beetle.sang](stag_beetle.sang) | a stag beetle | a hard glossy shell, fine lines, jointed legs |
| [chameleon.sang](chameleon.sang) | a chameleon on driftwood | bands of colour, feet that hold on to something |
| [shark.sang](shark.sang) | a great white shark on a stand | a streamlined body from one cord, rows of teeth |
| [dragon.sang](dragon.sang) | a sitting dragon | wings with thin skin, scales and spines along a curve |
| [sword.sang](sword.sang) | a longsword on a mossy stone | engraved signs that glow, a cut gem, stone and moss |
| [battle_axe.sang](battle_axe.sang) | a battle axe in a chopping block | inlaid lines, wood grain, bark |
| [blaster.sang](blaster.sang) | a ray pistol on its stand | glowing coils, cables, panels in two colours |
| [potion.sang](potion.sang) | a glowing potion in a bronze cage | thick glass with liquid and bubbles in it, wax, twine |

Every script but the two short ones has a line `fine = 1`. With `fine = 3` it draws about six times fewer triangles, which is quick enough for a draft. Every script also places its own camera. This makes the pictures you see here:

    sanguine render --scene --mode photo --view camera --size 740x520 --out frog.png examples/frog.sang

`--paths` sets how clean the picture is: 16 is enough for a draft, and these pictures took 256. For a model file, use `sanguine eval --scene --out block.step examples/bearing_block.sang`.

The scripts run in the tests, `pkg/script/examples_tests.blood`, where their sizes are measured.
