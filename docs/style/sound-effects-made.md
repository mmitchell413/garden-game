# The sound effects in the game

Made on December 26, 2026 with ElevenLabs sound effects (`eleven_text_to_sound_v3`), then finished
by `tools/sounds/finish_takes.py`. Prompt influence was 0.5, or 0.6 for footsteps, taps and second
tries. Loops had looping on. Four takes of each sound cost about 4 to 32 credits, a loop 37.

## What we learned

- Ask for the object, not only the feeling. "Mellow, not ringing" still gave a sharp stone. "A rock
  knocked against a big boulder, muffled" gave a low one.
- Coins, scissors and wicker come out piercing whatever the prompt says. Slow them down and soften
  the highs afterwards.
- "Bamboo water fountain" gives running water. Ask for the bamboo tube alone.
- Asking for "then silence" does not give a clean end. Cut it instead.
- "Warm, mellow, not sharp" turned chopping into a soft thud nobody noticed. A tool needs its bite: ask
  for the blade and the splitting wood, and level it with the other tools.
- Check the notes of every chime, and move them to one key. For "G then C" every take had wrong notes, so
  `cue_friend` is one clean C played twice, once lower.
- A bouncy "boing" comes out far too low unless the prompt says that the pitch rises.
- Very quiet actions fail: "rod cast" and "a nibble at the float" gave almost nothing. The cast is the net's
  swish, faster, and the bite is two small plops.

## Prompts

