extends RefCounted
## One thing to discover each morning in every garden but Cottage Hollow, which has its own
## outings. What and where follow from the nights that have passed, so every player's computer
## agrees and one sleep brings something new to all the gardens. A find that is not looked at
## costs nothing, and comes round again.

const REACH := 2.45
## Finds lie by the sea, by the pond, among trees or in the open. Each has this many places.
const SPOTS_EACH := 6
const APART := 9.0
## A landmark points the way when a find lies this close to its line from the garden.
const IN_LINE := 0.35
const GRID := 1.5
## The far part of the garden, where there is little else.
const NEAREST := 22.0
## The strand lies between these heights above the sea, on the bare sand.
const WET := 0.3
const STRAND := 1.3
const SPRING := GardenCalendar.Season.SPRING
const SUMMER := GardenCalendar.Season.SUMMER
const AUTUMN := GardenCalendar.Season.AUTUMN
const WINTER := GardenCalendar.Season.WINTER

## "name" is said when it is found, "clue" before, and "fact" is what the journal keeps.
const FINDS := {
	"thrift": {"place": "seaside", "where": "open", "seasons": [SPRING, SUMMER], "name": "Sea thrift",
		"clue": "Pink cushions are in bloom", "verb": "Kneel by the cushion",
		"fact": "Thrift grows in tight cushions that shrug off salt spray and wind."},
	"anemone": {"place": "seaside", "where": "shore", "seasons": [], "name": "Beadlet anemone",
		"clue": "Something red is stuck in a rock pool", "verb": "Peer into the pool",
		"fact": "Out of the water a beadlet anemone folds into a red blob. Under it, the tentacles open."},
	"hermit_crab": {"place": "seaside", "where": "shore", "seasons": [], "name": "Hermit crab",
		"clue": "A shell is walking about in a rock pool", "verb": "Watch the shell",
		"fact": "Hermit crabs borrow empty snail shells, and move to a bigger one as they grow."},
	"starfish": {"place": "seaside", "where": "shore", "seasons": [], "name": "Common starfish",
		"clue": "Five orange arms rest in a rock pool", "verb": "Count its arms",
		"fact": "A starfish that loses an arm can slowly grow a new one."},
	"limpet": {"place": "seaside", "where": "shore", "seasons": [], "name": "Common limpet",
		"clue": "A sea stone carries a little pointed hat", "verb": "Look at the limpet",
		"fact": "A limpet grazes when the tide is in, then goes back to its own spot on the rock."},
	"mermaids_purse": {"place": "seaside", "where": "shore", "seasons": [AUTUMN, WINTER], "name": "Mermaid's purse",
		"clue": "The wind has blown a dark little purse ashore", "verb": "Open the purse",
		"fact": "It is the empty egg case of a small shark or a skate. The young one has swum away."},

	"pasqueflower": {"place": "prairie", "where": "open", "seasons": [SPRING], "name": "Pasqueflower",
		"clue": "A furry purple flower is up early", "verb": "Stroke the petals",
		"fact": "One of the first prairie flowers of spring. Its silky hairs help it bear the cold."},
	"compass_plant": {"place": "prairie", "where": "open", "seasons": [SUMMER, AUTUMN], "name": "Compass plant",
		"clue": "A tall yellow flower points the way", "verb": "Read the leaves",
		"fact": "Its leaves line up north and south, which keeps them out of the hot midday sun."},
	"bee_nest": {"place": "prairie", "where": "open", "seasons": [SPRING, SUMMER], "name": "Bumblebee nest",
		"clue": "Listen for humming from an old mouse hole", "verb": "Listen at the hole",
		"fact": "Many bumblebee queens start their nests in burrows that mice have left."},
	"goldenrod_gall": {"place": "prairie", "where": "open", "seasons": [AUTUMN, WINTER], "name": "Goldenrod gall",
		"clue": "A goldenrod stem has a round lump in it", "verb": "Look at the lump",
		"fact": "A fly grub spends the winter inside, and flies out in spring."},
	"bluestem": {"place": "prairie", "where": "open", "seasons": [AUTUMN, WINTER], "name": "Little bluestem",
		"clue": "One tuft of grass glows copper red", "verb": "Part the grass",
		"fact": "Most of this grass is out of sight. Its roots go down deeper than a gnome is tall."},
	"vole_run": {"place": "prairie", "where": "wood", "seasons": [], "name": "Vole run",
		"clue": "Someone small has made a tunnel through the grass", "verb": "Look along the tunnel",
		"fact": "Prairie voles clip the grass to keep their little roads clear."},
	"flicker_feather": {"place": "prairie", "where": "wood", "seasons": [], "name": "Flicker feather",
		"clue": "A feather with a golden shaft has come down", "verb": "Pick up the feather",
		"fact": "Flickers are woodpeckers that like the ground, where they lick up ants."},
	"sea_lily": {"place": "prairie", "where": "open", "seasons": [], "name": "Sea lily fossil",
		"clue": "Little stone rings are poking out of a rock", "verb": "Count the rings",
		"fact": "The rings are bits of sea lily stem. Long ago a shallow sea lay over the prairie."},

	"wood_anemone": {"place": "mossy", "where": "wood", "seasons": [SPRING], "name": "Wood anemone",
		"clue": "White stars have opened under the trees", "verb": "Admire the stars",
		"fact": "Wood anemones spread so slowly that a big patch is a sign of a very old wood."},
	"elf_cup": {"place": "mossy", "where": "wood", "seasons": [WINTER, SPRING], "name": "Scarlet elf cup",
		"clue": "Tiny red cups sit on a fallen branch", "verb": "Look into the cups",
		"fact": "This fungus fruits on dead sticks in the cold months, when little else does."},
	"chanterelle": {"place": "mossy", "where": "wood", "seasons": [SUMMER, AUTUMN], "name": "Chanterelle",
		"clue": "Something golden is pushing up through the moss", "verb": "Look under the cap",
		"fact": "Under the cap are blunt ridges, not thin blades. It trades with the roots of nearby trees."},
	"fly_agaric": {"place": "mossy", "where": "wood", "seasons": [AUTUMN], "name": "Fly agaric",
		"clue": "A red cap with white spots has come up overnight", "verb": "Admire it from a step away",
		"fact": "Poisonous, so only for looking at. It feeds birches and pines, and they feed it."},
	"turkey_tail": {"place": "mossy", "where": "wood", "seasons": [], "name": "Turkey tail",
		"clue": "An old log is wearing striped fans", "verb": "Look at the stripes",
		"fact": "This fungus slowly turns fallen wood back into soil."},
	"red_eft": {"place": "mossy", "where": "pond", "seasons": [SPRING, SUMMER, AUTUMN], "name": "Red eft",
		"clue": "A little orange walker is out in the damp", "verb": "Say hello",
		"fact": "A young newt. It wanders the woods for a few years, then goes back to the water for good."},
	"owl_pellet": {"place": "mossy", "where": "wood", "seasons": [], "name": "Owl pellet",
		"clue": "An owl has left something fuzzy under a tree", "verb": "Look inside the pellet",
		"fact": "Owls swallow supper whole, then cough up the bones and fur in a tidy bundle."},
	"antler": {"place": "mossy", "where": "wood", "seasons": [WINTER, SPRING], "name": "Red deer antler",
		"clue": "A stag has left something with points behind", "verb": "Count the points",
		"fact": "Stags drop their antlers at the end of winter, and grow a new pair by autumn."},
	"yellow_brain": {"place": "mossy", "where": "wood", "seasons": [AUTUMN, WINTER], "name": "Yellow brain",
		"clue": "Something golden and wobbly is growing on a branch", "verb": "Give it a gentle poke",
		"fact": "This jelly fungus shrivels when it is dry, and swells up again in the rain."},

	"gentian": {"place": "alpine", "where": "open", "seasons": [SPRING, SUMMER], "name": "Spring gentian",
		"clue": "A spot of the deepest blue is in the turf", "verb": "Kneel by the blue",
		"fact": "Its flowers open in sunshine and close again when clouds come over."},
	"edelweiss": {"place": "alpine", "where": "open", "seasons": [SUMMER], "name": "Edelweiss",
		"clue": "A woolly white star is in flower", "verb": "Look at the wool",
		"fact": "The white wool shields it from strong mountain sun and drying wind."},
	"moss_campion": {"place": "alpine", "where": "open", "seasons": [SUMMER], "name": "Moss campion",
		"clue": "A stone seems to have grown pink flowers", "verb": "Warm your hands on it",
		"fact": "Inside the low cushion it can be much warmer than the mountain air."},
	"haypile": {"place": "alpine", "where": "wood", "seasons": [SUMMER, AUTUMN], "name": "Pika's haypile",
		"clue": "Somebody is making hay between the stones", "verb": "Look at the haypile",
		"fact": "Pikas do not sleep through winter. They dry flowers and grass and store them to eat."},
	"ptarmigan": {"place": "alpine", "where": "open", "seasons": [AUTUMN, WINTER], "name": "Ptarmigan feather",
		"clue": "A pure white feather has come down", "verb": "Pick up the feather",
		"fact": "Ptarmigans turn white for the winter, right down to their feathered feet."},
	"hare_tracks": {"place": "alpine", "where": "open", "seasons": [WINTER], "name": "Mountain hare tracks",
		"clue": "Fresh prints cross the ground", "verb": "Read the tracks",
		"fact": "A running hare lands its big hind feet in front of its small front ones."},
	"map_lichen": {"place": "alpine", "where": "open", "seasons": [], "name": "Map lichen",
		"clue": "A boulder has a yellow and black map on it", "verb": "Read the map",
		"fact": "It grows less than a millimeter a year, so a big patch can be centuries old."},
	"pink_snow": {"place": "alpine", "where": "open", "seasons": [SPRING, SUMMER], "name": "Pink snow",
		"clue": "A patch of old snow has turned pink", "verb": "Look at the snow",
		"fact": "Tiny algae live in lasting snow. Their red color works as a sunscreen."},
	"crystal": {"place": "alpine", "where": "open", "seasons": [], "name": "Rock crystal",
		"clue": "Something clear is glinting among the stones", "verb": "Look through the crystal",
		"fact": "It grew very slowly from hot water in a crack, deep inside the mountain."},
	"ammonite": {"place": "alpine", "where": "open", "seasons": [], "name": "Ammonite",
		"clue": "A stone has a curled shell inside it", "verb": "Trace the curl",
		"fact": "This rock was once the floor of a sea. The animal lived in the last room of its shell."},

	"vanilla_flower": {"place": "lagoon", "where": "wood", "seasons": [SPRING], "name": "Vanilla flower",
		"clue": "A pale flower has opened on a climbing vine", "verb": "Pollinate the flower",
		"fact": "Each flower opens for just one day. Away from its home in Mexico, people pollinate it by hand."},
	"coconut": {"place": "lagoon", "where": "shore", "seasons": [], "name": "Sprouting coconut",
		"clue": "A coconut has come ashore with a green shoot", "verb": "Look at the shoot",
		"fact": "Coconuts float, and can sprout on a beach far from the tree they fell from."},
	"mangrove": {"place": "lagoon", "where": "shore", "seasons": [], "name": "Red mangrove seedling",
		"clue": "A green spear is standing in the mud", "verb": "Look at the seedling",
		"fact": "Its seeds sprout while still on the tree, then drop and drift off to take root."},
	"fiddler_crab": {"place": "lagoon", "where": "shore", "seasons": [], "name": "Fiddler crab",
		"clue": "Someone by the water is waving one big claw", "verb": "Wave back",
		"fact": "Only males have the big claw. They wave it at females, and at each other."},
	"turtle_trail": {"place": "lagoon", "where": "shore", "seasons": [SUMMER], "name": "Turtle trail",
		"clue": "Wide tracks lead up from the sea", "verb": "Follow the tracks",
		"fact": "Sea turtles come back to nest in the same part of the world where they hatched."},
	"heliconia": {"place": "lagoon", "where": "wood", "seasons": [SUMMER, AUTUMN], "name": "Lobster claw",
		"clue": "Red claws are standing among the leaves", "verb": "Look inside a claw",
		"fact": "This heliconia keeps its real flowers inside the red claws, where hummingbirds reach them."},
	"jellyfish": {"place": "lagoon", "where": "shore", "seasons": [], "name": "Upside-down jellyfish",
		"clue": "Something frilly is lying on its back in a warm pool", "verb": "Peer into the pool",
		"fact": "It lies on its back so that the algae living in its arms get sunlight to make food."},

	# These live in the rock pools of the Seaside Terrace, and show at low tide. See grounds.gd.
	"shore_crab": {"place": "seaside", "where": "pool", "seasons": [], "name": "Shore crab",
		"clue": "Something scuttles sideways", "verb": "",
		"fact": "A crab outgrows its shell. It backs out of the old one and hides until the new one is hard."},
	"blenny": {"place": "seaside", "where": "pool", "seasons": [], "name": "Rock blenny",
		"clue": "Two eyes watch from a ledge", "verb": "",
		"fact": "This little fish has no scales, only slippery skin, and can wait out the tide under damp weed."},
	"prawn": {"place": "seaside", "where": "pool", "seasons": [], "name": "Rockpool prawn",
		"clue": "Something nearly see-through darts back", "verb": "",
		"fact": "You can see right through it to its supper. A flick of the tail shoots it backward."},
	"urchin": {"place": "seaside", "where": "pool", "seasons": [], "name": "Purple sea urchin",
		"clue": "A purple ball of spines sits in a hollow", "verb": "",
		"fact": "It scrapes a snug hollow in the rock with its five teeth, and holds a shell or weed as a sunshade."},
	"brittle_star": {"place": "seaside", "where": "pool", "seasons": [], "name": "Brittle star",
		"clue": "Five thin arms wriggle under a stone", "verb": "",
		"fact": "It rows along with its arms. A caught arm breaks off, and a new one grows."},
	"sea_slug": {"place": "seaside", "where": "pool", "seasons": [], "name": "Sea slug",
		"clue": "Something frilled and bright is creeping", "verb": "",
		"fact": "Some sea slugs eat anemones, and keep the stings in their own frills."},
	"cushion_star": {"place": "seaside", "where": "pool", "seasons": [], "name": "Cushion star",
		"clue": "A plump little star clings on", "verb": "",
		"fact": "It is a starfish with very short arms, no wider than a gnome's hat brim."},
	"chiton": {"place": "seaside", "where": "pool", "seasons": [], "name": "Chiton",
		"clue": "A small suit of armor is stuck to the rock", "verb": "",
		"fact": "Eight plates cover its back, so it can bend to fit the rock, or curl up if it falls off."},
	"snakelocks": {"place": "seaside", "where": "pool", "seasons": [], "name": "Snakelocks anemone",
		"clue": "Green arms with purple tips are waving", "verb": "",
		"fact": "Tiny algae in its arms make food from sunlight, so it picks the brightest pools."},
	"dog_whelk": {"place": "seaside", "where": "pool", "seasons": [], "name": "Dog whelk",
		"clue": "A thick pointed shell is on the move", "verb": "",
		"fact": "This snail drills a neat hole through a barnacle or a mussel to reach its meal."},
}

