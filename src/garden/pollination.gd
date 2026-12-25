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
## The kinds a soft brush can do something for.
const BY_BRUSH: Array[String] = ["bees", "partner", "helped", "hand", "night", "midge"]
## Vanilla flowers open for one morning, and dragon fruit flowers from dusk until early morning.
const NOON := 12.0
const DUSK := 19.0
const FADED := 8.0
## How far along its fruit is, from 0 to 1, when the last flowers fall.
const LAST_FLOWERS := 0.4
## In squares: one round with the brush does others of the same kind this close by too.
const BRUSH_AROUND := 2.6
const BEE_HOMES: Array[String] = ["bee_hotel", "beehive"]

## How far away flowers and partners count, in squares. Very big plants reach a little further.
const NEAR := 4.0
const NEAR_IN_SPACINGS := 1.5
const FLOWER_KINDS := 2
## These flowers are for flies, or for one kind of insect far away.
const NOT_FOR_BEES: Array[String] = ["titan_arum", "black_bat_flower", "moth_orchid"]

## How far corn pollen falls, in spacings: which allows for a block with some air in it.
const BLOCK_REACH := 2.1
const BLOCK_NEIGHBORS := 3
## How far out of line, in spacings, one of them must stand for a block instead of a row.
const OUT_OF_LINE := 0.6
## Three rows of five, which fit the first bed. Real corn likes four rows, but distances here
## are shorter than in life.
const FULL_BLOCK := 15
const FULL_WIDTH := 1.8

enum Level { NONE, WELL, FULL }


## The plants with open flowers. Ripe ones count, because they have only just finished, or
## are flowers themselves, and so do cabbages and onions that nobody picked. "only" looks for a single species.
static func blooms(garden: Garden, day: int, only := "") -> Dictionary[int, bool]:
	var found: Dictionary[int, bool] = {}
	for id in garden.plants:
		if only != "" and garden.plants[id]["species"] != only:
			continue
		if (garden.stage_of(id) in [Garden.Stage.FLOWERING, Garden.Stage.RIPE] or garden.has_bolted(id)) and not garden.is_resting(id, day):
			found[id] = true
	return found


static func has_bees(garden: Garden) -> bool:
	return garden.layout.pieces.values().any(func(piece: Dictionary) -> bool:
		return piece["kind"] in BEE_HOMES and not piece.get("inside", false))


## How well every plant that can still gain is pollinated today.
static func survey(garden: Garden, day: int, visited: bool) -> Dictionary[int, Level]:
	var open := blooms(garden, day)
	var levels: Dictionary[int, Level] = {}
	var blocks := {}
	for id in open:
		var species := garden.species_of(id)
		if species.pollination == "" or garden.stage_of(id) != Garden.Stage.FLOWERING or level_of(garden.plants[id]) == Level.FULL:
			continue
		if species.pollination == "block":
			if not blocks.has(species.id):
				blocks[species.id] = block_levels(garden, species, open)
			levels[id] = blocks[species.id].get(id, Level.NONE)
		else:
			levels[id] = level_for(garden, id, open, visited)
	return levels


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
			return block_levels(garden, species, open).get(id, Level.NONE)
	return Level.NONE


## How well brushing a plant's flowers at this hour would pollinate it. A brush reaches under
## covers, and carries pollen from a partner under one.
static func level_by_brush(garden: Garden, id: int, hour: float) -> Level:
	var species := garden.species_of(id)
	if not species.pollination in BY_BRUSH or not is_open(species, hour) or not shows_flowers(garden, id) or garden.is_resting(id, garden.current_day):
		return Level.NONE
	match species.pollination:
		"partner", "night":
			return Level.FULL if has_partner(garden, id, blooms(garden, garden.current_day, species.id), true) else Level.WELL
		"helped", "midge":
			return Level.FULL
	return Level.WELL


## Whether a plant that is setting fruit still has flowers on it.
static func shows_flowers(garden: Garden, id: int) -> bool:
	return garden.stage_of(id) == Garden.Stage.FLOWERING and PlantShapes.look_of(garden, id)["fruit"] <= LAST_FLOWERS


