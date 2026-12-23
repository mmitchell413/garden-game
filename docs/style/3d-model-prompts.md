# 3D model prompts

Use the [model and material details](style-brief.md#model-and-material-details) when designing each asset and the [visual review](style-brief.md#visual-review) when checking it in the game.

Start from a picture whenever you can. Approve a flat-lit image first, then feed it to an image-to-3D tool such as Meshy or Tripo. The picture carries the style, and a bad design costs one image instead of a whole model.

**Whole plants are not on this list.** The game generates them from code so that they can grow, droop and ripen. Generate only the parts worth modeling, such as fruit and flower heads.

## Picture to feed an image-to-3D tool

Use the flat-light block from the [image prompts](image-prompts.md#flat-light-block), because dark shadows in the picture [can cause black patches](https://docs.meshy.ai/en/webapp/image-to-3d) on the model.

```
Stylized cartoon 3D game art: a single {object}, {materials}, {one sign of wear}, sized for a tiny garden gnome. Flat straight-on front view, whole object visible and centered, standing alone with clear space around it. Rounded, continuous forms with gently uneven edges, natural joins and selective hand-painted detail. Plain light grey background. Square 1:1 image.
```

For gnomes and anything with a different back, also make side and back views and upload them together if your tool and plan accept several views.

## Text-to-3D templates

Keep these to one or two sentences. [Meshy’s guide](https://docs.meshy.ai/en/webapp/guides/prompting) suggests subject, material, style, then technical limits, and warns against listing many materials.

**Tool or prop**

```
A {object} made of {material}, stylized storybook game prop, chunky rounded shapes, slightly uneven handmade edges, matte hand-painted finish, {one sign of wear}. Game-ready, clean edges, minimal geometry, single object, no base.
```

**Gnome**

```
A stout garden gnome, {age}, three heads tall without the hat, big hands, round nose, {hat shape} {hat color} hat, {clothing}, A-pose, empty hands. Stylized storybook game character, chunky rounded shapes, matte hand-painted finish, game-ready.
```

**Building or large structure**

```
A tiny {building} for garden gnomes, {main material} with {roof material}, slightly crooked, oversized door and windows, stylized storybook game asset, chunky rounded shapes, matte hand-painted finish. Game-ready, clean edges, no ground, no plants.
```

**Fruit or flower head**

```
A single {ripe tomato, pea pod, marigold bloom}, botanically accurate shape, simplified storybook style, smooth rounded forms, matte hand-painted finish. Game-ready, minimal geometry, no stem below the {calyx or flower base}, no leaves.
```

**Repainting an existing model**

```
Matte hand-painted storybook texture, {main color hex} {material}, broad simple color areas, slightly darker in the creases, faint brush marks, no shine, no painted light or shadow, no text.
```

**Leave out:** realistic, highly detailed, 4K, glossy, metallic, intricate, loose straps, grass base.

## Settings to start from

These triangle counts are starting targets for a desktop game with four players and many plants on screen. They have not been measured in the game yet.

| Asset | Triangles | Texture | Notes |
| --- | --- | --- | --- |
| Fruit or flower head | 100–600 | 512, shared | Repeated hundreds of times |
| Small decoration | 300–1,500 | 512 | Lantern, pot, birdbath |
| Held tool | 1,500–3,000 | 1024 | Seen close up in first person |
| Plot or support | 200–1,500 | 1024, tileable | Build from repeating pieces |
| Gnome | 6,000–12,000 | 2048 | A-pose, then rig |
| Cottage or shed | 5,000–15,000 | 2048 | Model the door separately |

In Meshy, choose Smart Topology for game assets. It accepts a target of [100 to 15,000 polygons](https://docs.meshy.ai/en/webapp/image-to-3d).

## Before a model goes into Godot

1. Export as GLB, which Godot imports directly.
2. Match the game’s scale, which is larger than life: one unit is about 19 cm, so a gnome is 1.6 units to the hat tip and a gnome’s trowel is about 0.5.
3. Put the origin at the base for objects that stand, and at the grip for held tools.
4. Apply rotation and scale, with up as +Y.
5. Remove hidden inner faces and check for holes.
6. Set the material to fully rough and non-metallic, or replace it with the game’s cartoon shader.
7. Look at it beside the gnome in both midday and dusk light.
