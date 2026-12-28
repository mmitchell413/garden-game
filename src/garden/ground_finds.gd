extends RefCounted
## What lives in the grounds beyond the old edge of each garden, for the journal. "when" and
## "how" tell where to look, and "more" is the second fact. See local_finds.gd and grounds.gd.

const SPRING := GardenCalendar.Season.SPRING
const SUMMER := GardenCalendar.Season.SUMMER
const AUTUMN := GardenCalendar.Season.AUTUMN
const WINTER := GardenCalendar.Season.WINTER
const PATCHES := "Look round the tallgrass patches of Prairie Rise. What lives there changes as a patch grows up."
const CREEK := "Look along the creek on Prairie Rise."

const GULLY := "Walk through the fern gully in Mossy Wood."
const GLADE := "Look beside the path in the mushroom glade of Mossy Wood."
const LOGS := "Grow it on a log in the mushroom glade of Mossy Wood."
const GIANT := "Look in and around the fallen giant of Mossy Wood."

const MELT := "Follow the melting snow up through the high meadow on Alpine Ledge."
const TRACKS := "Follow the tracks uphill through the high meadow on Alpine Ledge while it lies under snow."
const SCREE := "Look between the stones of the scree slope on Alpine Ledge."
const LAKE := "Walk round the mountain lake on Alpine Ledge."


const ORCHARD := "Walk through the old orchard in Cottage Hollow."
const HAZEL := "Follow the path through the hazel wood in Cottage Hollow."
const MEADOW := "Look along the stream in the water meadow of Cottage Hollow."

