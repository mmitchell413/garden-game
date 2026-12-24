extends RefCounted
## One thing to discover each morning in every garden but Cottage Hollow, which has its own
## outings. What and where follow from the nights that have passed, so every player's computer
## agrees and one sleep brings something new to all the gardens. A find that is not looked at
## costs nothing, and comes round again.

const REACH := 2.45
## Finds lie by the sea, by the pond, among trees or in the open. Each has this many places.
const SPOTS_EACH := 6
const APART := 9.0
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
		"clue": "Red claws are hanging among the leaves", "verb": "Look inside a claw",
		"fact": "This heliconia keeps its real flowers inside the red claws, where hummingbirds reach them."},
	"jellyfish": {"place": "lagoon", "where": "shore", "seasons": [], "name": "Upside-down jellyfish",
		"clue": "Something frilly is lying on its back in a warm pool", "verb": "Peer into the pool",
		"fact": "It lies on its back so that the algae living in its arms get sunlight to make food."},
}

static var _spots: Dictionary[String, Dictionary] = {}


## Everything that can turn up in a garden, in the order of the journal.
static func of(place_id: String) -> Array:
	return FINDS.keys().filter(func(id: String) -> bool: return FINDS[id]["place"] == place_id)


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
	return choices[hash([place.id, nights, "find"]) % choices.size()]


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
	return "%s %s." % [FINDS[id]["clue"], describe(place.map(), spot(place, id, market.nights))]


## A few words for a spot, from what stands nearest to it.
static func describe(map: MapData, at: Vector2) -> String:
	var marks := {
		"the pond": map.pond, "the cottage": map.cottage, "the market": map.market, "the Mole Road": map.tunnel,
		"the garden bell": map.botanical,
	}
	for id in map.homes:
		marks["%s's house" % Neighbor.find(id).title] = map.homes[id]
	var nearest := "the pond"
	for mark: String in marks:
		if at.distance_to(marks[mark]) < at.distance_to(marks[nearest]):
			nearest = mark
	var gap: float = at.distance_to(marks[nearest])
	if gap < 10.0:
		return "near " + nearest
	return "%s %s" % ["out past" if at.length() > marks[nearest].length() + 4.0 else "a short walk from", nearest]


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
		"discovery": "%s! %s\n%s %s." % [FINDS[id]["name"], FINDS[id]["fact"],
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
	var steps := int((map.edge + MapData.PADDLING) / GRID)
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
	if at.length() > map.reach_towards(at.angle()) - 3.0 or MapData.garden_distance(at) < 3.0 or map.stream_distance(at) < 0.5 or map.height_at(at.x, at.y) < map.sea + WET:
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
