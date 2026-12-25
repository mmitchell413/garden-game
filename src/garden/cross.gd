class_name Cross
extends RefCounted
## Two plants that can be cross-bred, from data/crosses.json. Crossing only adds: the parents
## give their whole harvest, and the next picking from the one that was crossed holds two
## mystery seeds as well. What grows from those shows when it first flowers.
##
## Parents are named by their packets: "corn" is ordinary corn, "saved:midnight_ear" a variety.
## A plant that crops of two kinds gave grows like the kind its variety belongs to.

const DATA := preload("res://data/crosses.json")
const Pollination := preload("res://src/garden/pollination.gd")
## Mystery seeds in Market.seeds are this and the packets of both parents.
const MARK := "cross:"
const SEEDS := 2
## Bees manage each cross once in this many fine days. Wind never needs more nights than its own number,
## because corn flowers for a week and no brush can help it.
const CHANCE := 4
const WINDY_NIGHTS := 3
## How far open flowers are, from 0 to 1, once they show their colors.
const OPEN := 0.4

static var _all: Dictionary[String, Cross] = {}
## Pairs of dahlias or roses, which have no entry because any two will do. See own_bloom.gd.
static var _own: Dictionary[String, Cross] = {}

var parents: Array[String] = []
## How often each variety comes up, by its id.
var gives: Dictionary[String, int] = {}
var species: Species
var packet := ""
## The names of both parents. The players can change those of their own flowers.
var title := "":
	get:
		return " × ".join(parents.map(func(parent: String) -> String: return Species.capitalized(parent_title(parent))))
## Whether every seedling is one of a kind.
var is_own := false
## Corn pollen colors the kernels it lands on, so the ear itself changes and needs no bees.
var by_wind := false


static func all() -> Array[Cross]:
	_load()
	return _all.values()


## Null for anything but mystery seeds.
static func in_packet(packet_id: String) -> Cross:
	_load()
	if _all.has(packet_id):
		return _all[packet_id]
	var pair := packet_id.trim_prefix(MARK).split("+")
	var cross := _pair(pair[0], pair[1]) if packet_id.begins_with(MARK) and pair.size() == 2 else null
	return cross if cross and cross.packet == packet_id else null


## Null when these two do not cross.
static func between(one: String, other: String) -> Cross:
	for cross in all():
		if cross.parents == [one, other] or cross.parents == [other, one]:
			return cross
	for cross in all():
		for i in 2:
			if _counts_as(one, cross.parents[i]) and _counts_as(other, cross.parents[1 - i]):
				return cross
	return _pair(one, other)


## Any two dahlias, or any two roses, or null for other plants.
static func _pair(one: String, other: String) -> Cross:
	if one.begins_with(MARK) or other.begins_with(MARK):
		return null
	var kind := Species.packet(one)
	if not OwnBloom.can_cross(kind) or Species.packet(other) != kind:
		return null
	var pair := [one, other]
	pair.sort()
	var key := MARK + "+".join(pair)
	if not _own.has(key):
		_own[key] = Cross.new({"parents": pair, "gives": {}})
	return _own[key]


## A cabbage of any color is still a cabbage to the kale beside it. Where a cross is about
## colors, only the right ones will do.
static func _counts_as(packet_id: String, parent: String) -> bool:
	if packet_id == parent:
		return true
	var variety := Variety.in_packet(packet_id)
	return variety != null and not variety.is_cross and variety.species.bolts() and variety.species.id == parent


## The cross that a variety first comes from, or null for a lucky find.
static func that_makes(variety: Variety) -> Cross:
	if variety.is_cross:
		for cross in all():
			if cross.gives.has(variety.id):
				return cross
	return null


## The crosses that a packet's plants can be a parent of.
static func of(packet_id: String) -> Array[Cross]:
	return all().filter(func(cross: Cross) -> bool: 
		return cross.parents.any(func(parent: String) -> bool: return _counts_as(packet_id, parent)))


## Whether there is anything at all that this packet's plants can be crossed with.
static func can_be_parent(packet_id: String) -> bool:
	return packet_id != "" and (OwnBloom.can_cross(Species.packet(packet_id)) or not of(packet_id).is_empty())


static func parent_title(packet_id: String) -> String:
	var variety := Variety.in_packet(packet_id)
	if variety and not variety.has_name():
		return variety.title.to_lower()
	return variety.title if variety else Species.find(packet_id).title


static func _load() -> void:
	if _all.is_empty():
		for entry: Dictionary in DATA.data:
			var cross := Cross.new(entry)
			_all[cross.packet] = cross


func _init(entry: Dictionary) -> void:
	parents.assign(entry["parents"])
	for id: String in entry["gives"]:
		gives[id] = int(entry["gives"][id])
	is_own = gives.is_empty()
	species = Species.packet(parents[0]) if is_own else Variety.find(gives.keys()[0]).species
	by_wind = species.pollination == "block"
	packet = MARK + "+".join(parents)


## Dahlias and roses are crossed by seed, though they are planted as tubers and bushes.
func starts_noun(count: int) -> String:
	return ("seed" if count == 1 else "seeds") if is_own else species.starts_noun(count)


func other_parent(packet_id: String) -> String:
	if packet_id in parents:
		return parents[1] if parents[0] == packet_id else parents[0]
	return parents[1] if _counts_as(packet_id, parents[0]) else parents[0]