## Something else to learn the next time it is found.
const MORE := {
	"thrift": "Its old name is sea pink. Bees and butterflies come to it for nectar.",
	"anemone": "Its young grow inside it, and come out of its mouth as tiny anemones.",
	"hermit_crab": "Hermit crabs may line up by size, so that each can move into the next one's shell.",
	"starfish": "It has a simple eye at the tip of every arm, just enough to tell light from dark.",
	"limpet": "A limpet's tiny teeth are among the strongest things that any animal makes.",
	"mermaids_purse": "The curly strings on some of them hold the egg to seaweed while the young one grows.",
	"pasqueflower": "Its name comes from an old word for Easter, which is about when it flowers.",
	"compass_plant": "Its root can reach down 15 feet, and one plant can live for many decades.",
	"bee_nest": "The first bees of the year are small. Later ones have more sisters to feed them, and grow bigger.",
	"goldenrod_gall": "Chickadees and woodpeckers peck these open in winter to get at the grub.",
	"bluestem": "Its fluffy seeds feed small birds all through winter.",
	"vole_run": "Prairie voles often stay with one partner for life, and raise their young together.",
	"flicker_feather": "The shafts are yellow on eastern flickers, and red on western ones.",
	"sea_lily": "Sea lilies are animals, related to starfish. A few kinds still live in the deep sea.",
	"wood_anemone": "The flowers close up and nod at night, and when it rains.",
	"elf_cup": "A cup can let go of its spores all at once, with a puff and a faint hiss.",
	"chanterelle": "Many people think it smells of apricots.",
	"fly_agaric": "The white spots are scraps of the skin that wrapped it when it was small.",
	"turkey_tail": "Turn a fan over and the underside is full of tiny holes, where the spores come out.",
	"red_eft": "The bright color warns birds that its skin is poisonous.",
	"owl_pellet": "People who study owls sort through pellets to learn what the owls have been eating.",
	"antler": "Mice and squirrels gnaw old antlers for the minerals in them.",
	"yellow_brain": "It does not eat the wood. It feeds on another fungus that lives there.",
	"gentian": "The flower is a long, narrow tube, so it suits butterflies and moths with long tongues.",
	"edelweiss": "The white star is made of leaves. The real flowers are the small yellow heads in the middle.",
	"moss_campion": "A cushion grows very slowly, and can live for more than a hundred years.",
	"haypile": "A pika calls with a sharp squeak to warn its neighbors of danger.",
	"ptarmigan": "In summer the same bird is speckled brown, to match the stones.",
	"hare_tracks": "The hare's coat turns white for winter too, all but the tips of its ears.",
	"map_lichen": "A lichen is a fungus and an alga living together as one.",
	"pink_snow": "Some people call it watermelon snow, for the color. It is not for eating.",
	"crystal": "Rock crystal is quartz, which is also what most beach sand is made of.",
	"ammonite": "Its nearest living relatives are squid, cuttlefish and octopuses.",
	"vanilla_flower": "The pod takes about nine months to ripen, and only smells of vanilla once it is cured.",
	"coconut": "The young palm lives on the food inside the nut for its first months.",
	"mangrove": "Its arching roots shelter young fish, and take the force out of waves.",
	"fiddler_crab": "A male that loses his big claw can grow a new one.",
	"turtle_trail": "The warmth of the sand decides whether the eggs hatch as males or females.",
	"heliconia": "Some small bats fold its big leaves into tents to sleep under.",
	"jellyfish": "It can sting without being touched, by letting tiny stinging grains drift in the water.",
	"shore_crab": "Turn a crab over and look at the flap underneath. It is narrow on a male and wide on a female.",
	"blenny": "The father guards the eggs in a crack, and fans them with his fins.",
	"prawn": "Its long feelers reach farther than its body, and tell it what is close by in the dark.",
	"urchin": "Between the spines are hundreds of little tube feet, each with a sucker at the end.",
	"brittle_star": "It has no eyes to speak of, yet its whole skin can tell light from shadow.",
	"sea_slug": "The two feelers on its head smell the water, and lead it to its next meal.",
	"cushion_star": "It eats by pushing its stomach out over its food, and pulling it back in afterward.",
	"chiton": "Its tiny teeth are tipped with iron, hard enough to scrape algae off stone.",
	"snakelocks": "It can hardly pull its arms in, so it lives where the pool never dries out.",
	"dog_whelk": "Its eggs are laid in yellow cases like grains of wheat, stuck under a ledge.",
}