| Sound | Seconds | Prompt |
| --- | --- | --- |
| `dig` | 1 | Small hand trowel pushed once into loose damp garden soil, soft crunch then a light crumble of earth. Close-up, dry recording, soft and rounded. |
| `till` | 1 | Small garden hoe dragged once through loose crumbly soil, soft earthy scrape, a few clods settling. Close-up, dry recording, soft and rounded. |
| `plant` | 1 | Fingertips gently patting soft soil twice over a seed, muffled and warm. Close-up, dry recording, soft and rounded. |
| `water` | 1.5 | Gentle sprinkle from a small watering can onto leaves and soil, light soft patter of droplets. Close-up, dry recording. |
| `snip` (1 to 3) | 0.6 | Small garden shears snipping one green stem, single crisp soft snip. Close-up, dry recording, not harsh. |
| `snip` (4) | 0.5 | Small scissors cutting one soft leafy stem, single gentle snip, low and muted. Close-up, dry recording. |
| `pick` | 0.8 | Ripe fruit picked from a leafy plant, tiny soft stem snap and a brief rustle of leaves. Close-up, dry recording, gentle. |
| `pull` | 1 | Radish pulled out of damp soil, earthy give then a soft round pop and a few crumbs falling. Close-up, dry recording, gentle. |
| `basket` | 0.6 | One potato dropped gently into a basket, soft low round thump. Close-up, dry recording, warm. |
| `basket` (under it) | 0.8 | Small vegetable set down in a woven wicker basket, one soft knock and a faint wicker creak. Close-up, dry recording, warm. |
| `knock` | 0.6 | Small wooden board set down on soil, one warm hollow wooden knock. Close-up, dry recording, soft and rounded. |
| `chop` | 0.8 | One axe blow chopping into a firewood log, solid woody thock as the blade bites, with a short dry crackle of splitting wood fibers. Close-up, dry recording outdoors, satisfying, warm. |
| `chop` (under it) | 0.8 | Hatchet chopping wood, one single hit: crisp chop into a dry log, hollow wooden knock and a few small wood chips falling. Close-up, dry recording, pleasant, not metallic. |
| `crack` | 0.6 | One dull low thunk of a rock knocked against a big boulder, muffled, earthy, deep. Close-up, dry recording. |
| `crack` (under it) | 0.8 | Small stone chipped once with a little hammer, soft stony clack and a few pebbles falling. Close-up, dry recording, mellow, not ringing. |
| `brush` | 0.9 | Soft bristle brush sweeping lightly over paper, two short airy strokes. Close-up, dry recording. |
| `step_grass` | 0.5 | One single light footstep of a small soft leather boot on short grass, muffled. Close-up, dry recording, quiet and rounded. |
| `step_grass` (under it) | 0.5 | One single slow footstep in soft short grass, gentle grassy swish. Close-up, dry recording, quiet. |
| `step_stone` | 0.5 | One single light footstep of a small soft leather boot on flat garden stone, gentle tap. Close-up, dry recording, quiet and rounded. |
| `step_wood` | 0.5 | One single light footstep of a small soft leather boot on wooden boards, warm hollow thud. Close-up, dry recording, quiet and rounded. |
| `step_snow` | 0.5 | One single light footstep of a small boot in fresh powder snow, soft crunch. Close-up, dry recording, quiet and rounded. |
| `step_sand` | 0.5 | One single light footstep of a small boot on dry beach sand, soft grainy shuffle. Close-up, dry recording, quiet and rounded. |
| `page` | 0.7 | One page of a thick paper journal turning, soft papery swish. Close-up, dry recording, quiet and warm. |
| `tap` | 0.5 | One tiny soft tap of a fingertip on a small wooden box, short and warm. Close-up, dry recording, very quiet. |
| `dull` | 0.5 | One low dull muffled knock on a thick block of wood wrapped in felt. Close-up, dry recording, short and soft. |
| `coins` | 0.8 | A few small old copper coins dropping into a soft leather pouch, muted gentle clink. Close-up, dry recording, not bright. |
| `clink` | 2 | Small clay wind chime touched by a light breeze, two or three soft mellow notes fading away. |
| `rattle` | 1.5 | Seashell wind chime swaying gently, a few dry soft shell clicks. |
| `tock` | 0.8 | One hollow bamboo tube knocked once, single mellow wooden tock, short natural decay, dry, no water. |
| `drip` | 2 | One water drop falling into a deep stone well, round plop with a soft echo. |
| `door` | 1.6 | Small round wooden cottage door opening with a faint warm creak then closing with a soft wooden thud. Close-up, gentle. |
| `robin` | 2.5 | One European robin singing a short sweet phrase in a quiet garden, a little way off, soft and clear. |
| `songbird` | 1.8 | One small songbird chirping three or four gentle notes in a quiet garden, a little way off, not shrill. |
| `dove` | 3 | One wood pigeon cooing softly in a tree, low and mellow, a little way off in a quiet garden. |
| `owl` | 3.5 | One tawny owl hooting softly at night, far away, low and calm. |
| `gull` | 2.5 | One seagull calling two or three times, far away over the sea, soft and mellow, not harsh. |
| `bee` | 3 | One fuzzy bumblebee flying slowly past, low soft hum that comes near and fades away. |
| `frog` | 1.2 | One small pond frog croaking twice, soft and round, on a quiet night. |
| `meow` | 1 | One short soft friendly meow from a calm house cat, gentle and sweet. Close-up, dry recording. |
| `purr` | 3 | Contented cat purring, slow deep soft rumble. Close-up, dry recording. |
| `woof` | 0.8 | One single friendly low woof from a calm golden retriever, soft, round and warm, happy to see you, short. Close-up, dry recording outdoors, not loud, not aggressive. |
| `pant` | 2.5 | Happy golden retriever panting gently with its tongue out, soft breathy steady panting, content and relaxed. Close-up, dry recording, quiet, no barking, no wet slobber. |
| `sniff` | 1.6 | Dog sniffing the grass curiously, a few quick soft nose sniffs in and out. Close-up, dry recording, quiet and gentle. |
| `shake` | 1.4 | Fluffy long-haired dog shaking its whole body once, soft fast flapping of ears and fur, then stopping. Close-up, dry recording, gentle, no collar, no barking. |
| `sigh` | 1.8 | Large sleepy dog lying down and letting out one long contented sigh through its nose, soft low warm breath out. Close-up, dry recording, quiet and cozy. |
| `chirr` | 0.8 | Small friendly turtle making one short soft low chirr, a tiny round creaky hum, warm and content. Close-up, dry recording, quiet, cute, not a frog. |
| `huff` | 0.8 | Small box turtle pulling into its shell, one soft short breath of air puffed out, then a tiny hollow wooden tap as the shell closes. Close-up, dry recording, gentle, quiet, not a snake hiss. |
| `munch` | 1.4 | Small turtle slowly nibbling a crisp lettuce leaf, three soft gentle crunchy bites. Close-up, dry recording, quiet and cozy, no slurping, no wet mouth sounds. |
| `munch`, versions 1 and 4 | 1.4 | Three slow separate crunches of crisp lettuce, a small animal biting and chewing gently, crunch, crunch, crunch. Close-up dry studio recording, no background noise, no wet mouth sounds. |
| `chatter` | 1.1 | Small cute squirrel making five soft round clucking chirps, chuk chuk chuk, low pitched, mellow and friendly. Close-up, dry recording, not shrill, no hiss, not angry. |
| `nibble` | 1.3 | Squirrel nibbling a dry pinecone with tiny teeth, light quick crisp nibbles with small pauses. Close-up, dry recording, very quiet and cozy, no mouth sounds. |
| `scratch` | 1.2 | Foley of a rabbit digging in dirt, rapid repeated paw scrapes through crumbly garden soil, steady quick rhythm, eight scrapes. Close-up, dry, clear. |
| `quack` | 1.2 | Female mallard duck says two short soft quacks close together, quack quack, warm and low, then silence. Starts after a tiny pause. Close-up, dry recording, one duck only, friendly, not harsh. |
| `mutter` | 1.1 | One contented duck muttering quietly to itself while feeding, a low soft quick chuckle of tiny quacks. Close-up, dry recording, very quiet and cozy. |
| `flap` | 1.2 | Small duck standing up and flapping its wings five or six times, soft airy feathered wing beats, then still. Close-up, dry recording, gentle, no quacking, no water. |
| `voice` | 1.3 | Small friendly storybook gnome mumbling a short cheerful wordless greeting, warm gentle murmur, no real words. Close-up, dry recording. |
| `thunder` | 5 | Soft low thunder rolling far away behind hills, slow and cozy, no crack. |
| `cue_sprout` | 1.6 | Two soft rising kalimba notes, warm and simple, short game chime. |
| `cue_harvest` | 1.8 | Three gentle plucked nylon guitar notes, warm and pleased, short game reward chime. |
| `cue_discover` | 2 | Four soft rising celesta notes, gentle sparkle, warm and quiet, short discovery chime. |
| `cue_night` | 3 | Three slow falling felt piano notes, sleepy lullaby ending, soft and warm. |
| `loop_breeze` | 22 | Seamless ambience, light breeze through soft garden leaves, calm and even, no birds, no sudden sounds. |
| `loop_wind` | 22 | Seamless ambience, blustery wind through leafy trees, rounded slow gusts, cozy, no whistling, no birds. |
| `loop_rain` | 22 | Seamless ambience, gentle steady rain on big garden leaves, soft and sheltered, even volume, no thunder. |
| `loop_hail` | 22 | Seamless ambience, small soft hail pattering on leaves and netting, light and even, cozy, no thunder. |
| `loop_crickets` | 22 | Seamless ambience, slow soft crickets on a warm summer night, distant and mellow, not shrill, even volume. |
| `loop_sea` | 22 | Seamless ambience, small calm sea waves washing slowly on a sandy shore, soft and even, no gulls. |
| `plop` | 0.7 | One small cork float dropping into a still pond, single round soft plop. Close-up, dry recording. |
| `splash` | 1 | Small fish leaping out of a quiet pond, one light splash with a few droplets falling back. Close-up, soft, not harsh. |
| `cast`, `net` | 0.6 | Light cloth butterfly net swept once through the air, one soft airy swish. Close-up, dry recording, gentle. |
| `bounce` | 0.7 | Soft bouncy boing, a rubbery spring sound that rises in pitch, like a gnome hopping off a toadstool in a storybook game. Mid pitched, short, mellow and cute. |
| `hop` | 0.5 | Small light hop, one quick soft rustle of wool clothes and a gentle push off from grass. Close-up, dry recording, very quiet, no voice. |
| `shells` | 0.7 | Picking up a few small seashells from dry sand, two or three soft hollow shell clicks. Close-up, dry recording, gentle, not ringing. |
| `wool` | 0.6 | Tuft of fluffy sheep wool gently pulled free from a twig, one soft fuzzy tug. Close-up, dry recording, quiet and warm. |
| `moss` | 0.7 | Clump of damp moss peeled off a log by hand, one soft moist tearing sound. Close-up, dry recording, gentle and low. |
| `shutter` | 0.6 | Old wooden box camera shutter released once, soft mechanical click-clack. Close-up, dry recording, warm, quiet, not digital. |
| `compost` | 0.9 | Handful of loose crumbly compost scattered onto garden soil, soft pattering crumbs. Close-up, dry recording, earthy and gentle. |
| `honey` | 1.4 | Thick honey pouring slowly into a glass jar, low smooth gooey glug, soft and warm. Close-up, dry recording. |
| `gate` | 1 | Small wooden garden gate swinging open once, soft low wooden creak of an old hinge. Close-up, dry recording, gentle, not squeaky. |
| `creak` | 0.8 | Old wooden rocking chair tipping once on floorboards, one soft low woody creak. Close-up, dry recording, cozy, quiet. |
| `rope` | 0.9 | Rope of a garden swing straining gently on a wooden beam, one slow soft rope creak. Close-up, dry recording, low and quiet. |
| `mailbox` | 0.9 | Lid of a small wooden mailbox lifted and paper letter slid out, soft wooden clack then a papery rustle. Close-up, dry recording, warm. |
| `cue_friend` | 1.4 | Two soft kalimba notes rising, G then C in C major, a warm friendly hello chime, mellow and short with a gentle fade. No other instruments. |
| `loop_brook` | 22 | Small shallow garden brook babbling gently over pebbles, soft rounded gurgles, calm and steady. Close by, no birds, no wind. |
| `loop_pond` | 22 | Still garden pond at the water's edge, tiny slow ripples lapping softly against a grassy bank, very quiet and peaceful. No birds, no wind. |
| `loop_trickle` | 22 | Small stone garden fountain, a thin trickle of water falling into a shallow bowl, soft and steady, soothing. Close-up, dry recording, not splashy. |
| `loop_fire` | 22 | Small cozy campfire burning low, soft warm crackle and gentle flutter of flames, a few quiet pops, steady. Close-up, no loud snaps. |
| `loop_hive` | 22 | Low soft hum of a contented honeybee hive, many small bees murmuring together, warm and steady, far from alarming. |

