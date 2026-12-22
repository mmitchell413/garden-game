# Sound and music prompts

Ask for one sound at a time and describe only what can be heard. Layer sounds together in the game. These templates fit ElevenLabs sound effects, which [allow up to 450 characters and 30 seconds](https://elevenlabs.io/docs/eleven-creative/playground/sound-effects.md) per prompt and can make seamless loops.

## Sound block

Add this to the end of every sound effect except loops and voices.

```
Close-up, dry recording, no echo, soft and rounded, natural, no music, no voices.
```

## Tools and garden actions

```
{Small tool} {single action} {material and condition}, {first sound} then {how it settles}. {Sound block}
```

| Sound | Filled prompt, before the sound block | Length |
| --- | --- | --- |
| Dig with trowel | Small hand trowel pushed once into loose damp garden soil, soft crunch then a light crumble of earth. | 1 s |
| Till with hoe | Small hoe dragged once through dry crumbly soil, gritty scrape then loose clods settling. | 1 s |
| Plant a seed | One tiny seed dropped into soft soil, faint tick then fingertips patting earth twice. | 1.5 s |
| Prune | Small garden shears snipping one green stem, crisp soft snip then a leaf brushing down. | 1 s |
| Pick a tomato | Ripe tomato twisted gently off the vine, small stem snap then leaves rustling back. | 1 s |
| Pull a radish | Root vegetable eased out of damp soil, slow earthy give then a soft pop and crumbs falling. | 1.5 s |
| Water from a can | Gentle sprinkle from a small tin watering can onto leaves and soil, steady light patter. | 4 s, loop |
| Put in basket | Small vegetable set down in a woven willow basket, soft knock and a wicker creak. | 1 s |
| Place a plank | Small wooden board set down on soil, warm hollow knock. | 1 s |

Make at least four versions of anything the player repeats, and vary pitch by a few percent in the game.

**Always set the length.** A test of the trowel prompt with no length set came back as a quiet three-second clip with several bursts of sound and a short silence at the start. Set about one second, then trim and raise the level.

## Footsteps

```
One single footstep of a small leather boot on {short grass, bark chips, gravel, flat stone, wooden boards, fresh snow}, light weight, soft heel then toe. {Sound block}
```

## Ambience loops

```
Seamless ambient loop, {place} at {time of day} in {season}. {Main steady sound}, {second quiet sound}, occasional {small detail} in the distance. Calm, spacious, even volume, no sudden sounds, no music, no voices, no traffic.
```

| Loop | Main | Second | Detail |
| --- | --- | --- | --- |
| Spring dawn | Soft breeze in new leaves | Layered songbirds | Bumblebee passing |
| Summer noon | Warm still air, bees | Dry grass rustle | Wood pigeon |
| Summer night | Slow crickets | Light air in leaves | Owl, once |
| Autumn dusk | Wind through dry leaves | Leaves skittering | Robin song |
| Winter day | Very soft wind | Near silence | Snow slipping off a branch |
| Rain in the garden | Steady rain on big leaves | Drips into a wooden barrel | Low far thunder, rarely |

Use 20 to 30 seconds with looping on. Keep birds and insects as separate short sounds where possible, so the loop does not give itself away.

## Weather

```
{Weather} heard from under a large leaf in a garden, {main sound}, {surface it lands on}. Cozy and sheltered, not threatening, even volume, no music, no voices.
```

Hail is the one to watch: ask for “small soft hail pattering on leaves and netting”, because “hailstorm” is likely to sound violent.

## Interface

```
Very short soft {paper, wood, wool or seed} sound for {opening a journal, turning a page, choosing an item, going back}, {one detail}. Quiet, warm, no electronic tone. {Sound block}
```

For “not possible”, use one dull wooden tap. Avoid buzzers.

## Gnome voices

```
One short wordless vocal from a small {warm, creaky, bright or sleepy} {older or younger} gnome, {humming thoughtfully, pleased mumble, surprised little oh, friendly greeting}. No real words, gentle, close-up, dry, no music.
```

Give each neighbor three to six of these per mood, all from one voice.

## Music

Describe instruments, tempo and shape rather than the picture on screen. Set the length and turn vocals off in the tool’s own settings when it has them.

```
Instrumental, cozy acoustic chamber folk, {tempo} BPM, {key}. {Lead instrument} plays a simple, singable melody over {soft accompaniment}, with {one light color}. Sparse, warm, unhurried, plenty of space between phrases, small dynamic range, close intimate recording. Begins softly and ends on a gentle unresolved chord. No vocals, no drum kit, no synths, no big build.
```

| Cue | Tempo | Key | Lead | Accompaniment | Color |
| --- | --- | --- | --- | --- | --- |
| Title | 66 | F major | Clarinet | Nylon guitar | Felt piano |
| Spring morning | 76 | G major | Nylon guitar | Plucked double bass | Kalimba |
| Summer afternoon | 70 | D major | Clarinet | Nylon guitar | Soft shaker |
| Autumn evening | 64 | B-flat major | Felt piano | Cello | Clarinet |
| Winter day | 60 | E-flat major | Felt piano | Long soft strings | Celesta |
| Market | 84 | C major | Accordion | Guitar and bass | Hand percussion |
| Night | 60 | F major | Kalimba | Low felt piano | None |

Play each piece once, then leave two to four minutes of garden sound before the next.

### Short musical cues

```
Tiny musical cue, {number} notes on {kalimba, plucked guitar or celesta}, {rising or settling}, soft attack, natural fade, under two seconds, no other instruments.
```

| Cue | Notes |
| --- | --- |
| New sprout | Two rising, kalimba |
| Harvest | Three settling, plucked guitar |
| New plant discovered | Four rising, celesta |
| Good night | Three slow and settling, felt piano |

## Finishing sounds for the game

1. Trim silence from the start, so the sound lands with the action.
2. Match loudness across a set by ear, with ambience well below actions.
3. Save short effects as WAV and long loops or music as OGG. Godot reads both.
4. Set loop points in Godot’s import settings.
5. Note the prompt and tool beside each file, so that a matching version can be made later.