static var _spots: Dictionary[String, Dictionary] = {}


## Everything that can turn up in a garden, in the order of the journal.
static func of(place_id: String) -> Array:
	return FINDS.keys().filter(func(id: String) -> bool: return FINDS[id]["place"] == place_id and FINDS[id]["where"] != "pool")


## What there is to find in a garden after this many nights, or "" where there is nothing.
## Finds take turns, so each one comes round in its season.
static func on(place_id: String, day: int, nights: int) -> String:
	var season := GardenCalendar.season_of(day)
	var pool := of(place_id).filter(func(id: String) -> bool: return FINDS[id]["seasons"].is_empty() or season in FINDS[id]["seasons"])
	return "" if pool.is_empty() else pool[posmod(nights + place_id.length(), pool.size())]


static func is_found(market: Market, place_id: String) -> bool:
	return market.finds_seen.get(place_id, -1) == market.nights


static func spot(place: Place, id: String, nights: int) -> Vector2:
	var choices: Array = _spots_in(place)[FINDS[id]["where"]]
	# One place further each night and two after a full round, so no place comes twice in a row.
	var step := nights + place.id.length()
	return choices[(step + step / choices.size()) % choices.size()]


## Every place in a garden where something may turn up.
static func spots_of(place: Place) -> PackedVector2Array:
	var spots := PackedVector2Array()
	for where: String in _spots_in(place):
		spots.append_array(PackedVector2Array(_spots_in(place)[where]))
	return spots