Lessons from the companions: a first wording full of "soft", "gentle" and "quiet" gave squeaky chirps, a cut-off quack and digging that was only hiss. Saying what is heard and how often ("quack quack", "eight scrapes", "foley of") fixed all three.

## Instrument notes

Made on December 29, 2026, four takes each, about 100 credits with the second tries. The game plays every
note of an instrument from one recorded C, so `finish_takes.py` brings each to an exact pitch. "One single
note, middle C, no melody" gave a usable C nearly every time, except for the music box, which came out one
or two octaves high until the prompt described a kalimba. Held notes (fiddle, organ) are cut in the game
when their beat is over. Without that, real bow strokes smear into each other.

| Sound | Seconds | Prompt |
| --- | --- | --- |
| `note_fiddle` | 2 | One single long violin note, middle C, one smooth slow bow stroke on a warm old folk fiddle, gentle vibrato, steady pitch. Close-up, dry recording, solo, no melody, no other notes. |
| `note_box` | 2.5 | Kalimba-like music box tine, single note C5, plucked once, bright metal overtones over a warm wooden box, long gentle fade. Close-up, dry recording, one note only. |
| `note_box` (under it) | 2.5 | One single music box note, C, one steel tooth plucked once, sweet and delicate, ringing and fading away naturally. Close-up, dry recording, no melody, no other notes, no winding. |
| `note_organ` | 2 | One single held note, middle C, on a small old pump organ, harmonium reeds, warm and round, steady pitch, then released. Close-up, dry recording, one key only, no chord, no melody. |
| `note_drum` | 1.5 | One single hit on a wooden tongue drum with a soft rubber mallet, middle C, warm hollow round note that hums and fades. Close-up, dry recording, one stroke only. |
| `note_wood` | 1.5 | One single marimba note, middle C, a wooden xylophone bar struck once with a soft mallet, warm, woody, clear pitch, short natural decay. Close-up, dry recording, one note only. |
| `note_pipe` | 2 | One single pan flute note, middle C, soft breathy puff across the top of a bamboo pipe, mellow and steady pitch, gentle ending. Close-up, dry recording, solo, one note only, no melody. |