## Whether its flowers are open at this hour. Most stay open all day.
static func is_open(species: Species, hour: float) -> bool:
	match species.pollination:
		"hand":
			return hour < NOON
		"night":
			return hour >= DUSK or hour < FADED
	return true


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


## How far away flowers and partners of a plant count, in squares.
static func reach_of(species: Species) -> float:
	return maxf(NEAR, species.spacing * NEAR_IN_SPACINGS)


## How many kinds of flower bees would find close by.
static func flowers_near(garden: Garden, id: int, open: Dictionary[int, bool]) -> int:
	var kinds := {}
	var spot: Vector2 = garden.plants[id]["spot"]
	for other in open:
		var species := garden.species_of(other)
		if (species.picture == "flower" or garden.has_bolted(other)) and not species.id in NOT_FOR_BEES and not garden.cover_of(other) \
				and spot.distance_to(garden.plants[other]["spot"]) <= reach_of(garden.species_of(id)):
			kinds[species.id] = true
	return kinds.size()


## Bees cannot carry pollen from a covered partner, but wind and a brush can.
static func has_partner(garden: Garden, id: int, open: Dictionary[int, bool], by_brush := false) -> bool:
	var species := garden.species_of(id)
	var spot: Vector2 = garden.plants[id]["spot"]
	for other in open:
		if other != id and garden.plants[other]["species"] == species.id and spot.distance_to(garden.plants[other]["spot"]) <= reach_of(species) \
				and (by_brush or species.pollination == "wind" or not garden.cover_of(other)):
			return true
	return false


## Whether corn planted here would still stand too much alone for the wind.
static func wants_block(garden: Garden, spot: Vector2, species: Species, count: int) -> bool:
	if species.pollination != "block":
		return false
	var company := count - 1
	for other: Dictionary in garden.plants.values():
		if other["species"] == species.id and spot.distance_to(other["spot"]) <= species.spacing * BLOCK_REACH:
			company += 1
	return company < BLOCK_NEIGHBORS


## How well each corn plant in a block does. Looks at them all together, because a whole block
## shares one answer.
static func block_levels(garden: Garden, species: Species, open: Dictionary[int, bool]) -> Dictionary[int, Level]:
	var near: Dictionary[int, Array] = {}
	for id in open:
		if garden.plants[id]["species"] == species.id:
			near[id] = []
	var ids := near.keys()
	for i in ids.size():
		var spot: Vector2 = garden.plants[ids[i]]["spot"]
		for j in range(i + 1, ids.size()):
			if spot.distance_to(garden.plants[ids[j]]["spot"]) <= species.spacing * BLOCK_REACH:
				near[ids[i]].append(ids[j])
				near[ids[j]].append(ids[i])
	var waiting: Dictionary[int, bool] = {}
	for id in near:
		if _is_in_block(garden, id, near[id], species):
			waiting[id] = true
	var levels: Dictionary[int, Level] = {}
	while not waiting.is_empty():
		# The list grows as neighbors of neighbors join it.
		var group: Array[int] = [waiting.keys()[0]]
		waiting.erase(group[0])
		var space := Rect2(garden.plants[group[0]]["spot"], Vector2.ZERO)
		var next := 0
		while next < group.size():
			space = space.expand(garden.plants[group[next]]["spot"])
			for other: int in near[group[next]]:
				if waiting.erase(other):
					group.append(other)
			next += 1
		var is_deep := minf(space.size.x, space.size.y) >= species.spacing * FULL_WIDTH
		for id in group:
			levels[id] = Level.FULL if group.size() >= FULL_BLOCK and is_deep else Level.WELL
	return levels


## Whether its neighbors stand around it, and not only along one row.
static func _is_in_block(garden: Garden, id: int, near: Array, species: Species) -> bool:
	if near.size() < BLOCK_NEIGHBORS:
		return false
	var spot: Vector2 = garden.plants[id]["spot"]
	var farthest := Vector2.ZERO
	for other: int in near:
		var way: Vector2 = garden.plants[other]["spot"] - spot
		if way.length() > farthest.length():
			farthest = way
	return near.any(func(other: int) -> bool:
		return absf(farthest.normalized().cross(garden.plants[other]["spot"] - spot)) >= species.spacing * OUT_OF_LINE)
