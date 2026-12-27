class_name Fauna
extends RefCounted
## The animals that wander through the gardens on their own business. Nobody can pick them up or
## press a button on them: you watch, and a good photograph puts them in the journal.
##
## Who comes follows from the garden, the day and the chance of each animal, so every player's
## computer agrees and one morning is the same for all friends. Where they go is up to
## src/world/roamer.gd, and how they move to src/world/fauna_model.gd.

const SPRING := GardenCalendar.Season.SPRING
const SUMMER := GardenCalendar.Season.SUMMER
const AUTUMN := GardenCalendar.Season.AUTUMN
const WINTER := GardenCalendar.Season.WINTER

enum Rarity { COMMON, UNCOMMON, RARE, VERY_RARE }
const RARITIES: Array[String] = ["Common", "Uncommon", "Rare", "Very rare"]
## The chance that an animal comes on a day in its season.
const CHANCES: Array[float] = [0.60, 0.25, 0.08, 0.025]
## There is always somebody about.
const FEWEST := 3
const BIRD := "bird"
const MAMMAL := "mammal"
const BUG := "bug"
## Frogs and salamanders, snakes and turtles.
const REPTILE := "reptile"
## What stays under water.
const SWIMMER := "swimmer"
## How near a photographer has to be, in metres as the camera shows them.
const RANGES := {BIRD: 8.0, MAMMAL: 7.0, BUG: 3.0, REPTILE: 5.0, SWIMMER: 6.0}
const LARGE_RANGE := 12.0