static func token(id: String, nights: int) -> String:
	return "local/%s/%d" % [id, nights]


## The news of a garden from afar. It leaves out where to look, which takes the lie of the land
## to work out, and a garden's land is only built once somebody goes there.
static func news(place: Place, day: int, market: Market) -> String:
	var id := on(place.id, day, market.nights)
	if id == "" or is_found(market, place.id):
		return clue(place, day, market)
	return FINDS[id]["clue"] + "."


## Where to look, or what it was once it has been found.
static func clue(place: Place, day: int, market: Market) -> String:
	var id := on(place.id, day, market.nights)
	if id == "":
		return ""
	if is_found(market, place.id):
		return "Found today: %s." % FINDS[id]["name"].to_lower()
	return "%s. Look %s." % [FINDS[id]["clue"], describe(place.map(), spot(place, id, market.nights))]


## A few words for a spot, from what stands nearest to it.
static func describe(map: MapData, at: Vector2) -> String:
	var marks := {
		"the pond": map.pond, "the cottage": map.cottage, "the market": map.market, "the Mole Road": map.tunnel,
		"the garden bell": map.botanical,
	}
	for id in map.homes:
		marks["%s's house" % Neighbor.find(id).title] = map.homes[id]
	var gaps := {}
	for mark: String in marks:
		gaps[mark] = at.distance_to(marks[mark])
	var nearest: Array = marks.keys()
	nearest.sort_custom(func(a: String, b: String) -> bool: return gaps[a] < gaps[b])
	var beach := "on the beach, " if map.height_at(at.x, at.y) < map.sea + STRAND else ""
	if gaps[nearest[0]] < 10.0:
		return beach + "near " + nearest[0]
	# Straight on from the garden, past a landmark on the same line.
	for mark: String in nearest:
		if at.length() > marks[mark].length() + 4.0 and marks[mark].length() > 8.0 and absf(at.angle_to(marks[mark])) < IN_LINE:
			return "%sout past %s" % [beach, mark]
	var pair := [nearest[0], nearest[1]]
	var best := INF
	for a: String in marks:
		for b: String in marks:
			var detour: float = (gaps[a] + gaps[b]) / maxf(marks[a].distance_to(marks[b]), 0.1)
			if a < b and gaps[a] + gaps[b] < 60.0 and detour < best:
				best = detour
				pair = [a, b]
	if best < 1.25:
		return "%sbetween %s and %s" % [beach, pair[0], pair[1]]
	return "%sa short walk from %s, toward %s" % [beach, nearest[0], nearest[1]]


