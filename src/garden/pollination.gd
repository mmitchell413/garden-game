extends RefCounted
## How flowers turn into fruit. A crop that nothing visits still gives its usual harvest. A
## well pollinated one gives an extra fruit, and a fully pollinated one also gets a second
## chance at a big size. Plants never lose what they have gained before they are picked.

## What each kind in plants.json gains from, and how:
## "bees" need a visit, and like other flowers close by.
## "partner" needs a visit, and another plant of its kind close by.
## "block" is corn, whose pollen falls on its neighbors.
## "helped" sets all its fruit alone, but bees make for bigger ones.
## "wind" sets all its fruit alone, but a partner close by makes for bigger ones.
## "hand", "night" and "midge" have no visitors here, so they wait for a gnome with a brush.
const KINDS: Array[String] = ["", "bees", "partner", "block", "helped", "wind", "hand", "night", "midge"]
const FOR_BEES: Array[String] = ["bees", "partner", "helped"]
## The kinds that gain size, but no extra fruit.
const SIZE_ONLY: Array[String] = ["helped", "wind", "midge"]
const BEE_HOMES: Array[String] = ["bee_hotel", "beehive"]

## How far away flowers and partners count, in squares. Very big plants reach a little further.
const NEAR := 4.0
const NEAR_IN_SPACINGS := 1.5
const FLOWER_KINDS := 2
## These flowers are for flies, or for one kind of insect far away.
const NOT_FOR_BEES: Array[String] = ["titan_arum", "black_bat_flower", "moth_orchid"]

## How far corn pollen falls, in spacings: to the next plants and the diagonal ones.
const BLOCK_REACH := 1.7
const BLOCK_NEIGHBORS := 3
## How far out of line, in spacings, one of them must stand for a block instead of a row.
const OUT_OF_LINE := 0.6
## Four rows of four.
const FULL_BLOCK := 16
const FULL_WIDTH := 2.6

enum Level { NONE, WELL, FULL }


## The plants with open flowers. Ripe ones count, because they have only just finished, or
## are flowers themselves.
static func blooms(garden: Garden, day: int) -> Dictionary[int, bool]:
	var found: Dictionary[int, bool] = {}
	for id in garden.plants:
		if garden.stage_of(id) in [Garden.Stage.FLOWERING, Garden.Stage.RIPE] and not garden.is_resting(id, day):
			found[id] = true
	return found


static func has_bees(garden: Garden) -> bool:
	return garden.layout.pieces.values().any(func(piece: Dictionary) -> bool:
		return piece["kind"] in BEE_HOMES and not piece.get("inside", false))


## How well a plant in flower is pollinated today. "visited" means that bees are out.
static func level_for(garden: Garden, id: int, open: Dictionary[int, bool], visited: bool) -> Level:
	var species := garden.species_of(id)
	var reached := visited and not garden.cover_of(id)
	match species.pollination:
		"bees":
			if reached:
				return Level.FULL if flowers_near(garden, id, open) >= FLOWER_KINDS else Level.WELL
		"partner":
			if reached:
				return Level.FULL if has_partner(garden, id, open) else Level.WELL
		"helped":
			return Level.FULL if reached else Level.NONE
		"wind":
			return Level.FULL if has_partner(garden, id, open) else Level.NONE
		"block":
			return block_level(garden, id, open)
	return Level.NONE


static func level_of(plant: Dictionary) -> Level:
	return Level.FULL if plant["well_set"] else Level.WELL if plant["pollinated"] else Level.NONE


## Raises a plant to a level. Returns whether that was news.
static func raise(plant: Dictionary, level: Level) -> bool:
	if level <= level_of(plant):
		return false
	plant["pollinated"] = true
	if level == Level.FULL:
		plant["well_set"] = true
		plant["luck"] = maxf(plant["luck"], randf())
	return true


static func _reach(species: Species) -> float:
	return maxf(NEAR, species.spacing * NEAR_IN_SPACINGS)


## How many kinds of flower bees would find close by.
static func flowers_near(garden: Garden, id: int, open: Dictionary[int, bool]) -> int:
	var kinds := {}
	var spot: Vector2 = garden.plants[id]["spot"]
	for other in open:
		var species := garden.species_of(other)
		if species.picture == "flower" and not species.id in NOT_FOR_BEES and not garden.cover_of(other) \
				and spot.distance_to(garden.plants[other]["spot"]) <= _reach(garden.species_of(id)):
			kinds[species.id] = true
	return kinds.size()


static func has_partner(garden: Garden, id: int, open: Dictionary[int, bool]) -> bool:
	return not _same_near(garden, id, open, _reach(garden.species_of(id))).is_empty()


## The others of its kind in bloom within this many squares.
static func _same_near(garden: Garden, id: int, open: Dictionary[int, bool], reach: float) -> Array[int]:
	var found: Array[int] = []
	var plant := garden.plants[id]
	for other in open:
		if other != id and garden.plants[other]["species"] == plant["species"] and plant["spot"].distance_to(garden.plants[other]["spot"]) <= reach:
			found.append(other)
	return found


## Whether corn planted here would still stand too much alone for the wind.
static func wants_block(garden: Garden, spot: Vector2, species: Species, count: int) -> bool:
	if species.pollination != "block":
		return false
	var company := count - 1
	for other: Dictionary in garden.plants.values():
		if other["species"] == species.id and spot.distance_to(other["spot"]) <= species.spacing * BLOCK_REACH:
			company += 1
	return company < BLOCK_NEIGHBORS


static func block_level(garden: Garden, id: int, open: Dictionary[int, bool]) -> Level:
	if not _is_in_block(garden, id, open):
		return Level.NONE
	var spacing := garden.species_of(id).spacing
	var group: Array[int] = [id]
	var space := Rect2(garden.plants[id]["spot"], Vector2.ZERO)
	# The list grows as neighbors of neighbors join it.
	var next := 0
	while next < group.size():
		for other in _same_near(garden, group[next], open, spacing * BLOCK_REACH):
			if not other in group and _is_in_block(garden, other, open):
				group.append(other)
				space = space.expand(garden.plants[other]["spot"])
		next += 1
	var is_wide := minf(space.size.x, space.size.y) >= spacing * FULL_WIDTH
	return Level.FULL if group.size() >= FULL_BLOCK and is_wide else Level.WELL


static func _is_in_block(garden: Garden, id: int, open: Dictionary[int, bool]) -> bool:
	var species := garden.species_of(id)
	var spot: Vector2 = garden.plants[id]["spot"]
	var near := _same_near(garden, id, open, species.spacing * BLOCK_REACH)
	if near.size() < BLOCK_NEIGHBORS:
		return false
	var farthest := Vector2.ZERO
	for other in near:
		var way: Vector2 = garden.plants[other]["spot"] - spot
		if way.length() > farthest.length():
			farthest = way
	return near.any(func(other: int) -> bool:
		return absf(farthest.normalized().cross(garden.plants[other]["spot"] - spot)) >= species.spacing * OUT_OF_LINE)
