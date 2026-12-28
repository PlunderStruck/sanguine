# Export transparent materials to GLB

A material can let light through in two ways. `alpha` says how much of the surface is there at all. `transmission` says how much light goes through the material. This guide puts both next to each other, so you can see the difference and check what the file holds.

## Make the scene

Two white balls stand in front of two coloured bars. The colours and the gap between the bars show how much you see through each ball.

```sh
cat > transparency.sang <<'END'
alpha_only = sphere(1, at=(-1.35, 0, 0))
  | mat("alpha_only", color=(1, 1, 1), alpha=0.25, transmission=0, roughness=0.2)

transmission_only = sphere(1, at=(1.35, 0, 0))
  | mat("transmission_only", color=(1, 1, 1), alpha=1, transmission=0.6, roughness=0)

upper_marker = box(5.2, 0.25, 0.95, at=(0, 1.5, 0.5))
  | mat("upper_marker", color=(0.05, 0.7, 0.55))

lower_marker = box(5.2, 0.25, 0.95, at=(0, 1.5, -0.5))
  | mat("lower_marker", color=(0.95, 0.32, 0.08))
END
sanguine eval --scene --out transparency.glb --render front.png --view front --size 720 transparency.sang | grep -c 'WT=ok'
```

```text output
4
```

## Check the materials in the file

The first part of a GLB file is JSON. This reads it:

```python
import json
import struct
from pathlib import Path

data = Path("transparency.glb").read_bytes()
size, kind = struct.unpack_from("<I4s", data, 12)
assert kind == b"JSON"
gltf = json.loads(data[20:20 + size])
for m in gltf["materials"]:
    if m["name"] in ("alpha_only", "transmission_only"):
        print(m["name"], m["pbrMetallicRoughness"]["baseColorFactor"], m.get("alphaMode"), m.get("extensions"))
print(gltf["extensionsUsed"])
```

```text output
alpha_only [1.0, 1.0, 1.0, 0.25] BLEND None
transmission_only [1.0, 1.0, 1.0, 1.0] None {'KHR_materials_transmission': {'transmissionFactor': 0.6}}
['KHR_materials_transmission']
```

| Ball | Alpha of the base colour | `alphaMode` | `KHR_materials_transmission` |
| --- | ---: | --- | --- |
| left, `alpha_only` | 0.25 | `BLEND` | not there |
| right, `transmission_only` | 1 | not written, which means `OPAQUE` | `transmissionFactor` is 0.6 |

`OPAQUE` speaks only of alpha. A viewer that knows the extension still lets light through the right ball. A viewer that does not know it shows a solid white ball. Use `alpha` when you do not know which viewer people have.

## Compare the pictures

`front.png` is the quick preview. It mixes the colour of the ball with what is behind it, for `alpha` and for `transmission`. It does not bend the light.

A photo follows the light through the ball:

```sh
sanguine render --scene --mode photo --view front --size 360 --paths 32 --out photo.png transparency.sang | grep -c 'WT=ok'
```

```text output
4
```

In the photo the right ball works like solid glass and shows the bars upside down. `ior` sets how much the light bends. It is 1.5 when you do not give it, as in glass. The colour of glass is what comes through it once. A `roughness` above 0.05 makes frosted glass, which blurs what is behind it.

The left ball is only thin there: you see the bars straight through it, with a quarter of its white over them on the near side, and again on the far side.

For a hollow bulb or a bottle, model the wall. For example, cut a smaller ball out of the ball. A solid ball of glass is a lens.

These materials describe surfaces. They cannot show steam, smoke or fog.