## What a mystery seed turns out to be. "roll" runs from 0 to 1.
func grow(roll: float) -> String:
	if is_own:
		return OwnBloom.seedling(species, parents, roll)
	var left: float = roll * gives.values().reduce(func(sum: int, share: int) -> int: return sum + share, 0)
	for id in gives:
		left -= gives[id]
		if left < 0.0:
			return id
	return gives.keys()[-1]


## Whether bees or wind would still bring something new, so that they never fill the seed box.
func is_wanted(garden: Garden) -> bool:
	if garden.market.seeds.get(packet, 0) > 0:
		return false
	for plant: Dictionary in garden.plants.values():
		if plant["crossed"] == packet or plant["mystery"] == packet:
			return false
	var growing := garden.growing_varieties()
	return gives.keys().any(func(id: String) -> bool: return not Variety.find(id).is_known(garden.market) and not id in growing)


# --- In the garden -------------------------------------------------------------------------

## The packet a plant counts as here, or "" while nobody knows what it is.
static func parent_of(plant: Dictionary) -> String:
	if plant["mystery"] != "":
		return ""
	return Species.SAVED + plant["variety"] if plant["variety"] != "" else plant["species"]


## Whether its flowers have opened far enough to show their colors. Buds do not count.
static func has_opened(garden: Garden, id: int) -> bool:
	if garden.stage_of(id) in [Garden.Stage.RIPE, Garden.Stage.PAST]:
		return true
	return garden.stage_of(id) == Garden.Stage.FLOWERING \
		and (garden.species_of(id).picture != "flower" or PlantShapes.look_of(garden, id)["fruit"] >= OPEN)


## Flowers that are picked, and crops that go on flowering, still have pollen when they are ripe.
## Cabbages, onions and their kin only have some when they are left unpicked.
static func is_in_bloom(garden: Garden, id: int) -> bool:
	var species := garden.species_of(id)
	var stage := garden.stage_of(id)
	return ((stage == Garden.Stage.FLOWERING and has_opened(garden, id)) or (stage == Garden.Stage.RIPE and species.has_flowers and (species.picture == "flower" or species.regrow_days > 0.0)) \
			or garden.has_bolted(id)) \
		and not garden.is_resting(id, garden.current_day)


## How two plants would cross now, or null. "from" gives the pollen, and "to" carries the seeds.
static func possible(garden: Garden, from: int, to: int) -> Cross:
	if from == to or not garden.plants.has(from) or not garden.plants.has(to):
		return null
	var one: Dictionary = garden.plants[from]
	var other: Dictionary = garden.plants[to]
	if one["crossed"] != "" or other["crossed"] != "":
		return null
	var cross := between(parent_of(one), parent_of(other))
	if cross == null or not is_in_bloom(garden, from) or not is_in_bloom(garden, to):
		return null
	var reach := maxf(Pollination.reach_of(garden.species_of(from)), Pollination.reach_of(garden.species_of(to)))
	return cross if one["spot"].distance_to(other["spot"]) <= reach else null


## The plants close by that this one could be crossed with now, nearest first. Corn leaves it to the wind.
static func partners(garden: Garden, id: int) -> Array[int]:
	var found: Array[int] = []
	if not garden.plants.has(id) or garden.plants[id]["crossed"] != "" or not can_be_parent(parent_of(garden.plants[id])):
		return found
	for other in garden.plants:
		var cross := possible(garden, id, other)
		if cross and not cross.by_wind:
			found.append(other)
	var spot: Vector2 = garden.plants[id]["spot"]
	# Those that would give something new come first, and then the closest.
	var is_new := func(other: int) -> bool:
		var cross := possible(garden, id, other)
		return cross.is_own or cross.gives.keys().any(func(made: String) -> bool: return not Variety.find(made).is_known(garden.market))
	found.sort_custom(func(a: int, b: int) -> bool:
		if is_new.call(a) != is_new.call(b):
			return is_new.call(a)
		return spot.distance_squared_to(garden.plants[a]["spot"]) < spot.distance_squared_to(garden.plants[b]["spot"]))
	return found


## What bees and wind crossed during a day: plants, and the packet of the cross for each.
static func overnight(garden: Garden, day: int, bees: bool) -> Dictionary[int, String]:
	var made: Dictionary[int, String] = {}
	var open := garden.plants.keys().filter(func(id: int) -> bool:
		return not of(parent_of(garden.plants[id])).is_empty() and is_in_bloom(garden, id))
	if open.size() < 2:
		return made
	for cross in all():
		if not (bees or cross.by_wind) or not cross.is_wanted(garden):
			continue
		for to: int in open:
			# Yellow kernels take the color, and bees get under no cover.
			if made.has(to) or (parent_of(garden.plants[to]) != cross.parents[0] if cross.by_wind else garden.cover_of(to) != null):
				continue
			if open.any(func(from: int) -> bool:
					return possible(garden, from, to) == cross and (cross.by_wind or not garden.cover_of(from))):
				# The plant's own number keeps gardens from sharing their lucky days.
				if (garden.market.nights + to) % WINDY_NIGHTS == 0 if cross.by_wind else hash([cross.packet, day, garden.market.nights, to]) % CHANCE == 0:
					made[to] = cross.packet
				break
	return made