## Checks a request and returns what changed. A seed always comes along on somebody's boots.
static func look(request: String, place: Place, day: int, market: Market, feet: Vector2) -> Dictionary:
	var id := on(place.id, day, market.nights)
	if id == "" or is_found(market, place.id) or request != token(id, market.nights):
		return {}
	if feet.distance_to(spot(place, id, market.nights)) > REACH:
		return {}
	var is_new := not market.finds.has(id)
	market.finds[id] = market.finds.get(id, 0) + 1
	market.finds_seen[place.id] = market.nights
	var gift := _seed_on_a_boot(place, day, market)
	market.seeds[gift.id] = market.seeds.get(gift.id, 0) + 1
	return {
		"market": market.to_dictionary(), "find": "local", "local_find": id,
		"discovery": "%s! %s\n%s %s." % [FINDS[id]["name"], MORE[id] if market.finds[id] % 2 == 0 else FINDS[id]["fact"],
			"New in your journal. You also found" if is_new else "You also found", gift.starts_text(1).to_lower()],
	}


static func _seed_on_a_boot(place: Place, day: int, market: Market) -> Species:
	var season := GardenCalendar.season_name(day)
	var pool := Species.all().filter(func(species: Species) -> bool:
		return species.tier == "common" and season in species.seasons and market.is_unlocked(species))
	return Species.find("radish") if pool.is_empty() else pool[hash([place.id, market.nights, "seed"]) % pool.size()]


