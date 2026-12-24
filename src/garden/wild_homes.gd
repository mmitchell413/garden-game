extends RefCounted
## Which wild animals live in which garden. Every bird, insect and fish in the field guide has
## at least one home, chosen to suit the kind of land it likes. "seasons" lists when a bird is there,
## counted from spring, for the ones that move with the year.
const GUIDE := preload("res://src/garden/field_guide.gd")
const ALL_YEAR := [0, 1, 2, 3]
const WARM := [0, 1]
const COLD := [2, 3]

const BIRDS := {
	"hollow": {
		"Northern cardinal": ALL_YEAR, "Carolina wren": ALL_YEAR, "Blue jay": ALL_YEAR, "Great tit": ALL_YEAR,
		"Black-capped chickadee": ALL_YEAR, "House finch": ALL_YEAR, "European greenfinch": ALL_YEAR,
		"American goldfinch": ALL_YEAR, "Baltimore oriole": WARM, "Cedar waxwing": COLD, "Purple finch": COLD,
	},
	"prairie": {
		"Horned lark": ALL_YEAR, "European starling": ALL_YEAR, "American goldfinch": ALL_YEAR, "House finch": ALL_YEAR,
		"Orchard oriole": WARM, "Indigo bunting": WARM, "Snow bunting": [3],
	},
	"mossy": {
		"Eurasian jay": ALL_YEAR, "Red-breasted nuthatch": ALL_YEAR, "Black-capped chickadee": ALL_YEAR, "Great tit": ALL_YEAR,
		"Rose-breasted grosbeak": WARM, "Common redstart": WARM, "Willow warbler": WARM, "Scarlet tanager": WARM, "Purple finch": COLD,
	},
	"seaside": {
		"Common kingfisher": ALL_YEAR, "White wagtail": ALL_YEAR, "European starling": ALL_YEAR, "European greenfinch": ALL_YEAR,
		"Eurasian hoopoe": WARM, "European bee-eater": WARM, "Willow warbler": [0, 2], "Horned lark": COLD, "Snow bunting": [3],
	},
	"alpine": {
		"White-throated dipper": ALL_YEAR, "Steller's jay": ALL_YEAR, "Red-breasted nuthatch": ALL_YEAR, "White wagtail": [0, 1, 2],
		"Common redstart": WARM, "Horned lark": [0, 1, 2], "Bohemian waxwing": COLD, "Snow bunting": [3],
	},
	# Songbirds that nest further north spend their winters in the tropics.
	"lagoon": {
		"Budgerigar": ALL_YEAR, "European bee-eater": ALL_YEAR, "Common kingfisher": ALL_YEAR, "Eurasian hoopoe": ALL_YEAR,
		"Indigo bunting": COLD, "Orchard oriole": COLD, "Baltimore oriole": COLD, "Scarlet tanager": COLD, "Rose-breasted grosbeak": COLD,
	},
}

const BUGS := {
	"hollow": ["Common blue", "Clouded yellow", "Orange-tip", "Peacock", "Small copper", "Small white", "Western honey bee",
		"Garden bumblebee", "Tawny mining bee", "Garden tiger", "Magpie moth", "Elephant hawk-moth", "Red-tailed bumblebee"],
	"prairie": ["Small copper", "Widow skimmer", "Twelve-spotted skimmer", "Common green darner", "Cecropia moth",
		"Clouded yellow", "Red-tailed bumblebee"],
	"mossy": ["Luna moth", "Rosy maple moth", "Polyphemus moth", "Cecropia moth", "Light emerald", "White ermine",
		"Tree bumblebee", "Early bumblebee"],
	"seaside": ["Cinnabar moth", "Ruddy darter", "Broad-bodied chaser", "Violet carpenter bee", "Common blue",
		"Clouded yellow", "Garden bumblebee"],
	"alpine": ["Golden-ringed dragonfly", "Blue orchard bee", "Orange-tip", "Early bumblebee", "Tree bumblebee",
		"Small copper", "Common blue"],
	"lagoon": ["Green orchid bee", "Blue-banded bee", "Roseate skimmer", "Flame skimmer", "Scarlet darter",
		"Wandering glider", "Common green darner"],
}

