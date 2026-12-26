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
- Check the notes of every chime, and move them to one key.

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