# --- Places to look --------------------------------------------------------------------

## Worked out from the shape of the land, so they move with it if a garden grows.
static func _spots_in(place: Place) -> Dictionary:
	if not _spots.has(place.id):
		_spots[place.id] = _survey(place.map(), hash(place.id))
	return _spots[place.id]


static func _survey(map: MapData, start: int) -> Dictionary:
	var trees: Array = map.land["trees"].map(MapData.point_of)
	var clutter: Array = trees.duplicate()
	for group: String in ["bushes", "boulders", "mushrooms", "lanterns"]:
		clutter.append_array(map.land[group].map(MapData.point_of))
	for key: String in ["sign", "market_sign", "barrel", "barrow", "landmark"]:
		if map.land.has(key):
			clutter.append(MapData.point_of(map.land[key]))
	clutter.append_array([map.rod, map.botanical, map.ribbon_rack, map.tunnel, map.canoe_spot()])
	clutter.append_array(Array(map.nectar) + Array(map.mooncaps) + Array(map.festival_stops) + map.keepsakes.values())
	var open: Array[Vector2] = []
	var wood: Array[Vector2] = []
	var pond: Array[Vector2] = []
	var shore: Array[Vector2] = []
	# Past the old wall of a bigger garden only the beach is open to everyone.
	var steps := int((map.edge + (0.0 if map.land.has("grounds") else MapData.PADDLING)) / GRID)
	for z in range(-steps, steps + 1):
		for x in range(-steps, steps + 1):
			var at := Vector2(x, z) * GRID
			if not _is_clear(map, at, clutter):
				continue
			if map.height_at(at.x, at.y) < map.sea + STRAND:
				shore.append(at)
				continue
			var bank := map.pond_distance(at)
			if bank > 1.2 and bank < 5.0:
				pond.append(at)
			if at.length() < NEAREST or bank < 5.0:
				continue
			open.append(at)
			if trees.any(func(tree: Vector2) -> bool: return at.distance_to(tree) < 6.0):
				wood.append(at)
	return {"open": _spread(open, start), "wood": _spread(wood, start), "pond": _spread(pond, start, 4.0), "shore": _spread(shore, start)}


