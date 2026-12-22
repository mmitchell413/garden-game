# Image prompts

These templates are for making new prompts in ChatGPT or Flux. Build each one in this order: the opening line, a template from this page, then the style block. Replace the words in `{braces}` and leave the rest alone, so that everything looks like one game.

**Make one key art image first.** Once you like it, attach it as a reference to every later prompt and add: “Match the style of the attached image. Do not copy its scene.” A reference holds the look steadier than words do.

|  | ChatGPT | Flux |
| --- | --- | --- |
| Image shape | Write it in the prompt, such as “wide 16:9 image” | Choose it in the tool’s settings |
| Unwanted things | Add the avoid line below if needed | [Not supported](https://docs.bfl.ai/guides/prompting_guide_flux2), so describe what you do want |
| Reference image | Attach it and say what it is for: style, character or layout | Attach it and call it “image 1” |
| Fixing a result | Reply with one change and [say what must stay the same](https://developers.openai.com/api/docs/guides/image-prompting?model=gpt-image-2.6) | Edit the prompt, or send the result back as image 1 with one change |
| Exact colors | Name the color, and add the hex code if it drifts | Tie a hex code to one object, such as “hat in color #C8473A” |

## Opening line

```
Stylized cartoon 3D game art with toon shading:
```

## Style block

```
Big smooth rounded shapes, flat matte color like gouache paint, very little surface texture. Two-step shading, warm plum shadows, thin warm rim light. Plants keep their true leaf shape and growth habit. Muted greens, honey wood, cream and terracotta, brightest color on {fruit, flowers or hats}. Sharp focus throughout, uncluttered, calm mood.
```

## Avoid line, ChatGPT only

Add this to the end when a result looks too realistic or too busy. Leave it out in Flux.

```
Avoid: photorealism, realistic textures, individual moss or soil grains, felt or clay material, depth-of-field blur, glossy plastic, thick black outlines, neon color, harsh contrast, clutter, text, logos, watermark.
```

## Flat-light block

Use this in place of the style block for textures, and for any picture that will be turned into a 3D model. The game adds its own light, so shadows painted into the picture would show up twice.

```
Big smooth rounded shapes with slightly uneven handmade edges, flat matte color like gouache paint, very little surface texture. Completely even, diffuse, shadowless lighting from all sides. Muted natural palette.
```

## Scenes

### Key art or garden map

```
{map name and landscape} in {season}, seen from the eye level of a tiny garden gnome. {Two or three plants} tower in front. {Plot type, path or structure} in the middle, with {landmark} behind. {Time of day} light, {weather}, {one small sign of life}. Wide 16:9 image.
```

| Map | Landscape and landmark |
| --- | --- |
| Cottage Hollow | Gentle green hollow, small stone cottage with a mossy roof, round pond |
| Prairie Rise | Open golden grassland under a huge sky, weathered windmill |
| Mossy Wood | Damp fern glade under tall trees, stream over smooth stones |
| Seaside Terrace | Dry-stone terraces above a calm sea, whitewashed potting shed |
| Alpine Ledge | Rocky meadow shelf, snowy peaks, small timber hut |
| Lagoon Isle | Palm-shaded clearing beside a still lagoon, bamboo shelter |

### One place, four seasons

```
Four panels in a 2x2 grid showing exactly the same view of {place}, same camera, same objects. Top left spring: fresh moss greens and pale blossom. Top right summer: deep greens and warm haze. Bottom left autumn: amber trees, russet hedges, low golden light. Bottom right winter: cream snow, slate blue shadows, bare branches. Only plants, light and weather change.
```

## Plants

### Growth stages

```
one {plant, with Latin name}, shown at six growth stages in a row from left to right on a plain cream background, with the soil at the same height throughout: sprout with seed leaves, young plant, mature plant, flowering, ripe, past its best. Leaves: {leaf shape and edge}. Habit: {how it grows}. Flowers: {shape and color}. Harvest: {fruit, root or leaf}. Clear side view, true relative size, plain unlabeled background. Wide 16:9 image.
```

### Health states

```
the same mature {plant, with Latin name}, shown four times in a row at the same angle and size on a plain, unlabeled cream background. First: healthy and upright. Second: thirsty, leaves and stems drooping, color slightly dull. Third: unwell, lower leaves turning yellow. Fourth: frosted, blue-white edges on limp leaves. Every plant looks gentle and able to recover. Wide 16:9 image.
```

### Words for the first five plants

| Plant | Leaves | Habit | Flowers | Harvest |
| --- | --- | --- | --- | --- |
| Radish (*Raphanus sativus*) | Lobed, slightly bristly, larger rounded tip | Low rosette | Small, four petals, white to pale pink, only when bolting | Round red root at the soil line |
| Leaf lettuce (*Lactuca sativa*) | Soft, ruffled, fresh green | Loose open rosette | Small yellow heads on a tall stalk, only when bolting | Whole ruffled leaves |
| Pea (*Pisum sativum*) | Paired smooth ovals ending in curling tendrils, with large leafy collars at the stem | Climbs a trellis | White, butterfly-shaped | Plump hanging green pods |
| Tomato (*Solanum lycopersicum*) | Divided leaflets with toothed edges on hairy stems | Tall, tied to a stake | Small yellow stars with swept-back petals | Clusters ripening from green to red |
| French marigold (*Tagetes patula*) | Fine, feathery, deep green | Low bushy mound | Layered ruffled blooms, orange and rust | Whole flower heads |

For other species, copy leaf, habit and flower details from a seed catalog or extension guide before generating. Image tools often draw a generic leaf when the prompt gives only a plant name.

## Gnomes

```
Full-body character of a garden gnome, {age and one personality word}, {job: market keeper, seed seller, builder, weather-watcher or player}. About three heads tall without the hat, stout, big hands, round nose, small bright eyes. {Hair or beard}. {Hat shape} in {hat color}, {clothing in wool, linen or leather} with visible mending, carrying {one object}. Relaxed standing pose, small kind expression. Plain cream background.
```

**Turnaround, once a design is chosen:** attach the chosen picture and use the flat-light block.

```
turnaround of the gnome in the attached image: front, side and back views in a row, all the same height, arms held slightly away from the body, hands open and empty, neutral expression, flat straight-on camera. Same face, hat, clothes and colors in every view. Plain light grey background. Wide 16:9 image.
```

## Tools, structures and decorations

```
Single {object}, sized for a gnome 30 cm tall, made of {one or two materials}, with {one sign of repair or wear}. {Tier: plain and well-worn, sturdy and cared-for, or finely crafted}. Three-quarter view, whole object in frame, centered on a plain cream background.
```

## Textures

Use the flat-light block.

```
seamless tileable square texture of {surface: dry crumbly garden soil, wet dark soil, honey oak planks, mossy stone, corrugated metal, bark path}, seen straight from above. The surface fills the whole frame with evenly spread, evenly sized detail, and opposite edges match. Main color {hex from the palette}. Square 1:1 image.
```

## Icons and interface

```
Game icon of {object}, one object only, bold clear silhouette readable at 48 pixels, slight three-quarter tilt, centered with a margin, transparent background. Hand-painted, two or three color areas.
```

```
blank seed packet for {plant}, front view, cream uncoated paper with softly worn corners. One gouache-style painting of the {harvest or flower} fills the upper two thirds. The lower third is smooth empty cream paper. Border of {small motif}. Tall 2:3 image.
```

Add all lettering in the game itself. It stays sharp, and it can be translated.

## Worked example

This is the exact prompt behind [the key art](key-art-reference.png). It was made with an OpenAI image model, gpt-image-2.5-sunburst, so ChatGPT is the closer match for repeating it. It is longer than the templates and includes an avoid list, so use the concept art prompts for Flux.

```
In-game screenshot from a stylized cartoon 3D gardening game with toon shading. Simple low-detail models: big smooth rounded shapes, few and oversized leaves, slightly uneven handmade edges. Flat matte color areas like gouache paint, almost no surface texture. Two clear shading steps, light and shadow, with warm plum-tinted shadows and a thin warm rim light. Plants keep their true leaf shape, branching and growth habit, drawn as clear readable forms. Muted natural greens, honey wood, cream and terracotta, with saturated color only on ripe fruit, flowers and gnome hats. Everything in sharp focus.

Scene: wide view of a cottage vegetable garden in early summer, seen from the eye level of a garden gnome 30 cm tall. In front: a low wooden-sided bed of dark soil with round red radishes under lobed leaves and ruffled lettuce rosettes, and staked tomato plants with toothed divided leaves towering overhead, a few fruits ripe. Middle: a stepping-stone path where one garden gnome in a brick-red pointed hat waters the bed with a small dented tin watering can. Behind: a small stone cottage with a mossy roof, a round pond and soft hills. Mid-morning light, clear sky, a few drifting pollen specks. Calm and unhurried mood, uncluttered, with open space.

Avoid: photorealism, realistic textures, individual moss or soil grains, felt or clay material, depth-of-field blur, glossy plastic, thick black outlines, neon color, harsh contrast, clutter, text, logos, watermark.
```