## For each animal:
##   homes    garden -> the kinds of places it keeps to there, see haunts.gd. A place with the
##            name of a part of the garden that has a gate waits until the gate is open
##   seasons  empty for all year
##   hours    pairs of hours between which it is about
##   way      how it spends its time, see roamer.gd
##   tall     how high it stands, and "long" how long it is, for the camera
##   where    said in the journal, and "clue" before anybody has photographed it
## The rest is how it moves, see fauna_model.gd.
const KINDS := {
	# --- Birds ---
	"buzzard": {"name": "Common buzzard", "latin": "Buteo buteo", "group": BIRD, "rarity": Rarity.UNCOMMON,
		"homes": {"hollow": ["branches"]}, "seasons": [], "hours": [[9.0, 17.5]], "way": "soar",
		"tall": 1.5, "is_large": true, "speed": 5.5, "beat": 2.4, "sweep": 30.0, "dihedral": 13.0, "turns": 80.0, "stride": 0.5,
		"where": "High over the garden, and on tall branches", "clue": "Wide wings turn slowly under the clouds",
		"fact": "It finds a column of warm air and rides it up in circles, hardly moving a wing.",
		"more": "It looks grand, but earthworms are a good part of its dinner."},
	"tawny_owl": {"name": "Tawny owl", "latin": "Strix aluco", "group": BIRD, "rarity": Rarity.UNCOMMON,
		"homes": {"hollow": ["wood", "branches"]}, "seasons": [], "hours": [[18.5, 24.0]], "way": "perch",
		"tall": 1.25, "is_large": true, "speed": 4.0, "beat": 1.9, "sweep": 34.0, "turns": 130.0, "tilts": true, "stride": 0.4, "rest": 24.0,
		"where": "In the trees after dark", "clue": "Two dark eyes watch from a bough at dusk",
		"fact": "Twit twoo is two owls. One calls ke-wick, and the other answers with a long hoot.",
		"more": "It learns every perch in its own patch of wood, and stays there all its life."},
	"barn_owl": {"name": "Barn owl", "latin": "Tyto alba", "group": BIRD, "rarity": Rarity.RARE,
		"homes": {"hollow": ["meadow"]}, "seasons": [], "hours": [[17.0, 22.5]], "way": "quarter",
		"tall": 1.2, "is_large": true, "speed": 2.9, "beat": 2.0, "sweep": 36.0, "turns": 120.0, "tilts": true, "stride": 0.4, "rest": 14.0,
		"where": "Low over the water meadow at dusk", "clue": "A pale shape floats over the long grass",
		"fact": "Its face is a dish that gathers sound. It can catch a vole in the dark by ear.",
		"more": "Soft fringes on its feathers make it almost silent, but they soak through in the rain."},
	"little_owl": {"name": "Little owl", "latin": "Athene noctua", "group": BIRD, "rarity": Rarity.UNCOMMON,
		"homes": {"hollow": ["orchard"]}, "seasons": [], "hours": [[7.0, 10.0], [16.0, 22.0]], "way": "perch",
		"tall": 0.74, "speed": 4.6, "beat": 4.2, "sweep": 42.0, "turns": 110.0, "bob": 9.0, "tilts": true, "stride": 0.3, "rest": 16.0,
		"where": "On posts and boughs in the old orchard", "clue": "Yellow eyes look down from an old branch",
		"fact": "It hunts beetles and worms, often by day, and nests in holes in old fruit trees.",
		"more": "It bobs up and down when something puzzles it."},
	"grey_heron": {"name": "Grey heron", "latin": "Ardea cinerea", "group": BIRD, "rarity": Rarity.RARE,
		"homes": {"hollow": ["pond", "meadow_stream"]}, "seasons": [], "hours": [[6.0, 11.0], [15.5, 20.0]], "way": "wade",
		"tall": 2.7, "is_large": true, "speed": 4.2, "beat": 1.5, "sweep": 32.0, "trails": true, "stride": 0.95, "pace": 0.42, "stoop": 8.0, "bow": 10.0, "acts": [&"fish", &"look", &"fish"],
		"where": "At the edge of the pond", "clue": "Something tall and gray stands very still by the water",
		"fact": "It waits like a post until a fish forgets about it. Then the folded neck shoots out.",
		"more": "It flies with its neck tucked in and its legs trailing, which tells it from a crane."},
	"great_spotted_woodpecker": {"name": "Great spotted woodpecker", "latin": "Dendrocopos major", "group": BIRD, "rarity": Rarity.COMMON,
		"homes": {"hollow": ["trunks"]}, "seasons": [], "hours": [[6.5, 18.5]], "way": "trunks",
		"tall": 0.72, "speed": 5.0, "beat": 5.5, "sweep": 46.0, "bounding": true, "reach": 62.0, "stride": 0.18, "hops": true, "acts": [&"drum", &"peck", &"look", &"peck"],
		"where": "Up and down the trunks of big trees", "clue": "Something is knocking on wood",
		"fact": "It drums to be heard, not to eat: ten or more blows in less than a second.",
		"more": "Two toes point forward and two back, and stiff tail feathers prop it up like a stool."},
	"green_woodpecker": {"name": "European green woodpecker", "latin": "Picus viridis", "group": BIRD, "rarity": Rarity.UNCOMMON,
		"homes": {"hollow": ["grass", "trunks"]}, "seasons": [], "hours": [[7.0, 17.5]], "way": "ground",
		"tall": 0.97, "speed": 5.2, "beat": 4.6, "sweep": 44.0, "bounding": true, "reach": 62.0, "stride": 0.32, "pace": 0.55, "hops": true, "stoop": 26.0, "acts": [&"probe", &"look", &"probe"],
		"where": "On short grass near the lawn, then on a trunk", "clue": "Somebody laughs out loud and flies off in bounces",
		"fact": "It would rather eat ants than knock on wood. Its sticky tongue reaches far down into a nest.",
		"more": "When its long tongue is not out, it lies curled right around the back of the skull."},
	"fieldfare": {"name": "Fieldfare", "latin": "Turdus pilaris", "group": BIRD, "rarity": Rarity.COMMON,
		"homes": {"hollow": ["orchard"]}, "seasons": [AUTUMN, WINTER], "hours": [[7.0, 17.0]], "way": "ground", "count": 3,
		"tall": 0.9, "speed": 5.0, "beat": 5.0, "sweep": 44.0, "stride": 0.3, "pace": 0.8, "hops": true, "stoop": 24.0, "acts": [&"eat", &"look", &"eat"],
		"where": "Under the trees of the old orchard", "clue": "A gray-headed thrush guards the last apples",
		"fact": "It comes from the far north for the winter, and loves a fallen apple.",
		"more": "A flock of them can drive off a hawk, all chattering at once."},
	"bullfinch": {"name": "Eurasian bullfinch", "latin": "Pyrrhula pyrrhula", "group": BIRD, "rarity": Rarity.UNCOMMON,
		"homes": {"hollow": ["orchard"]}, "seasons": [WINTER, SPRING], "hours": [[7.5, 17.0]], "way": "perch", "count": 2,
		"tall": 0.7, "speed": 4.4, "beat": 7.0, "sweep": 46.0, "bounding": true, "stride": 0.2, "rest": 9.0, "acts": [&"look", &"eat", &"preen"], "stoop": 12.0,
		"where": "On the boughs of the old orchard", "clue": "A rosy bird nibbles at the buds",
		"fact": "It nips fruit buds off one after another, and growers have grumbled about it for centuries.",
		"more": "A pair stays together all year, and calls softly to keep in touch."},
	"nightingale": {"name": "Common nightingale", "latin": "Luscinia megarhynchos", "group": BIRD, "rarity": Rarity.UNCOMMON,
		"homes": {"hollow": ["wood"]}, "seasons": [SPRING, SUMMER], "hours": [[6.0, 10.0], [18.0, 24.0]], "way": "perch",
		"tall": 0.69, "speed": 4.4, "beat": 7.0, "sweep": 46.0, "stride": 0.2, "rest": 15.0, "wags": 1.0, "acts": [&"sing", &"sing", &"look"],
		"where": "On the boughs of the hazel wood", "clue": "A plain brown bird sings as if nobody were listening",
		"fact": "It knows well over a hundred phrases, and sings them by night as well as by day.",
		"more": "It winters in Africa, and comes back to thick, freshly grown hazel."},
	"treecreeper": {"name": "Eurasian treecreeper", "latin": "Certhia familiaris", "group": BIRD, "rarity": Rarity.COMMON,
		"homes": {"hollow": ["wood", "trunks"]}, "seasons": [AUTUMN, WINTER], "hours": [[7.0, 17.0]], "way": "trunks",
		"tall": 0.6, "speed": 4.0, "beat": 7.5, "sweep": 46.0, "reach": 60.0, "stride": 0.12, "hops": true, "spirals": true, "acts": [&"peck", &"look"], "rest": 2.6,
		"where": "On trunks, from the foot to the crown", "clue": "A small brown bird goes round and round a trunk",
		"fact": "It climbs one trunk to the top, flies to the foot of the next, and starts again.",
		"more": "On cold nights several huddle together in one crack in the bark."},
	"snipe": {"name": "Common snipe", "latin": "Gallinago gallinago", "group": BIRD, "rarity": Rarity.UNCOMMON,
		"homes": {"hollow": ["meadow_stream"]}, "seasons": [AUTUMN, WINTER], "hours": [[6.0, 11.0], [15.0, 20.0]], "way": "ground",
		"tall": 0.82, "speed": 6.0, "beat": 7.0, "sweep": 44.0, "stride": 0.26, "pace": 0.35, "stoop": 22.0, "bow": 42.0, "acts": [&"probe", &"probe", &"look"],
		"where": "In the wet grass by the stream", "clue": "A striped bird is hiding in plain sight",
		"fact": "The tip of its long bill can feel a worm in the mud, and open to take it while the rest stays shut.",
		"more": "In spring it dives with its tail spread, and the outer feathers hum."},
	"red_tailed_hawk": {"name": "Red-tailed hawk", "latin": "Buteo jamaicensis", "group": BIRD, "rarity": Rarity.COMMON,
		"homes": {"prairie": ["branches", "posts", "hill"]}, "seasons": [], "hours": [[9.0, 17.5]], "way": "soar",
		"tall": 1.5, "is_large": true, "speed": 5.5, "beat": 2.3, "sweep": 30.0, "dihedral": 11.0, "turns": 85.0, "stride": 0.5,
		"where": "High over the prairie, and on posts and lone trees", "clue": "A brick red tail turns in the sun",
		"fact": "Its hoarse scream is so good that films often use it for an eagle.",
		"more": "A young one has a brown, banded tail. The red comes in with its second coat of feathers."},
	"burrowing_owl": {"name": "Burrowing owl", "latin": "Athene cunicularia", "group": BIRD, "rarity": Rarity.UNCOMMON,
		"homes": {"prairie": ["tallgrass"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[6.0, 12.0], [15.0, 21.0]], "way": "doorstep", "den": "burrow",
		"tall": 0.80, "speed": 4.4, "beat": 4.2, "sweep": 42.0, "turns": 125.0, "bob": 11.0, "tilts": true, "trails": true, "stride": 0.42, "pace": 0.75, "range": 5.0, "rest": 9.0, "acts": [&"look", &"look", &"preen"],
		"where": "On foot beside its burrow in the tallgrass field", "clue": "A small owl on long legs stands guard at a hole",
		"fact": "It lives underground, often in a hole that a ground squirrel or prairie dog has left.",
		"more": "It scatters dung around the door. Beetles come to it, and the owl eats the beetles."},
	"snowy_owl": {"name": "Snowy owl", "latin": "Bubo scandiacus", "group": BIRD, "rarity": Rarity.VERY_RARE,
		"homes": {"prairie": ["hill"]}, "seasons": [WINTER], "hours": [[7.0, 18.0]], "way": "perch",
		"tall": 1.7, "is_large": true, "speed": 4.6, "beat": 1.9, "sweep": 34.0, "turns": 130.0, "tilts": true, "stride": 0.45, "rest": 26.0,
		"where": "On the posts of the windmill hill, in broad daylight", "clue": "Two yellow eyes are looking out of the snow",
		"fact": "It comes down from the Arctic in winter, and picks open hills that look like home.",
		"more": "Its feet have feathers right down to the claws, like slippers."},
	"prairie_chicken": {"name": "Greater prairie chicken", "latin": "Tympanuchus cupido", "group": BIRD, "rarity": Rarity.RARE,
		"homes": {"prairie": ["tallgrass"]}, "seasons": [SPRING], "hours": [[6.0, 10.5]], "way": "ground", "count": 3, "gathers": true,
		"tall": 1.35, "speed": 5.6, "beat": 6.0, "sweep": 42.0, "stride": 0.42, "pace": 0.8, "stoop": 26.0, "acts": [&"boom", &"boom", &"look", &"eat"], "rest": 9.0,
		"where": "On open ground in the tallgrass field, on spring mornings", "clue": "A low hum rolls over the grass at sunrise",
		"fact": "The males stamp their feet, blow up two orange sacs and boom. On a calm morning it carries a mile or more.",
		"more": "They come back to the same dancing ground year after year."},
	"red_headed_woodpecker": {"name": "Red-headed woodpecker", "latin": "Melanerpes erythrocephalus", "group": BIRD, "rarity": Rarity.UNCOMMON,
		"homes": {"prairie": ["trunks", "creek", "posts"]}, "seasons": [], "hours": [[6.5, 18.5]], "way": "trunks",
		"tall": 0.74, "speed": 5.0, "beat": 5.0, "sweep": 46.0, "bounding": true, "reach": 62.0, "stride": 0.18, "hops": true, "acts": [&"peck", &"look", &"drum", &"peck"],
		"where": "On lone trees and fence posts", "clue": "Red, white and black, like a flag on a tree",
		"fact": "It stores live grasshoppers in cracks in the wood, packed so tightly that they cannot get out.",
		"more": "It catches insects in the air, and is one of the few woodpeckers that cover their stores with bark."},
	"bobwhite": {"name": "Northern bobwhite", "latin": "Colinus virginianus", "group": BIRD, "rarity": Rarity.UNCOMMON,
		"homes": {"prairie": ["tallgrass", "grass"]}, "seasons": [], "hours": [[6.0, 10.5], [15.5, 19.0]], "way": "file", "count": 5,
		"tall": 0.72, "speed": 5.6, "beat": 7.5, "sweep": 44.0, "stride": 0.26, "pace": 0.7, "stoop": 24.0, "range": 11.0, "rest": 8.0, "acts": [&"eat", &"look", &"eat"],
		"where": "In single file through open grass", "clue": "Somebody whistles its own name: bob-white!",
		"fact": "A family sleeps in a ring on the ground, tails in and heads out, to keep warm and to watch every side.",
		"more": "When something startles them, they all burst up at once and scatter."},
	"meadowlark": {"name": "Western meadowlark", "latin": "Sturnella neglecta", "group": BIRD, "rarity": Rarity.COMMON,
		"homes": {"prairie": ["posts", "tallgrass"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[6.0, 12.0], [15.5, 19.5]], "way": "perch", "count": 2,
		"tall": 0.86, "speed": 4.8, "beat": 6.5, "sweep": 40.0, "stride": 0.28, "rest": 13.0, "acts": [&"sing", &"sing", &"look", &"preen"],
		"where": "On fence posts round the prairie", "clue": "Somebody in a yellow vest is singing on a post",
		"fact": "Its song sounds like a flute. One bird may know ten songs or more.",
		"more": "It builds a nest on the ground, with a woven grass roof and a tunnel to the door."},
	"bald_eagle": {"name": "Bald eagle", "latin": "Haliaeetus leucocephalus", "group": BIRD, "rarity": Rarity.RARE,
		"homes": {"mossy": ["branches"]}, "seasons": [], "hours": [[8.5, 17.5]], "way": "soar",
		"tall": 1.8, "is_large": true, "speed": 6.0, "beat": 2.0, "sweep": 28.0, "dihedral": 2.0, "turns": 80.0, "stride": 0.55,
		"where": "High over the wood, and in the treetops", "clue": "A white head shines at the top of a tree",
		"fact": "Its head and tail only turn white when it is about five years old.",
		"more": "A pair adds sticks to the same nest every year, until it weighs as much as a small car."},
	"saw_whet_owl": {"name": "Saw-whet owl", "latin": "Aegolius acadicus", "group": BIRD, "rarity": Rarity.UNCOMMON,
		"homes": {"mossy": ["gully", "giant", "branches"]}, "seasons": [AUTUMN, WINTER, SPRING], "hours": [[17.5, 24.0]], "way": "perch",
		"tall": 0.69, "speed": 4.2, "beat": 4.6, "sweep": 40.0, "turns": 120.0, "tilts": true, "stride": 0.25, "rest": 22.0,
		"where": "On low boughs after dark", "clue": "A tiny owl thinks that nobody can see it",
		"fact": "It is no taller than a robin, and sits still by day instead of flying off.",
		"more": "It is named for a call that sounds like someone sharpening a saw."},
	"spotted_owl": {"name": "Northern spotted owl", "latin": "Strix occidentalis", "group": BIRD, "rarity": Rarity.VERY_RARE,
		"homes": {"mossy": ["gully", "giant", "branches"]}, "seasons": [], "hours": [[19.0, 24.0]], "way": "perch",
		"tall": 1.3, "is_large": true, "speed": 4.0, "beat": 2.0, "sweep": 34.0, "turns": 130.0, "tilts": true, "stride": 0.4, "rest": 24.0,
		"where": "In the oldest trees, late at night", "clue": "Dark eyes and white spots, deep in the old trees",
		"fact": "It needs forest that has stood for hundreds of years, with big trees and hollow ones.",
		"more": "Flying squirrels are its favorite dinner. It hunts them from tree to tree in the dark."},
	"red_breasted_sapsucker": {"name": "Red-breasted sapsucker", "latin": "Sphyrapicus ruber", "group": BIRD, "rarity": Rarity.COMMON,
		"homes": {"mossy": ["trunks"]}, "seasons": [], "hours": [[7.0, 17.5]], "way": "trunks",
		"tall": 0.70, "speed": 5.0, "beat": 5.0, "sweep": 42.0, "bounding": true, "reach": 62.0, "stride": 0.18, "hops": true, "rest": 11.0, "acts": [&"peck", &"peck", &"look", &"drum"],
		"where": "On trunks all over the wood", "clue": "Somebody is drilling holes in very straight rows",
		"fact": "It drills neat rows of little wells, and comes back later to lick up the sap.",
		"more": "Hummingbirds drink from its wells too, and eat the insects that get stuck there."},
	"woodpecker": {"name": "Pileated woodpecker", "latin": "Dryocopus pileatus", "group": BIRD, "rarity": Rarity.UNCOMMON,
		"homes": {"mossy": ["trunks"]}, "seasons": [], "hours": [[7.5, 17.0]], "way": "trunks",
		"tall": 1.12, "is_large": true, "speed": 5.4, "beat": 3.6, "sweep": 42.0, "reach": 62.0, "stride": 0.28, "hops": true, "rest": 13.0, "acts": [&"peck", &"look", &"peck", &"drum"],
		"where": "On the biggest trunks", "clue": "Something with a red crest is hammering",
		"fact": "It digs square holes to reach the ants inside dead wood.",
		"more": "Ducks, owls and squirrels move into the nest holes that it leaves."},
	"varied_thrush": {"name": "Varied thrush", "latin": "Ixoreus naevius", "group": BIRD, "rarity": Rarity.UNCOMMON,
		"homes": {"mossy": ["grass"]}, "seasons": [], "hours": [[6.0, 11.0], [15.0, 19.5]], "way": "ground", "hops": true, "count": 2,
		"tall": 0.83, "speed": 5.0, "beat": 5.0, "sweep": 42.0, "stride": 0.32, "pace": 1.1, "acts": [&"eat", &"eat", &"look", &"sing"],
		"where": "Turning over leaves on the ground", "clue": "An orange and blue bird is tossing leaves about",
		"fact": "It sings one long, humming note, waits, and then sings another higher or lower.",
		"more": "It can hum two notes at once, because its voice box has two sides."},
	"dipper": {"name": "American dipper", "latin": "Cinclus mexicanus", "group": BIRD, "rarity": Rarity.COMMON,
		"homes": {"mossy": ["gully_stream"]}, "seasons": [], "hours": [[7.0, 18.0]], "way": "ground",
		"tall": 0.69, "speed": 4.6, "beat": 7.0, "sweep": 40.0, "stride": 0.24, "pace": 0.8, "bob": 13.0, "acts": [&"look", &"eat", &"look", &"sing"],
		"where": "At the edge of the gully stream", "clue": "A small gray bird keeps bobbing by the water",
		"fact": "It walks along the bottom of the stream to look for insects, even in winter.",
		"more": "It blinks with white eyelids, and hums and whistles above the roar of the water."},
	"pacific_wren": {"name": "Pacific wren", "latin": "Troglodytes pacificus", "group": BIRD, "rarity": Rarity.COMMON,
		"homes": {"mossy": ["gully"]}, "seasons": [], "hours": [[6.0, 12.0], [14.5, 19.0]], "way": "ground", "hops": true,
		"tall": 0.44, "speed": 4.4, "beat": 9.0, "sweep": 40.0, "stride": 0.18, "pace": 1.0, "acts": [&"sing", &"sing", &"eat", &"look"],
		"where": "Low among the ferns of the gully", "clue": "A scrap of a bird is singing a very long song",
		"fact": "It weighs about as much as two sheets of paper.",
		"more": "For its size, its song is one of the loudest of any bird's, with dozens of notes in a few seconds."},
	# --- Mammals ---
	"rabbit": {"name": "European rabbit", "latin": "Oryctolagus cuniculus", "group": MAMMAL, "rarity": Rarity.COMMON,
		"homes": {"hollow": ["grass"]}, "seasons": [], "hours": [[6.0, 10.5], [16.5, 23.0]], "way": "graze", "count": 3, "den": "burrow",
		"tall": 1.15, "bounds": true, "stride": 1.15, "pace": 1.9, "range": 9.0, "rest": 9.0, "acts": [&"eat", &"eat", &"sit", &"groom", &"look"], "tail": Vector2(-20, 0), "sits": 40.0,
		"where": "Grazing beyond the lawn, early and late", "clue": "Long ears stand up out of the grass",
		"fact": "It thumps the ground with a hind foot to warn the whole warren.",
		"more": "A happy rabbit leaps and twists in the air. Its keepers call that a binky."},
	"wood_mouse": {"name": "Wood mouse", "latin": "Apodemus sylvaticus", "group": MAMMAL, "rarity": Rarity.COMMON,
		"homes": {"hollow": ["grass", "wood"]}, "seasons": [], "hours": [[18.5, 24.0]], "way": "graze", "count": 2, "den": "hole",
		"tall": 0.32, "bounds": true, "stride": 0.42, "pace": 1.5, "range": 6.0, "rest": 5.0, "acts": [&"nibble", &"sniff", &"sit", &"groom", &"sniff"], "tail": Vector2(-3, 2.5), "sits": 44.0,
		"where": "On the ground after dusk", "clue": "Something tiny scurries off with a seed",
		"fact": "It sets up leaves and twigs as signposts, so that it finds its way back to a good spot.",
		"more": "In autumn it hides nuts and seeds by the hundred, and forgets enough of them to plant a wood."},
	"mole": {"name": "European mole", "latin": "Talpa europaea", "group": MAMMAL, "rarity": Rarity.UNCOMMON,
		"homes": {"hollow": ["grass"]}, "seasons": [], "hours": [[7.0, 11.0], [15.0, 21.0]], "way": "burrow", "den": "molehill",
		"tall": 0.32, "stride": 0.22, "pace": 0.17, "range": 1.7, "rest": 7.0, "waddle": 1.8, "acts": [&"dig", &"sniff", &"sniff"], "tail": Vector2(-30, -8), "hands": 0.0, "bow": 16.0,
		"where": "Where a fresh molehill stands in the grass", "clue": "A heap of loose earth is moving",
		"fact": "Its velvet coat lies flat both ways, so it can run backward through a tunnel.",
		"more": "One mole can dig about 20 meters of tunnel in a day, with hands like spades."},
	"red_squirrel": {"name": "Red squirrel", "latin": "Sciurus vulgaris", "group": MAMMAL, "rarity": Rarity.UNCOMMON,
		"homes": {"hollow": ["trunks", "wood"]}, "seasons": [], "hours": [[6.5, 17.5]], "way": "climb",
		"tall": 0.6, "bounds": true, "stride": 0.85, "pace": 2.5, "range": 7.0, "rest": 6.0, "acts": [&"nibble", &"sit", &"dig", &"look", &"nibble"], "tail": Vector2(-14, 5), "tail_up": Vector2(-60, -41), "tail_curl": 7.4, "flags": 0.8, "sits": 52.0,
		"where": "On trunks, and on the ground between trees", "clue": "A red tail flicks round the far side of a trunk",
		"fact": "It can turn its hind feet right round, and run down a trunk head first.",
		"more": "It hangs mushrooms in the branches to dry, and eats them in winter."},
	"hedgehog": {"name": "Hedgehog", "latin": "Erinaceus europaeus", "group": MAMMAL, "rarity": Rarity.UNCOMMON,
		"homes": {"hollow": ["orchard", "grass"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[18.5, 24.0]], "way": "graze", "den": "nest",
		"tall": 0.6, "stride": 0.36, "pace": 0.55, "range": 9.0, "rest": 5.0, "waddle": 1.7, "acts": [&"sniff", &"eat", &"sniff"], "hands": 0.0, "bow": 26.0,
		"where": "Snuffling through the grass at night", "clue": "Something snuffles in the leaves",
		"fact": "It wears about 5,000 spines, and rolls up into a ball of them when it is worried.",
		"more": "It sleeps through the winter in a nest of leaves, with its heart beating slowly."},
	"dormouse": {"name": "Hazel dormouse", "latin": "Muscardinus avellanarius", "group": MAMMAL, "rarity": Rarity.RARE,
		"homes": {"hollow": ["wood"]}, "seasons": [SUMMER, AUTUMN], "hours": [[19.0, 24.0]], "way": "climb",
		"tall": 0.26, "bounds": true, "stride": 0.34, "pace": 0.75, "range": 2.0, "rest": 8.0, "acts": [&"nibble", &"sniff", &"nibble", &"groom"], "tail": Vector2(-8, 3), "sits": 48.0, "stays_up": true,
		"where": "On the trunks of the hazel wood at night", "clue": "Something golden is climbing in the dark",
		"fact": "It sleeps by day in a woven nest, and all winter in a small one on the ground.",
		"more": "It opens a nut with one smooth round hole. A squirrel cracks it in two."},
	"red_fox": {"name": "Red fox", "latin": "Vulpes vulpes", "group": MAMMAL, "rarity": Rarity.VERY_RARE,
		"homes": {"hollow": ["rim"]}, "seasons": [], "hours": [[6.0, 8.5], [20.0, 24.0]], "way": "patrol",
		"tall": 1.85, "is_large": true, "stride": 1.7, "pace": 1.5, "range": 20.0, "rest": 6.0, "acts": [&"look", &"sniff", &"sit", &"look"], "tail": Vector2(8, -4), "tail_up": Vector2(24, -9), "sits": 40.0, "bow": 30.0, "hands": 0.0,
		"where": "Along the hedge, at first light and late", "clue": "A white tail tip slips past the hedge at dawn",
		"fact": "It hears a vole under deep snow, then leaps high and dives in nose first.",
		"more": "It sets its hind feet in the prints of its front feet, so its trail looks like a string of beads."},
	"badger": {"name": "European badger", "latin": "Meles meles", "group": MAMMAL, "rarity": Rarity.VERY_RARE,
		"homes": {"hollow": ["wood"]}, "seasons": [], "hours": [[20.0, 24.0]], "way": "graze", "den": "sett",
		"tall": 1.15, "is_large": true, "stride": 1.0, "pace": 0.85, "range": 11.0, "rest": 7.0, "waddle": 1.9, "acts": [&"sniff", &"dig", &"eat", &"sniff"], "tail": Vector2(4, 0), "hands": 0.0, "bow": 22.0,
		"where": "Near its sett in the hazel wood, late at night", "clue": "A striped face looks out of a hole",
		"fact": "A family digs the same home for generations, with many rooms and doors.",
		"more": "It changes its bedding, and airs dry grass and leaves outside in the morning."},
	"otter": {"name": "Eurasian otter", "latin": "Lutra lutra", "group": MAMMAL, "rarity": Rarity.RARE,
		"homes": {"hollow": ["meadow_stream"]}, "seasons": [], "hours": [[6.0, 9.5], [17.5, 24.0]], "way": "swim",
		"tall": 0.74, "is_large": true, "bounds": true, "stride": 1.25, "pace": 1.5, "range": 9.0, "rest": 7.0, "acts": [&"sit", &"sniff", &"groom", &"eat"], "tail": Vector2(6, 2), "sits": 40.0,
		"where": "In and beside the stream of the water meadow", "clue": "Something sleek slips off the bank",
		"fact": "It closes its ears and nose under water, and feels for fish with its whiskers.",
		"more": "It has two coats, and the thick inner one keeps its skin dry."},
	"water_vole": {"name": "Water vole", "latin": "Arvicola amphibius", "group": MAMMAL, "rarity": Rarity.UNCOMMON,
		"homes": {"hollow": ["meadow_stream"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[7.0, 20.0]], "way": "graze", "den": "hole",
		"tall": 0.34, "stride": 0.34, "pace": 0.8, "range": 5.0, "rest": 9.0, "acts": [&"nibble", &"eat", &"nibble", &"groom"], "tail": Vector2(6, 2), "sits": 30.0,
		"where": "On the bank of the stream", "clue": "Plop! Somebody was sitting on the bank",
		"fact": "It eats most of its own weight in grass every day, and leaves neat little piles of cut stems.",
		"more": "Look for a round face, small ears and a furry tail."},
	"groundhog": {"name": "Groundhog", "latin": "Marmota monax", "group": MAMMAL, "rarity": Rarity.COMMON,
		"homes": {"prairie": ["grass", "tallgrass"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[7.5, 11.5], [15.0, 19.0]], "way": "graze", "den": "burrow",
		"tall": 0.80, "stride": 0.62, "pace": 0.75, "range": 8.0, "rest": 9.0, "waddle": 2.0, "acts": [&"eat", &"sit", &"eat", &"nibble", &"look"], "tail": Vector2(-14, 4), "sits": 58.0, "bow": 28.0,
		"where": "Grazing near its burrow", "clue": "Somebody stout sits up in the grass and whistles",
		"fact": "It sleeps all winter, and its heart slows from about 80 beats a minute to about 5.",
		"more": "People call it a whistle-pig, for the shrill note it gives before it dives down its hole."},
	"deer_mouse": {"name": "Deer mouse", "latin": "Peromyscus maniculatus", "group": MAMMAL, "rarity": Rarity.COMMON,
		"homes": {"prairie": ["grass", "tallgrass"], "mossy": ["grass", "glade"]}, "seasons": [], "hours": [[18.5, 24.0]], "way": "graze", "count": 2, "den": "hole",
		"tall": 0.33, "bounds": true, "stride": 0.42, "pace": 1.5, "range": 6.0, "rest": 5.0, "acts": [&"nibble", &"sniff", &"sit", &"groom", &"sniff"], "tail": Vector2(-3, 2.5), "sits": 44.0,
		"where": "On the ground after dusk", "clue": "Big ears and white socks hurry by in the dark",
		"fact": "Brown above and white below, like a deer. Even its tail has two colors.",
		"more": "When it is alarmed, it drums on the ground with its front feet."},
	"cottontail": {"name": "Eastern cottontail", "latin": "Sylvilagus floridanus", "group": MAMMAL, "rarity": Rarity.COMMON,
		"homes": {"prairie": ["grass", "tallgrass"]}, "seasons": [], "hours": [[6.0, 10.0], [16.5, 22.0]], "way": "graze", "count": 2, "den": "nest",
		"tall": 1.1, "bounds": true, "stride": 1.15, "pace": 2.0, "range": 9.0, "rest": 9.0, "acts": [&"eat", &"eat", &"sit", &"groom", &"look"], "tail": Vector2(-20, 0), "sits": 40.0,
		"where": "In the grass, morning and evening", "clue": "A powder puff bounces off through the grass",
		"fact": "It digs no burrow. It rests in a hollow in the grass, called a form, and trusts in sitting still.",
		"more": "It runs from danger in zigzags, and can reach 18 miles an hour."},
	"ground_squirrel": {"name": "Striped ground squirrel", "latin": "Ictidomys tridecemlineatus", "group": MAMMAL, "rarity": Rarity.UNCOMMON,
		"homes": {"prairie": ["tallgrass"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[8.5, 17.0]], "way": "graze", "count": 2, "den": "hole",
		"tall": 0.36, "bounds": true, "stride": 0.5, "pace": 1.6, "range": 6.0, "rest": 7.0, "acts": [&"stand", &"stand", &"eat", &"nibble"], "tail": Vector2(-6, 2), "sits": 50.0,
		"where": "By its hole in the tallgrass field", "clue": "Someone in a striped coat is standing very straight",
		"fact": "It has thirteen stripes, some of them made of dots. It sleeps underground all winter.",
		"more": "It stands up tall to look for hawks, then dives down its hole."},
	"eastern_mole": {"name": "Eastern mole", "latin": "Scalopus aquaticus", "group": MAMMAL, "rarity": Rarity.UNCOMMON,
		"homes": {"prairie": ["grass", "tallgrass"]}, "seasons": [], "hours": [[7.0, 11.0], [15.0, 21.0]], "way": "ridge",
		"tall": 0.30, "stride": 0.22, "pace": 0.16, "range": 4.5, "rest": 15.0, "waddle": 1.8, "acts": [&"dig", &"sniff", &"sniff"], "tail": Vector2(-30, -8), "hands": 0.0, "bow": 16.0,
		"where": "At the end of a fresh ridge in the grass", "clue": "The ground is rising in a line, all by itself",
		"fact": "It swims through loose soil just under the grass, and pushes up a ridge as it goes.",
		"more": "Skin covers its eyes. It can tell light from dark, and finds the rest by touch."},
	"raccoon": {"name": "Raccoon", "latin": "Procyon lotor", "group": MAMMAL, "rarity": Rarity.RARE,
		"homes": {"prairie": ["creek"]}, "seasons": [], "hours": [[19.0, 24.0]], "way": "shallows",
		"tall": 1.05, "is_large": true, "stride": 0.95, "pace": 0.8, "range": 14.0, "rest": 7.0, "waddle": 1.5, "acts": [&"feel", &"feel", &"sniff", &"look"], "tail": Vector2(-24, 6), "sits": 42.0, "bow": 24.0,
		"where": "In the shallows of the creek at night", "clue": "A masked face looks up from the dark water",
		"fact": "It finds crayfish by touch. Its front paws feel even more when they are wet.",
		"more": "It looks away while its hands do the seeing. By day it sleeps in a hollow tree."},
	"armadillo": {"name": "Nine-banded armadillo", "latin": "Dasypus novemcinctus", "group": MAMMAL, "rarity": Rarity.VERY_RARE,
		"homes": {"prairie": ["tallgrass", "grass"]}, "seasons": [], "hours": [[18.0, 24.0]], "way": "graze", "den": "burrow",
		"tall": 0.75, "is_large": true, "stride": 0.5, "pace": 0.7, "range": 11.0, "rest": 6.0, "waddle": 1.4, "acts": [&"sniff", &"dig", &"sniff", &"eat"], "tail": Vector2(-16, 3), "hands": 0.0, "bow": 24.0,
		"where": "Nose down in the grass, from dusk on", "clue": "A small suit of armor rustles through the grass",
		"fact": "When it is startled, it jumps straight up, three feet or more.",
		"more": "Its young are nearly always four, and all four are identical."},
	"douglas_squirrel": {"name": "Douglas squirrel", "latin": "Tamiasciurus douglasii", "group": MAMMAL, "rarity": Rarity.COMMON,
		"homes": {"mossy": ["trunks"]}, "seasons": [], "hours": [[6.5, 18.0]], "way": "climb",
		"tall": 0.55, "bounds": true, "stride": 0.8, "pace": 2.6, "range": 7.0, "rest": 5.0, "acts": [&"nibble", &"sit", &"nibble", &"look", &"dig"], "tail": Vector2(-14, 5), "tail_up": Vector2(-60, -41), "tail_curl": 7.4, "flags": 0.9, "sits": 52.0,
		"where": "On trunks all over the wood", "clue": "Someone small is scolding from a tree",
		"fact": "It scolds everybody who walks past, and the whole wood knows where you are.",
		"more": "It cuts cones from the treetops and stores them by the hundred in damp heaps, where they stay shut."},
	"townsends_chipmunk": {"name": "Townsend's chipmunk", "latin": "Neotamias townsendii", "group": MAMMAL, "rarity": Rarity.COMMON,
		"homes": {"mossy": ["grass", "gully"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[7.0, 18.0]], "way": "graze", "count": 2, "den": "hole",
		"tall": 0.38, "bounds": true, "stride": 0.55, "pace": 1.9, "range": 7.0, "rest": 5.0, "acts": [&"nibble", &"sit", &"eat", &"nibble"], "tail": Vector2(30, -5), "sits": 50.0,
		"where": "On the forest floor, near its hole", "clue": "A striped back darts between the ferns",
		"fact": "Its cheeks are bags. It fills them with seeds and carries them home.",
		"more": "It sleeps through the cold with its pantry in the same burrow."},
	"townsends_mole": {"name": "Townsend's mole", "latin": "Scapanus townsendii", "group": MAMMAL, "rarity": Rarity.UNCOMMON,
		"homes": {"mossy": ["grass"]}, "seasons": [], "hours": [[7.0, 11.0], [15.0, 21.0]], "way": "burrow", "den": "molehill",
		"tall": 0.32, "stride": 0.22, "pace": 0.17, "range": 1.7, "rest": 7.0, "waddle": 1.8, "acts": [&"dig", &"sniff", &"sniff"], "tail": Vector2(-8, -2), "hands": 0.0, "bow": 16.0,
		"where": "Where fresh molehills stand at the edge of a clearing", "clue": "A row of dark heaps has come up overnight",
		"fact": "It is the largest mole in North America, about as long as your hand.",
		"more": "One mole can push up hundreds of hills in a winter."},
	"mountain_beaver": {"name": "Mountain beaver", "latin": "Aplodontia rufa", "group": MAMMAL, "rarity": Rarity.RARE,
		"homes": {"mossy": ["gully"]}, "seasons": [], "hours": [[17.0, 24.0]], "way": "graze", "den": "burrow",
		"tall": 0.62, "stride": 0.42, "pace": 0.5, "range": 5.0, "rest": 9.0, "waddle": 1.6, "acts": [&"eat", &"eat", &"sit", &"nibble", &"sniff"], "tail": Vector2(-10, 0), "sits": 38.0,
		"where": "Among the ferns of the gully at dusk", "clue": "Something round is carrying ferns home",
		"fact": "It is no beaver, and it likes damp valleys better than mountains.",
		"more": "It is the last of a very old family. Nothing else alive is closely related to it."},
	"flying_squirrel": {"name": "Northern flying squirrel", "latin": "Glaucomys sabrinus", "group": MAMMAL, "rarity": Rarity.RARE,
		"homes": {"mossy": ["trunks"]}, "seasons": [], "hours": [[18.5, 24.0]], "way": "glide",
		"tall": 0.42, "bounds": true, "stride": 0.6, "glides": true, "pace": 1.7, "speed": 4.2, "range": 5.0, "rest": 6.0, "acts": [&"nibble", &"sit", &"look", &"nibble"], "tail": Vector2(-6, 3), "sits": 50.0,
		"where": "Between the big trunks after dark", "clue": "Something square sails from tree to tree",
		"fact": "It glides on a flap of skin between its wrists and ankles.",
		"more": "It digs up truffles and spreads their spores, which helps the trees grow."},
	"marten": {"name": "American marten", "latin": "Martes americana", "group": MAMMAL, "rarity": Rarity.VERY_RARE,
		"homes": {"mossy": ["trunks"]}, "seasons": [], "hours": [[6.0, 10.0], [16.5, 24.0]], "way": "climb",
		"tall": 0.98, "is_large": true, "bounds": true, "stride": 1.3, "pace": 2.6, "range": 11.0, "rest": 5.0, "acts": [&"look", &"sniff", &"sit", &"look"], "tail": Vector2(-8, 2), "sits": 42.0,
		"where": "On trunks and between them, early and late", "clue": "A long dark shape pours itself up a tree",
		"fact": "It can turn its hind feet right round to climb down head first, like a squirrel.",
		"more": "In winter fur grows over the soles of its feet, and they carry it over deep snow."},
	"harvest_mouse": {"name": "Western harvest mouse", "latin": "Reithrodontomys megalotis", "group": MAMMAL, "rarity": Rarity.UNCOMMON,
		"homes": {"prairie": ["tallgrass"]}, "seasons": [], "hours": [[6.0, 7.5], [17.5, 24.0]], "way": "graze", "count": 2, "den": "nest",
		"tall": 0.25, "bounds": true, "stride": 0.34, "pace": 1.1, "range": 4.0, "rest": 6.0, "acts": [&"nibble", &"sniff", &"sit", &"nibble"], "tail": Vector2(-6, 3), "sits": 46.0,
		"where": "Round its grass nest in the tallgrass field", "clue": "A ball of woven grass hangs between the stems",
		"fact": "A harvest mouse weaves this nest, and weighs about as much as four pennies.",
		"more": "It is mostly up at night, and sleeps through the day in here."},
	# --- Bugs ---
	"seven_spot_ladybug": {"name": "Seven-spot ladybug", "latin": "Coccinella septempunctata", "group": BUG, "rarity": Rarity.COMMON,
		"homes": {"hollow": ["flowers"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[8.0, 18.0]], "way": "flowers", "count": 4,
		"tall": 0.08, "speed": 1.5, "stride": 0.07, "pace": 0.05, "rest": 12.0, "acts": [&"look", &"walk", &"walk"],
		"where": "On flowers and leaves", "clue": "A red dot is climbing a flower",
		"fact": "It can eat thousands of aphids in its life, and that makes it a gardener's friend.",
		"more": "The bright red is a warning. When it is worried, bitter drops ooze from its knees."},
	"meadow_grasshopper": {"name": "Meadow grasshopper", "latin": "Pseudochorthippus parallelus", "group": BUG, "rarity": Rarity.COMMON,
		"homes": {"hollow": ["path"]}, "seasons": [SUMMER], "hours": [[9.0, 19.0]], "way": "leap", "count": 4,
		"tall": 0.17, "speed": 2.2, "stride": 0.12, "pace": 0.06, "leaps": true, "range": 5.0, "rest": 8.0, "acts": [&"look"],
		"where": "On warm bare ground beside the paths", "clue": "The grass is chirping, and then it jumps",
		"fact": "It sings by rubbing its hind legs over its wings, like a bow on a fiddle.",
		"more": "Its ears are not on its head. They sit on its sides, above the big hind legs."},
	"rose_chafer": {"name": "Rose chafer", "latin": "Cetonia aurata", "group": BUG, "rarity": Rarity.UNCOMMON,
		"homes": {"hollow": ["flowers"]}, "seasons": [SUMMER], "hours": [[9.0, 18.0]], "way": "flowers", "count": 2,
		"tall": 0.1, "speed": 1.7, "stride": 0.09, "pace": 0.04, "rest": 16.0, "acts": [&"look", &"walk", &"look"],
		"where": "Deep in open flowers", "clue": "A flower wears a green jewel",
		"fact": "It flies with its wing cases shut, and slips its wings out through a gap at the side.",
		"more": "The green is not paint. The way its shell is layered bends the light."},
	"stag_beetle": {"name": "Stag beetle", "latin": "Lucanus cervus", "group": BUG, "rarity": Rarity.RARE,
		"homes": {"hollow": ["wood", "trunks"]}, "seasons": [SUMMER], "hours": [[17.0, 23.0]], "way": "bark",
		"tall": 0.14, "speed": 1.6, "stride": 0.16, "pace": 0.07, "rest": 7.0, "acts": [&"display", &"look"],
		"where": "On old trunks on warm evenings", "clue": "A big dark beetle lifts its antlers",
		"fact": "The antlers are jaws, too weak to bite, and made for wrestling.",
		"more": "It spends years as a grub in rotting wood, and only one summer with wings."},
	"red_admiral": {"name": "Red admiral", "latin": "Vanessa atalanta", "group": BUG, "rarity": Rarity.COMMON,
		"homes": {"hollow": ["path", "flowers"]}, "seasons": [SUMMER, AUTUMN], "hours": [[9.0, 17.5]], "way": "flowers", "count": 2,
		"tall": 0.08, "speed": 1.9, "beat": 5.0, "sweep": 58.0, "wings": Vector2(4.0, 64.0), "rest": 11.0, "acts": [&"look"],
		"where": "On flowers, and basking beside the paths", "clue": "Red and black wings open on a warm path",
		"fact": "It drinks from windfalls before it flies south or settles down for the winter.",
		"more": "It lays its eggs on nettles, one at a time, and each caterpillar folds a leaf into a tent."},
	"mason_bee": {"name": "Red mason bee", "latin": "Osmia bicornis", "group": BUG, "rarity": Rarity.COMMON,
		"homes": {"hollow": ["flowers"]}, "seasons": [SPRING], "hours": [[8.5, 17.0]], "way": "flowers", "count": 3,
		"tall": 0.09, "speed": 2.0, "beat": 15.0, "sweep": 40.0, "wings": Vector2(4.0, 9.0), "back": 48.0, "hang": 4.0, "heave": 0.15, "rest": 6.0, "acts": [&"look"],
		"where": "Among spring flowers", "clue": "A furry bee is carrying mud",
		"fact": "She lives alone, and walls up each egg in a hollow stem with a door of mud.",
		"more": "She carries pollen dry on her belly and spills a lot of it, which is good news for apple trees."},
	"demoiselle": {"name": "Banded demoiselle", "latin": "Calopteryx splendens", "group": BUG, "rarity": Rarity.COMMON,
		"homes": {"hollow": ["meadow_reeds"]}, "seasons": [SUMMER], "hours": [[9.0, 18.0]], "way": "flowers", "count": 3,
		"tall": 0.1, "speed": 1.8, "beat": 6.5, "sweep": 50.0, "lag": 1.9, "wings": Vector2(70.0, 80.0), "back": 32.0, "rest": 8.0, "acts": [&"look"],
		"where": "Over the stream in the water meadow", "clue": "A ribbon of blue flutters over the stream",
		"fact": "The male has a dark blue band across each wing, and flutters it to impress.",
		"more": "Its young live under water for about two years."},
	"convergent_ladybug": {"name": "Convergent ladybug", "latin": "Hippodamia convergens", "group": BUG, "rarity": Rarity.COMMON,
		"homes": {"prairie": ["flowers", "stems"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[8.0, 18.0]], "way": "flowers", "count": 5,
		"tall": 0.08, "speed": 1.5, "stride": 0.07, "pace": 0.05, "rest": 12.0, "acts": [&"look", &"walk", &"walk"],
		"where": "On flowers and tall stems", "clue": "Two white lines lean together behind a small black head",
		"fact": "The lines behind its head lean toward each other. They converge, and that gave it its name.",
		"more": "In the West they fly to the mountains and spend the winter there in heaps of thousands."},
	"differential_grasshopper": {"name": "Differential grasshopper", "latin": "Melanoplus differentialis", "group": BUG, "rarity": Rarity.COMMON,
		"homes": {"prairie": ["trail"]}, "seasons": [SUMMER, AUTUMN], "hours": [[9.0, 19.0]], "way": "leap", "count": 4,
		"tall": 0.22, "speed": 2.4, "stride": 0.12, "pace": 0.06, "leaps": true, "range": 6.0, "rest": 7.0, "acts": [&"look"],
		"where": "Beside the path through the tallgrass field", "clue": "Something with arrows on its legs leaps out of the way",
		"fact": "A row of black arrows on each hind leg tells it from other grasshoppers.",
		"more": "It sheds its skin five or six times before its wings are ready."},
	"dung_beetle": {"name": "Tumblebug", "latin": "Canthon pilularius", "group": BUG, "rarity": Rarity.UNCOMMON,
		"homes": {"prairie": ["trail"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[8.5, 18.5]], "way": "roll", "count": 2,
		"tall": 0.2, "stride": 0.10, "pace": 0.13, "range": 6.0, "rest": 5.0, "acts": [&"look"],
		"where": "Beside the path through the tallgrass field", "clue": "A ball is rolling along with nobody pushing in front",
		"fact": "This beetle rolls its ball backward, steering with its hind legs.",
		"more": "The ball is buried with an egg inside, which feeds the young and the soil."},
	"rainbow_scarab": {"name": "Rainbow scarab", "latin": "Phanaeus vindex", "group": BUG, "rarity": Rarity.RARE,
		"homes": {"prairie": ["trail", "path"]}, "seasons": [SUMMER], "hours": [[8.5, 18.0]], "way": "graze", "den": "molehill",
		"tall": 0.17, "stride": 0.11, "pace": 0.13, "range": 3.5, "rest": 7.0, "acts": [&"look", &"display", &"look"],
		"where": "On bare ground beside the paths", "clue": "Something on the path shines copper and green",
		"fact": "It rolls no ball. A pair digs a tunnel and carries its stores straight down.",
		"more": "Only a male has the long horn, and he uses it to push rivals out of the tunnel."},
	"carolina_mantis": {"name": "Carolina mantis", "latin": "Stagmomantis carolina", "group": BUG, "rarity": Rarity.UNCOMMON,
		"homes": {"prairie": ["stems"]}, "seasons": [SUMMER, AUTUMN], "hours": [[8.0, 19.0]], "way": "stems", "count": 2,
		"tall": 0.2, "stride": 0.14, "pace": 0.07, "rest": 12.0, "arms": true, "acts": [&"sway", &"look", &"sway"],
		"where": "On tall stems at the edge of the grass", "clue": "One of the stems has eyes",
		"fact": "It rocks from side to side like a leaf in the wind, so that nobody notices it coming.",
		"more": "It can look over its own shoulder, and it hears with a single ear in the middle of its chest."},
	"snail_eater": {"name": "Snail-hunting beetle", "latin": "Scaphinotus angusticollis", "group": BUG, "rarity": Rarity.UNCOMMON,
		"homes": {"mossy": ["path"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[17.0, 24.0]], "way": "graze",
		"tall": 0.15, "stride": 0.17, "pace": 0.34, "range": 3.5, "rest": 4.0, "acts": [&"look", &"look"],
		"where": "Along the paths at night", "clue": "A violet beetle with a very thin neck runs by",
		"fact": "Its head is so narrow that it can reach right into a snail's shell.",
		"more": "Its wing cases have grown together, so it cannot fly. It follows trails of slime on foot."},
	"june_beetle": {"name": "Ten-lined June beetle", "latin": "Polyphylla decemlineata", "group": BUG, "rarity": Rarity.UNCOMMON,
		"homes": {"mossy": ["trunks"]}, "seasons": [SUMMER], "hours": [[18.0, 24.0]], "way": "bark",
		"tall": 0.17, "speed": 1.7, "stride": 0.14, "pace": 0.06, "rest": 7.0, "acts": [&"look", &"display"],
		"where": "On trunks on summer evenings", "clue": "Something striped hums past the lantern",
		"fact": "It hisses when it is touched, by squeezing air out from under its wing cases.",
		"more": "The male opens his feelers like two fans to smell where the females are."},
	"golden_buprestid": {"name": "Golden buprestid", "latin": "Buprestis aurulenta", "group": BUG, "rarity": Rarity.RARE,
		"homes": {"mossy": ["trunks"]}, "seasons": [SUMMER], "hours": [[9.5, 17.0]], "way": "bark",
		"tall": 0.12, "speed": 2.0, "stride": 0.13, "pace": 0.10, "rest": 6.0, "acts": [&"look", &"look"],
		"where": "On sunny bark in summer", "clue": "A green jewel with copper edges sits on the bark",
		"fact": "Its grub lives in wood. One came out of a house beam after about fifty years.",
		"more": "The color is not paint. Thin layers in its shell bend the light, as a soap bubble does."},
	"bumble_queen": {"name": "Bumblebee queen", "latin": "Bombus vosnesenskii", "group": BUG, "rarity": Rarity.COMMON,
		"homes": {"mossy": ["flowers"]}, "seasons": [SPRING, SUMMER], "hours": [[8.0, 18.0]], "way": "flowers",
		"tall": 0.13, "speed": 1.8, "beat": 13.0, "sweep": 44.0, "wings": Vector2(8.0, 12.0), "back": 62.0, "hang": 8.0, "lag": 0.0, "heave": 0.2, "rest": 5.0, "acts": [&"look"],
		"where": "On the flowers, from the first warm days", "clue": "A deep hum goes from flower to flower",
		"fact": "Only the young queens live through the winter, each one alone.",
		"more": "She sleeps for six months or more, and starts a whole new colony in spring."},
	"banana_slug": {"name": "Banana slug", "latin": "Ariolimax columbianus", "group": BUG, "rarity": Rarity.COMMON,
		"homes": {"mossy": ["gully", "path"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[6.0, 12.0], [16.0, 24.0]], "way": "crawl", "count": 2,
		"tall": 0.17, "stride": 0.5, "pace": 0.035, "range": 1.6, "rest": 9.0, "wave": 9.0, "slack": 0.8, "turns": 0.8, "turn": 16.0, "acts": [&"eat", &"look"],
		"where": "On the moss of the gully, and across the paths", "clue": "Something yellow is sliding over the moss",
		"fact": "It breathes through a hole in its right side, which opens and closes.",
		"more": "Its slime can take in many times its own weight in water, which keeps it damp."},
	"monarch": {"name": "Monarch caterpillar", "latin": "Danaus plexippus", "group": BUG, "rarity": Rarity.UNCOMMON,
		"homes": {"prairie": ["milkweed"]}, "seasons": [SUMMER], "hours": [[8.0, 19.0]], "way": "stems",
		"tall": 0.12, "stride": 0.05, "pace": 0.04, "rest": 8.0, "wave": 11.0, "slack": 0.15, "turns": 1.6, "loops": true, "acts": [&"eat", &"look"],
		"where": "On the milkweed beside the tallgrass patches", "clue": "Something striped is munching on a milkweed",
		"fact": "It eats only milkweed, which makes it taste bad to birds.",
		"more": "In about two weeks it grows two thousand times heavier."},
	# --- Frogs and reptiles ---
	"tree_frog": {"name": "Pacific tree frog", "latin": "Pseudacris regilla", "group": REPTILE, "rarity": Rarity.COMMON,
		"homes": {"mossy": ["gully_stream"]}, "seasons": [SPRING, SUMMER], "hours": [[6.0, 9.5], [16.0, 24.0]], "way": "leap", "count": 3,
		"tall": 0.27, "stride": 0.2, "pace": 0.1, "range": 4.0, "rest": 9.0, "acts": [&"sing", &"sing", &"look"],
		"where": "Beside the gully stream, loudest at dusk", "clue": "A tiny voice is calling much too loudly",
		"fact": "This little frog can turn from green to brown in a few minutes.",
		"more": "Round pads on its toes hold it to a wet leaf."},
	"ensatina": {"name": "Ensatina", "latin": "Ensatina eschscholtzii", "group": REPTILE, "rarity": Rarity.UNCOMMON,
		"homes": {"mossy": ["giant"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[6.0, 9.0], [17.0, 24.0]], "way": "crawl",
		"tall": 0.12, "stride": 0.2, "pace": 0.12, "range": 2.5, "rest": 9.0, "wave": 17.0, "slack": 0.5, "turns": 1.0, "swing": 34.0, "rears": 9.0, "acts": [&"look", &"look", &"eat"],
		"where": "Beside the fallen giant at night", "clue": "Someone smooth and orange crept out from under the bark",
		"fact": "This salamander has no lungs. It breathes through its damp skin.",
		"more": "It hatches on land as a tiny copy of its parents and never goes to the water."},
	"red_eft": {"name": "Red eft", "latin": "Notophthalmus viridescens", "group": REPTILE, "rarity": Rarity.UNCOMMON,
		"homes": {"mossy": ["path"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[6.0, 11.0], [16.0, 21.0]], "way": "crawl",
		"tall": 0.10, "stride": 0.16, "pace": 0.09, "range": 2.5, "rest": 8.0, "wave": 17.0, "slack": 0.5, "turns": 1.0, "swing": 34.0, "rears": 9.0, "acts": [&"look", &"look", &"eat"],
		"where": "Out for a walk along the damp paths", "clue": "A little orange walker is out in the damp",
		"fact": "A young newt. It wanders the woods for a few years, then goes back to the water for good.",
		"more": "The bright color warns birds that its skin is poisonous."},
	"leopard_frog": {"name": "Leopard frog", "latin": "Lithobates pipiens", "group": REPTILE, "rarity": Rarity.COMMON,
		"homes": {"prairie": ["creek_stream"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[6.0, 11.0], [15.0, 24.0]], "way": "leap", "count": 2,
		"tall": 0.38, "stride": 0.25, "pace": 0.1, "range": 5.0, "rest": 9.0, "acts": [&"look", &"look", &"sing"],
		"where": "On the banks of the creek", "clue": "Somebody spotted is sitting at the edge",
		"fact": "Its call is a slow snore, with a few chuckles after it.",
		"more": "It spends the winter at the bottom of the water, and breathes through its skin."},
	"painted_turtle": {"name": "Painted turtle", "latin": "Chrysemys picta", "group": REPTILE, "rarity": Rarity.UNCOMMON,
		"homes": {"prairie": ["creek_stream"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[8.5, 17.0]], "way": "crawl",
		"tall": 0.28, "stride": 0.3, "pace": 0.10, "range": 2.5, "rest": 14.0, "wave": 0.0, "turn": 24.0, "swing": 24.0, "rears": 14.0, "acts": [&"look", &"look", &"eat"],
		"where": "In the sun beside the creek", "clue": "A shell with red edges is drying in the sun",
		"fact": "It stretches out its legs to warm up faster in the sun.",
		"more": "A painted turtle can spend months under the ice without coming up for air."},
	"garter_snake": {"name": "Garter snake", "latin": "Thamnophis sirtalis", "group": REPTILE, "rarity": Rarity.UNCOMMON,
		"homes": {"prairie": ["tallgrass", "grass"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[8.0, 18.0]], "way": "crawl",
		"tall": 0.14, "stride": 0.75, "pace": 0.42, "range": 6.0, "rest": 11.0, "wave": 40.0, "slack": 1.0, "turns": 2.1, "rears": 24.0, "acts": [&"look", &"look"],
		"where": "Sliding through the short grass", "clue": "Three yellow stripes slide through the grass",
		"fact": "It gives birth to live young instead of laying eggs.",
		"more": "In winter many garter snakes may share one den, below the frost."},
	# --- In the water ---
	"salmon": {"name": "Sockeye salmon", "latin": "Oncorhynchus nerka", "group": SWIMMER, "rarity": Rarity.COMMON,
		"homes": {"mossy": ["gully_stream"]}, "seasons": [AUTUMN], "hours": [[6.0, 20.0]], "way": "run", "count": 3,
		"tall": 0.62, "stride": 1.6, "pace": 0.55, "rest": 6.0, "wave": 24.0, "slack": 0.45, "turns": 0.75, "beats": 1.1, "acts": [&"look"],
		"where": "In the gully stream, on the way up to where it hatched", "clue": "Red backs are pushing up the stream",
		"fact": "Salmon find the stream where they hatched by its smell.",
		"more": "What is left of them after spawning feeds the whole wood, even the trees."},
	"crayfish": {"name": "Crayfish", "latin": "Faxonius virilis", "group": SWIMMER, "rarity": Rarity.COMMON,
		"homes": {"prairie": ["creek_stream"]}, "seasons": [SPRING, SUMMER, AUTUMN], "hours": [[6.0, 10.0], [16.0, 24.0]], "way": "run", "bed": true, "count": 2,
		"tall": 0.12, "stride": 0.12, "pace": 0.09, "rest": 8.0, "wave": 2.0, "slack": 0.3, "claws": true, "swing": 20.0, "steps": 2.0, "acts": [&"look", &"eat"],
		"where": "On the bottom of the creek, at its edge", "clue": "Two claws are poking out from under a stone",
		"fact": "It walks forward, but swims backward with a flick of its tail.",
		"more": "A mother carries her eggs, and then her young, under her tail."},
}

## Kinds of places that belong to a part of the garden with a gate.
const GATED := {"orchard": "orchard", "wood": "wood", "meadow": "meadow", "meadow_stream": "meadow", "meadow_reeds": "meadow",
	"tallgrass": "tallgrass", "trail": "tallgrass", "stems": "tallgrass", "milkweed": "tallgrass", "creek": "creek", "creek_stream": "creek", "hill": "windmill",
	"gully": "gully", "gully_stream": "gully", "glade": "glade", "giant": "giant"}


## Where an animal can be in this garden while these gates are open, see Market.grounds.
static func haunts(id: String, place_id: String, open: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for haunt: String in KINDS[id]["homes"].get(place_id, []):
		var ground: String = GATED.get(haunt, "")
		if ground == "" or Place.find(place_id).land["grounds"][ground]["cost"] == 0 or open.has("%s/%s" % [place_id, ground]):
			found.append(haunt)
	return found


static func is_in_season(id: String, day: int) -> bool:
	var seasons: Array = KINDS[id]["seasons"]
	return seasons.is_empty() or GardenCalendar.season_of(day) in seasons


## Who is about in a garden today, in the order of the journal. Nobody flies in a storm.
static func roster(place_id: String, day: int, open: Dictionary, is_stormy := false) -> Array[String]:
	var able: Array[String] = []
	var here: Array[String] = []
	for id: String in KINDS:
		if not is_in_season(id, day) or haunts(id, place_id, open).is_empty() or (is_stormy and KINDS[id]["group"] in [BIRD, BUG]):
			continue
		able.append(id)
		if luck(id, place_id, day) < CHANCES[KINDS[id]["rarity"]]:
			here.append(id)
	# A quiet day still brings the most likely ones.
	able.sort_custom(func(a: String, b: String) -> bool: return luck(a, place_id, day) / CHANCES[KINDS[a]["rarity"]] < luck(b, place_id, day) / CHANCES[KINDS[b]["rarity"]])
	for id in able:
		if here.size() >= FEWEST:
			break
		if not id in here:
			here.append(id)
	return here


## A word about the rarest animal of the day, or "". An ordinary one is only news on a quiet day.
static func news(place_id: String, day: int, open: Dictionary, is_stormy: bool, is_quiet: bool, met := {}) -> String:
	var rarest := ""
	var best := -1.0
	for id in roster(place_id, day, open, is_stormy):
		# Of two that are as rare, the one still missing from the journal.
		var score := float(KINDS[id]["rarity"]) + (0.5 if not met.has(id) else 0.0)
		if score > best:
			best = score
			rarest = id
	if rarest == "" or (KINDS[rarest]["rarity"] < Rarity.RARE and not is_quiet):
		return ""
	return "%s.\n%s, from %s." % [KINDS[rarest]["clue"], KINDS[rarest]["where"], hours_text(rarest)]


## The same number between 0 and 1 for everybody.
static func luck(id: String, place_id: String, day: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("wild %s %s %d" % [id, place_id, day])
	return rng.randf()


static func rarity(id: String) -> String:
	return RARITIES[KINDS[id]["rarity"]]


static func photo_range(id: String) -> float:
	return LARGE_RANGE if KINDS[id].get("is_large", false) else RANGES[KINDS[id]["group"]]


static func named(title: String) -> String:
	for id: String in KINDS:
		if KINDS[id]["name"] == title:
			return id
	return ""


## The gardens an animal lives in, the first of them its page in the journal.
static func places(id: String) -> Array:
	return KINDS[id]["homes"].keys()


static func is_out(id: String, hour: float) -> bool:
	return KINDS[id]["hours"].any(func(span: Array) -> bool: return hour >= span[0] and hour < span[1])


## "6 to 9 am, 5 pm to midnight"
static func hours_text(id: String) -> String:
	var spans := PackedStringArray()
	for span: Array in KINDS[id]["hours"]:
		var from := _clock(span[0])
		var to := _clock(span[1])
		spans.append("%s to %s" % [from.trim_suffix(from.right(3)) if from.right(3) == to.right(3) and to != "midnight" else from, to])
	return " and ".join(spans)


static func _clock(hour: float) -> String:
	if hour >= 24.0:
		return "midnight"
	var minutes := roundi(fposmod(hour, 1.0) * 60.0)
	var twelve := floori(hour) % 12
	return "%d%s %s" % [twelve if twelve else 12, ":%02d" % minutes if minutes else "", "am" if hour < 12.0 else "pm"]


static func seasons_text(id: String) -> String:
	return GardenCalendar.span(KINDS[id]["seasons"])