## Fish keep their seasons as well. See pond_fish.gd.
const FISH := {
	"hollow": ["Eurasian minnow", "Yellow perch", "Redside dace", "Rainbow shiner", "Goldfish", "Pumpkinseed", "European perch",
		"Common carp", "Common rudd", "Tench", "Rainbow trout", "Common roach", "Common dace", "Weather loach"],
	"prairie": ["Yellow perch", "Rainbow shiner", "Bluegill", "Blue catfish", "Grass carp", "Pumpkinseed", "Brown bullhead",
		"Redbreast sunfish", "Largemouth bass", "Black crappie"],
	"mossy": ["Eurasian minnow", "Redside dace", "Spined loach", "Brook trout", "Blacknose dace", "Stone loach", "Common dace"],
	"seaside": ["Eurasian minnow", "Spined loach", "Brown trout", "European perch", "Common rudd", "Common roach", "Rainbow trout"],
	"alpine": ["Eurasian minnow", "Brown trout", "Brook trout", "Stone loach", "Arctic char", "Lake trout", "Rainbow trout"],
	"lagoon": ["Three spot gourami", "Rosy barb", "Lemon tetra", "Tiger barb", "Buenos Aires tetra", "Clown loach",
		"Common carp", "Weather loach", "Largemouth bass"],
}

static var _pools: Dictionary[String, Array] = {}


## The birds in a garden in one season, as places in the field guide.
static func birds(place_id: String, season: int) -> Array:
	var key := "birds %s %d" % [place_id, season]
	if not _pools.has(key):
		_pools[key] = BIRDS[place_id].keys().filter(func(title: String) -> bool: return season in BIRDS[place_id][title]).map(GUIDE.BIRD_NAMES.find)
	return _pools[key]


static func bugs(place_id: String) -> Array:
	return _indices("bugs", BUGS, GUIDE.BUG_NAMES, place_id)


static func fish(place_id: String) -> Array:
	return _indices("fish", FISH, GUIDE.FISH_NAMES, place_id)


static func _indices(kind: String, homes: Dictionary, names: Array, place_id: String) -> Array:
	var key := "%s %s" % [kind, place_id]
	if not _pools.has(key):
		_pools[key] = homes[place_id].map(names.find)
	return _pools[key]


## The titles of the gardens where an animal of this name lives, such as "Mossy Wood and Alpine Ledge".
static func homes_of(title: String) -> String:
	var found := PackedStringArray()
	for place in Place.all():
		if BIRDS[place.id].has(title) or title in BUGS[place.id] or title in FISH[place.id]:
			found.append(place.title)
	if found.size() < 2:
		return "".join(found)
	return "%s and %s" % [", ".join(found.slice(0, -1)), found[-1]]


## One of those gardens for a short label, first choosing one the group has opened where the
## animal is about now. For a bird that moves with the year it also says when to go.
static func home_of(title: String, opened: Dictionary, season := -1) -> String:
	var best: Place = null
	var most := -1
	for place in Place.all():
		if not (BIRDS[place.id].has(title) or title in BUGS[place.id] or title in FISH[place.id]):
			continue
		var is_about: bool = not BIRDS[place.id].has(title) or season in BIRDS[place.id][title]
		var worth := (2 if opened.has(place.id) else 0) + (1 if is_about else 0)
		if worth > most:
			most = worth
			best = place
	if best == null:
		return ""
	var seasons: Array = BIRDS[best.id].get(title, ALL_YEAR)
	if seasons.size() == ALL_YEAR.size():
		return best.title
	return "%s  ·  %s" % [GardenCalendar.span(seasons), best.title]