const FINDS := {

	"killdeer_nest": {"place": "prairie", "where": "patch", "seasons": [SPRING, SUMMER], "name": "Killdeer nest", "when": "Tallgrass patches", "how": PATCHES,
		"clue": "Four pebbles on bare ground are not pebbles",
		"fact": "A killdeer lays its eggs right on the ground. Come too near, and it drags a wing to lead you away.",
		"more": "The chicks can run about within a day of hatching."},
	"blazing_star": {"place": "prairie", "where": "patch", "seasons": [SUMMER, AUTUMN], "name": "Blazing star", "when": "Tallgrass patches", "how": PATCHES,
		"clue": "A purple candle is burning in the grass",
		"fact": "Its spike opens from the top down. Most flowers go the other way.",
		"more": "Monarchs stop here to drink on their long trip south."},
	"coneflower_seeds": {"place": "prairie", "where": "patch", "seasons": [AUTUMN, WINTER], "name": "Coneflower seedhead", "when": "Tallgrass patches", "how": PATCHES,
		"clue": "A brown cone is left on a bare stem",
		"fact": "Goldfinches hang on to it and pull out the seeds one by one.",
		"more": "A stem left standing gives small bees a place to spend the winter."},

	"caddis_case": {"place": "prairie", "where": "creek", "seasons": [], "name": "Caddisfly case", "when": "Creek bottom", "how": CREEK,
		"clue": "A little tube of sand grains is walking along the bottom",
		"fact": "A young caddisfly builds this tube around itself, stuck together with silk.",
		"more": "Grown up, it looks like a small brown moth and lives for a few weeks."},
	"river_mussel": {"place": "prairie", "where": "creek", "seasons": [], "name": "River mussel shell", "when": "Creek bottom", "how": CREEK,
		"clue": "A dark shell lies half open in the gravel",
		"fact": "One mussel can clean many gallons of water a day as it feeds.",
		"more": "Its young ride along on the gills of a fish before they settle down."},
	"raccoon_tracks": {"place": "prairie", "where": "creek", "seasons": [], "name": "Raccoon tracks", "when": "Creek bottom", "how": CREEK,
		"clue": "Something with little hands was here last night",
		"fact": "Its front prints look like tiny hands. It feels for food under the water.",
		"more": "Wet paws feel even more, so a raccoon can find supper without looking."},

	"trillium": {"place": "mossy", "where": "gully", "seasons": [SPRING], "name": "Western trillium", "when": "Fern gully", "how": GULLY,
		"clue": "Three white petals have opened over three leaves",
		"fact": "A trillium may take seven years or more to bloom for the first time.",
		"more": "The petals turn pink as they age. Ants carry the seeds away and plant them."},
	"fiddleheads": {"place": "mossy", "where": "gully", "seasons": [SPRING], "name": "Sword fern", "when": "Fern gully", "how": GULLY,
		"clue": "Green fists are uncurling from the ground",
		"fact": "Each new frond comes up curled, which protects the soft tip.",
		"more": "A sword fern stays green all winter. One clump can have a hundred fronds."},
	"maidenhair": {"place": "mossy", "where": "gully", "seasons": [SUMMER, AUTUMN], "name": "Maidenhair fern", "when": "Fern gully", "how": GULLY,
		"clue": "A fan of green lace trembles on a black stem",
		"fact": "Water rolls off its fronds in beads and leaves them dry.",
		"more": "It likes to stand where a waterfall or a spring keeps the air damp."},
	"hair_ice": {"place": "mossy", "where": "gully", "seasons": [WINTER], "name": "Hair ice", "when": "Fern gully", "how": GULLY,
		"clue": "A dead branch has grown silky white hair",
		"fact": "A fungus in the wood shapes the ice into hairs as fine as silk.",
		"more": "It forms on calm, damp nights just below freezing, and melts in the first sun."},

	"morel": {"place": "mossy", "where": "wild", "seasons": [SPRING], "name": "Morel", "when": "Mushroom glade", "how": GLADE,
		"clue": "A little honeycomb stands on a stalk",
		"fact": "It is hollow all the way from its cap to its foot.",
		"more": "Morels often come up in the spring after a fire."},
	"fairy_ring": {"place": "mossy", "where": "wild", "seasons": [SPRING, SUMMER, AUTUMN], "name": "Fairy ring", "when": "Mushroom glade", "how": GLADE,
		"clue": "Small caps are standing in a circle",
		"fact": "One fungus grows outward underground, and its mushrooms come up along the edge.",
		"more": "Some rings are hundreds of years old. The grass around them grows extra green."},
	"amethyst_deceiver": {"place": "mossy", "where": "wild", "seasons": [SUMMER, AUTUMN], "name": "Amethyst deceiver", "when": "Mushroom glade", "how": GLADE,
		"clue": "Something purple is hiding among the leaves",
		"fact": "It fades to a pale tan as it dries, which fools people who look for it.",
		"more": "Its threads trade water for sugar with the roots of a tree."},
	"puffball": {"place": "mossy", "where": "wild", "seasons": [SUMMER, AUTUMN], "name": "Pear-shaped puffball", "when": "Mushroom glade", "how": GLADE,
		"clue": "Pale little pears are sitting on old wood",
		"fact": "When it is ripe, a raindrop is enough to make it puff out its spores.",
		"more": "One puffball holds millions of spores. Hardly any of them land where they can grow."},
	"velvet_shank": {"place": "mossy", "where": "wild", "seasons": [WINTER], "name": "Velvet shank", "when": "Mushroom glade", "how": GLADE,
		"clue": "Orange caps are shining in the cold",
		"fact": "This mushroom can freeze solid, thaw and go on growing.",
		"more": "Its dark stalk feels like velvet. The white kind sold in shops grew in the dark."},
	"jelly_ear": {"place": "mossy", "where": "wild", "seasons": [], "name": "Jelly ear", "when": "Mushroom glade", "how": GLADE,
		"clue": "The elder is listening",
		"fact": "It shrivels in dry weather and swells up again after rain.",
		"more": "It feels like a soft, cool ear, and grows mostly on elder."},

	"oyster_mushroom": {"place": "mossy", "where": "log", "seasons": [], "name": "Oyster mushroom", "when": "Mushroom logs", "how": LOGS,
		"clue": "A log could grow gray shelves",
		"fact": "It catches tiny worms in the wood and digests them.",
		"more": "It grows even in the cool months, in tiers like roof tiles."},
	"shiitake": {"place": "mossy", "where": "log", "seasons": [SPRING, SUMMER, AUTUMN], "name": "Shiitake", "when": "Mushroom logs", "how": LOGS,
		"clue": "A log could wear cracked brown caps",
		"fact": "People in East Asia have grown it on logs for about 800 years.",
		"more": "A cold shower wakes the log, and mushrooms come up within a week."},
	"lions_mane": {"place": "mossy", "where": "log", "seasons": [SUMMER, AUTUMN], "name": "Lion's mane", "when": "Mushroom logs", "how": LOGS,
		"clue": "A log could grow a white beard",
		"fact": "It has no cap. Its spores fall from hundreds of soft, hanging spines.",
		"more": "In the wild it grows high on old hardwood trees, and is rare in many places."},

	"slime_mold": {"place": "mossy", "where": "giant", "seasons": [SUMMER, AUTUMN], "name": "Slime mold", "when": "Fallen giant", "how": GIANT,
		"clue": "Something yellow has moved since yesterday",
		"fact": "It creeps over wood to look for food, about as fast as a fingernail grows in a day.",
		"more": "It has no brain, yet it can find the shortest way through a maze."},

	"soldanella": {"place": "alpine", "where": "melt", "seasons": [SPRING, SUMMER], "name": "Alpine snowbell", "when": "High meadow, as the snow leaves", "how": MELT,
		"clue": "Fringed bells are standing in the snow",
		"fact": "Its dark buds soak up sunlight and melt a hole in the last of the snow.",
		"more": "It makes its buds the summer before, so that it can flower the moment spring arrives."},
	"snow_crocus": {"place": "alpine", "where": "melt", "seasons": [SPRING, SUMMER], "name": "Mountain crocus", "when": "High meadow, a week after the snow", "how": MELT,
		"clue": "White and purple cups have opened on brown grass",
		"fact": "It closes its cup at night and in cold weather, to keep the pollen dry.",
		"more": "It grows from a round store of food in the soil, which shrinks and is made anew every year."},
	"mountain_avens": {"place": "alpine", "where": "melt", "seasons": [SPRING, SUMMER, AUTUMN], "name": "Mountain avens", "when": "High meadow, weeks after the snow", "how": MELT,
		"clue": "Eight cream petals are turning with the sun",
		"fact": "Its flower follows the sun like a dish. Small flies come in to get warm.",
		"more": "Its leaves turn up in old lake mud, and gave their name to a cold time long ago, the Younger Dryas."},
	"avens_seed": {"place": "alpine", "where": "melt", "seasons": [SUMMER, AUTUMN], "name": "Avens in seed", "when": "High meadow, late in the year", "how": MELT,
		"clue": "Silver wigs are shining on short stalks",
		"fact": "Each silky plume carries one seed away on the wind.",
		"more": "In damp air the plumes twist shut, and on a dry day they open and let go."},
	"ermine_tracks": {"place": "alpine", "where": "snow", "seasons": [WINTER, SPRING], "name": "Ermine tracks", "when": "High meadow, under snow", "how": TRACKS,
		"clue": "Small paws in pairs, a long leap apart",
		"fact": "It bounds along, and its hind feet land right where its front feet were.",
		"more": "Where the tracks stop, it dived. It hunts through tunnels under the snow."},
	"ptarmigan_tracks": {"place": "alpine", "where": "snow", "seasons": [WINTER, SPRING], "name": "Ptarmigan tracks", "when": "High meadow, under snow", "how": TRACKS,
		"clue": "Fat, blurry toes, one foot close in front of the other",
		"fact": "Feathers on its toes blur the print, and keep the bird from sinking in.",
		"more": "Marks like two fans beside the last step are where its wings touched the snow."},

	"houseleek": {"place": "alpine", "where": "scree", "seasons": [SUMMER, AUTUMN], "name": "Mountain houseleek", "when": "Scree slope", "how": SCREE,
		"clue": "A green rose is growing out of bare stones",
		"fact": "Its fat leaves store water, so it can live on almost no soil at all.",
		"more": "People once planted its cousin on their roofs to keep lightning away."},
	"purple_saxifrage": {"place": "alpine", "where": "scree", "seasons": [SPRING], "name": "Purple saxifrage", "when": "Scree slope", "how": SCREE,
		"clue": "A purple cushion lies on a cold rock",
		"fact": "It flowers higher up and farther north than almost any other plant.",
		"more": "The cushion traps still air, and can be much warmer inside than the wind above it."},
	"alpine_toadflax": {"place": "alpine", "where": "scree", "seasons": [SUMMER, AUTUMN], "name": "Alpine toadflax", "when": "Scree slope", "how": SCREE,
		"clue": "Little violet mouths with orange lips",
		"fact": "The scree slides, and this plant slides with it. A torn shoot just takes root again.",
		"more": "The mouth stays shut until a bumblebee, which is heavy enough, lands on the lip."},

	"cotton_grass": {"place": "alpine", "where": "lake", "seasons": [SUMMER, AUTUMN], "name": "Cotton grass", "when": "Mountain lake", "how": LAKE,
		"clue": "White tufts are nodding on the wet shore",
		"fact": "The tufts are not flowers. Each hair helps a seed to fly.",
		"more": "The hairs are too brittle to spin, but people once stuffed pillows with them."},
	"ice_bubbles": {"place": "alpine", "where": "lake", "seasons": [WINTER, SPRING], "name": "Frozen bubbles", "when": "Mountain lake", "how": LAKE,
		"clue": "White coins are stacked inside the ice",
		"fact": "Gas rises from the mud, and the ice grows down around it, bubble under bubble.",
		"more": "Clear ice has almost no air in it, so it looks as dark as the water below."},
	"frost_flowers": {"place": "alpine", "where": "lake", "seasons": [WINTER, SPRING], "name": "Frost flowers", "when": "Mountain lake", "how": LAKE,
		"clue": "White feathers have grown on the new ice",
		"fact": "They grow on still, very cold mornings, straight out of the damp air above thin ice.",
		"more": "They are so thin that a warm breath melts them."},

	"sea_sparkle": {"place": "lagoon", "where": "glow", "seasons": [], "name": "Glowing water", "when": "Mangrove boardwalk, after 8 PM", "how": "Stir the water by the mangrove boardwalk of Lagoon Isle after dark.",
		"clue": "The water shines where it is touched",
		"fact": "Each spark is a living thing too small to see. It flashes when the water moves.",
		"more": "The flash may startle whoever wants to eat it, and shows that one to bigger hunters."},
	"mistletoe": {"place": "hollow", "where": "orchard", "seasons": [WINTER], "name": "Mistletoe", "when": "Old orchard", "how": ORCHARD,
		"clue": "A green ball hangs in a bare tree",
		"fact": "It lives on the tree and drinks its sap, but makes its own sugar with green leaves.",
		"more": "A thrush wipes the sticky seed off its bill onto a branch, and that is how a new one is planted."},
	"bluebells": {"place": "hollow", "where": "wood", "seasons": [SPRING], "name": "Bluebells", "when": "Hazel wood", "how": HAZEL,
		"clue": "A blue haze lies under the trees",
		"fact": "They flower before the leaves above them open and take the light.",
		"more": "A carpet of them can be hundreds of years old. The bulbs move deeper every year."},
	"primroses": {"place": "hollow", "where": "wood", "seasons": [SPRING], "name": "Primroses", "when": "Hazel wood", "how": HAZEL,
		"clue": "Pale yellow flowers open on the bank",
		"fact": "Some plants have a long style and others a short one, so that bees carry pollen between the two kinds.",
		"more": "The name means first rose, though it is no rose at all."},
	"hazel_catkins": {"place": "hollow", "where": "wood", "seasons": [WINTER], "name": "Hazel catkins", "when": "Hazel wood", "how": HAZEL,
		"clue": "Yellow tassels swing on bare twigs",
		"fact": "The catkins give pollen to the wind. The flower that becomes a nut is a tiny red tuft on a bud.",
		"more": "They were ready in autumn, small and tight, and waited for a mild day in winter."},
	"snakes_head": {"place": "hollow", "where": "meadow", "seasons": [SPRING], "name": "Snake's head fritillary", "when": "Water meadow", "how": MEADOW,
		"clue": "Checkered bells nod in the damp grass",
		"fact": "It grows where a meadow floods in winter and is mown only after the seeds have dropped.",
		"more": "A white one turns up here and there among the purple ones."},
	"marsh_marigold": {"place": "hollow", "where": "meadow", "seasons": [SPRING], "name": "Marsh marigold", "when": "Water meadow", "how": MEADOW,
		"clue": "Gold shines at the edge of the water",
		"fact": "What look like petals are sepals. They shine in light that we cannot see, and bees can.",
		"more": "Its seeds float away and start a new clump downstream."},
}