static func _is_clear(map: MapData, at: Vector2, clutter: Array) -> bool:
	if not map.is_free(at) or at.length() > map.reach_towards(at.angle()) - 3.0 or MapData.garden_distance(at) < 3.0 or map.stream_distance(at) < 0.5 or map.height_at(at.x, at.y) < map.sea + WET:
		return false
	if map.path_distance(at) < 1.8 or map.market_distance(at) < 2.5 or map.home_distance(at) < 5.5:
		return false
	if at.distance_to(map.cottage) < MapData.COTTAGE_RADIUS + 2.0 or map.pond_distance(at) < 1.2:
		return false
	if clutter.any(func(thing: Vector2) -> bool: return at.distance_to(thing) < 2.6):
		return false
	# Level enough to stand on.
	var height := map.height_at(at.x, at.y)
	for side: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		if absf(map.height_at(at.x + side.x, at.y + side.y) - height) > 0.45:
			return false
	return true


## A few spots well away from each other.
static func _spread(from: Array[Vector2], start: int, apart := APART) -> Array[Vector2]:
	var chosen: Array[Vector2] = []
	if not from.is_empty():
		chosen.append(from[start % from.size()])
	while chosen.size() < SPOTS_EACH and not from.is_empty():
		var best := from[0]
		var most := -1.0
		for at in from:
			var gap: float = chosen.map(func(other: Vector2) -> float: return at.distance_to(other)).min()
			if gap > most:
				most = gap
				best = at
		if most < apart:
			break
		chosen.append(best)
	return chosen
