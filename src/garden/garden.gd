class_name Garden
extends RefCounted
## One garden bed and the rules for everything that happens in it. Holds no graphics and no
## networking: the host changes it, and guests receive the same changes as patches.
##
## The bed is a grid of soil squares, and each square has two by two planting slots.

enum Ground { ROUGH, DUG, TILLED }
enum Tool { SHOVEL, HOE, TROWEL, CAN, SHEARS, BASKET }
enum Stage { SEED, SPROUT, YOUNG, MATURE, FLOWERING, RIPE, PAST, SPENT }

const SQUARES := Vector2i(6, 3)
const SLOTS_PER_SQUARE := 2
const SLOTS := SQUARES * SLOTS_PER_SQUARE
const TOOL_NAMES: Array[String] = ["shovel", "hoe", "trowel", "watering can", "shears", "basket"]
const STAGE_NAMES: Array[String] = [
	"Seed", "Sprout", "Young", "Grown", "In flower", "Ready to pick", "Past its best", "All picked",
]

const START_MOISTURE := 0.3
const START_NUTRIENTS := 0.8
const ONE_POUR := 0.6
const FULL_MOISTURE := 0.95
const FULL_NUTRIENTS := 0.3
## What a full-grown plant gives back when it is dug in, and a pulled root's leaves.
const COMPOST := 0.1
const LEAF_COMPOST := 0.02
## Soil with nothing growing in it recovers this much each night.
const FALLOW_GAIN := 0.008
## Even tired soil can grow something, slowly.
const LEAST_NUTRIENTS := 0.12

## A night scoring below BAD_NIGHT adds stress, and one above GOOD_NIGHT heals it faster.
const THIRSTY := 0.75
const RESTING_WARMTH := 0.15
const BAD_NIGHT := 0.35
const GOOD_NIGHT := 0.6
const YELLOWING_STRESS := 3
const MAX_STRESS := 6
const HEAT_BOLT_MARGIN := 8.0

## Frost this much colder than a plant can bear ends its season.
const HARD_FROST_MARGIN := 4.0
## Snow this deep keeps hardy plants safe from the cold above it.
const SNOW_BLANKET := 0.3
## Nights for frost or hail damage to grow out.
const MARKED_NIGHTS := 4
const FROST_CARE_LOST := 0.6
const HAIL_CARE_LOST := 0.4

## What every plant keeps track of. Saves from older versions get these for anything new.
const NEW_PLANT := {
	"species": "", "slot": Vector2i.ZERO, "growth": 0.0, "stress": 0, "care": 0.0, "nights": 0,
	"ripe_nights": 0, "picked": 0, "by": 1, "frosted": 0, "bruised": 0, "ended": false,
}

## Per square: ground, moisture and nutrients (both 0 to 1).
var soil: Array[Dictionary] = []
## Plant id -> the entries of NEW_PLANT. "by" is the player who planted it, "frosted" and
## "bruised" count the nights until damage has grown out, and "ended" means a hard frost
## finished it.
var plants: Dictionary[int, Dictionary] = {}
## Species id -> [count, total quality], shared by everyone.
var stores: Dictionary[String, Array] = {}

## How much of today's rain has soaked in so far.
var rained := 0.0

var _next_id := 1


func _init() -> void:
	for i in SQUARES.x * SQUARES.y:
		soil.append({"ground": Ground.ROUGH, "moisture": START_MOISTURE, "nutrients": START_NUTRIENTS})


# --- Looking things up -----------------------------------------------------------------

static func has_slot(slot: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, SLOTS).has_point(slot)


static func square_of(slot: Vector2i) -> int:
	return slot.y / SLOTS_PER_SQUARE * SQUARES.x + slot.x / SLOTS_PER_SQUARE


## The corner slot of a plant set down around this slot. Large plants line up with squares.
static func corner_for(species: Species, slot: Vector2i) -> Vector2i:
	if species.size == 1:
		return slot
	var corner := slot - Vector2i.ONE * (species.size / 2 - 1)
	corner = (corner / SLOTS_PER_SQUARE) * SLOTS_PER_SQUARE
	return corner.clamp(Vector2i.ZERO, SLOTS - Vector2i.ONE * species.size)


static func area(corner: Vector2i, species: Species) -> Rect2i:
	return Rect2i(corner, Vector2i.ONE * species.size)


static func squares_in(slots: Rect2i) -> Array[int]:
	var found: Array[int] = []
	for y in range(slots.position.y, slots.end.y):
		for x in range(slots.position.x, slots.end.x):
			var square := square_of(Vector2i(x, y))
			if not found.has(square):
				found.append(square)
	return found


## The id of the plant covering a slot, or 0.
func plant_at(slot: Vector2i) -> int:
	for id in plants:
		if area(plants[id]["slot"], species_of(id)).has_point(slot):
			return id
	return 0


func species_of(id: int) -> Species:
	return Species.find(plants[id]["species"])


func stage_of(id: int) -> Stage:
	var plant := plants[id]
	var species := species_of(id)
	if plant["ended"] or plant["picked"] >= species.picks:
		return Stage.SPENT
	var growth: float = plant["growth"]
	if growth < species.sprout_days:
		return Stage.SEED
	if growth >= species.days:
		return Stage.PAST if plant["ripe_nights"] > species.keeps_days else Stage.RIPE
	var share := inverse_lerp(species.sprout_days, species.days, growth)
	if share < 0.25:
		return Stage.SPROUT
	if share < 0.55:
		return Stage.YOUNG
	if species.has_flowers and share > 0.72:
		return Stage.FLOWERING
	return Stage.MATURE


func is_ready(id: int) -> bool:
	return stage_of(id) in [Stage.RIPE, Stage.PAST]


## How well each need is met right now, from 0 to 1.
func needs(id: int, today: DayWeather) -> Dictionary:
	var species := species_of(id)
	# Seeds carry their own food, and peas make theirs.
	var feeds_itself := species.nutrients <= 0.0 or stage_of(id) == Stage.SEED
	return {
		"water": species.water_score(soil_under(id, "moisture")),
		"warmth": species.warmth_score(today.high),
		"light": today.light(),
		"nutrients": 1.0 if feeds_itself else clampf(soil_under(id, "nutrients") / FULL_NUTRIENTS, 0.0, 1.0),
	}


func squares_under(id: int) -> Array[int]:
	return squares_in(area(plants[id]["slot"], species_of(id)))


## The average moisture or nutrients under a plant.
func soil_under(id: int, measure: String) -> float:
	var total := 0.0
	var squares := squares_under(id)
	for square in squares:
		total += soil[square][measure]
	return total / squares.size()


## The squares a watering can wets: all of a large plant, or else one square.
func watered_squares(slot: Vector2i) -> Array[int]:
	var id := plant_at(slot)
	return squares_under(id) if id else [square_of(slot)] as Array[int]


## Growth follows the scarcest need (Liebig's law of the minimum).
static func lowest(scores: Dictionary) -> float:
	return scores.values().min()


## Average care so far, from 0 to 1.
func quality_of(id: int) -> float:
	var plant := plants[id]
	var care: float = plant["care"] / plant["nights"] if plant["nights"] > 0 else 1.0
	return care * (0.7 if stage_of(id) == Stage.PAST else 1.0)


# --- Using tools -----------------------------------------------------------------------

## What a tool would do here, for the prompt on screen and for the host's check:
## "can" (whether it works), "text", "tool" (a better tool, or -1), "advice" (what the better
## tool would do) and "hold" (needs a steady press, because it cannot be undone).
## With "today" given, it only suggests watering plants that need it.
func offer(tool: Tool, slot: Vector2i, seed_id := "", today: DayWeather = null) -> Dictionary:
	if not has_slot(slot):
		return _refuse("")
	var id := plant_at(slot)
	var square := soil[square_of(slot)]
	match tool:
		Tool.SHOVEL:
			if id:
				if stage_of(id) == Stage.SPENT:
					return _allow("Dig in the %s" % species_of(id).title, true)
				var digging := _allow("Dig up the %s" % species_of(id).title, true)
				var better := _suggest(slot, id, today)
				digging["tool"] = better["tool"]
				digging["advice"] = better["text"]
				return digging
			if square["ground"] == Ground.ROUGH:
				return _allow("Dig the soil")
		Tool.HOE:
			if not id and square["ground"] == Ground.DUG:
				return _allow("Rake it smooth")
		Tool.TROWEL:
			if not id:
				return _offer_planting(slot, seed_id)
		Tool.CAN:
			for wet_square in watered_squares(slot):
				if soil[wet_square]["moisture"] < FULL_MOISTURE:
					return _allow("Water")
			return _refuse("Well watered")
		Tool.SHEARS, Tool.BASKET:
			if id and is_ready(id) and species_of(id).harvest_tool == tool:
				return _allow("%s the %s" % [species_of(id).harvest_verb, _harvest_name(id)])
	return _suggest(slot, id, today)


func _allow(text: String, hold := false) -> Dictionary:
	return {"can": true, "text": text, "tool": -1, "advice": "", "hold": hold}


func _refuse(text: String, tool := -1) -> Dictionary:
	return {"can": false, "text": text, "tool": tool, "advice": text, "hold": false}


func _harvest_name(id: int) -> String:
	var species := species_of(id)
	return species.item if species.amount == 1 else species.plural


## The tool that would help here, when the one in hand does not.
func _suggest(slot: Vector2i, id: int, today: DayWeather) -> Dictionary:
	if not id:
		match soil[square_of(slot)]["ground"]:
			Ground.ROUGH:
				return _refuse("Dig the soil", Tool.SHOVEL)
			Ground.DUG:
				return _refuse("Rake it smooth", Tool.HOE)
		return _refuse("Plant a seed", Tool.TROWEL)
	var species := species_of(id)
	match stage_of(id):
		Stage.SPENT:
			return _refuse("Dig in the %s" % species.title, Tool.SHOVEL)
		Stage.RIPE, Stage.PAST:
			return _refuse("%s the %s" % [species.harvest_verb, _harvest_name(id)], species.harvest_tool)
	var is_dry := species.water_score(soil_under(id, "moisture")) < THIRSTY
	if is_dry and (today == null or wants_water(id, today)):
		return _refuse("Water", Tool.CAN)
	if is_dry:
		return _refuse("")
	return _refuse("Growing nicely" if plants[id]["stress"] == 0 else "Getting better")


func _offer_planting(slot: Vector2i, seed_id: String) -> Dictionary:
	var species := Species.find(seed_id)
	if species == null:
		return _refuse("")
	var slots := area(corner_for(species, slot), species)
	for id in plants:
		if slots.intersects(area(plants[id]["slot"], species_of(id))):
			return _refuse("Not enough room for a %s here" % species.title)
	# Large plants need several squares, which is easy to miss when the nearest one is ready.
	if species.size > SLOTS_PER_SQUARE and soil[square_of(slot)]["ground"] == Ground.TILLED:
		for square in squares_in(slots):
			if soil[square]["ground"] != Ground.TILLED:
				return _refuse("A %s needs four squares.\nDig and rake the others first" % species.title)
	for square in squares_in(slots):
		if soil[square]["ground"] == Ground.ROUGH:
			return _refuse("Dig the soil", Tool.SHOVEL)
	for square in squares_in(slots):
		if soil[square]["ground"] == Ground.DUG:
			return _refuse("Rake it smooth", Tool.HOE)
	return _allow("Plant a %s" % species.title)


## Uses a tool and returns what changed, or an empty dictionary if it could not be used.
## "say" is a line for the gnome who did it.
func use(tool: Tool, slot: Vector2i, seed_id := "", player := 1) -> Dictionary:
	if not offer(tool, slot, seed_id)["can"]:
		return {}
	var id := plant_at(slot)
	var square := square_of(slot)
	match tool:
		Tool.SHOVEL:
			if id:
				return _dig_in(id)
			soil[square]["ground"] = Ground.DUG
		Tool.HOE:
			soil[square]["ground"] = Ground.TILLED
		Tool.TROWEL:
			return _plant(slot, seed_id, player)
		Tool.CAN:
			var wetter := {}
			for wet_square in watered_squares(slot):
				soil[wet_square]["moisture"] = minf(soil[wet_square]["moisture"] + ONE_POUR, 1.0)
				wetter[wet_square] = soil[wet_square].duplicate()
			return {"soil": wetter}
		Tool.SHEARS, Tool.BASKET:
			return _harvest(id)
	return {"soil": {square: soil[square].duplicate()}}


func _plant(slot: Vector2i, seed_id: String, player: int) -> Dictionary:
	var id := _next_id
	_next_id += 1
	plants[id] = {"species": seed_id, "slot": corner_for(Species.find(seed_id), slot), "by": player}.merged(NEW_PLANT)
	return {"plants": {id: plants[id].duplicate()}}


func _dig_in(id: int) -> Dictionary:
	var species := species_of(id)
	var changed := {}
	var was_seed := stage_of(id) == Stage.SEED
	var bulk: float = 0.0 if was_seed else plants[id]["growth"] / species.days
	for square in squares_under(id):
		soil[square]["nutrients"] = minf(soil[square]["nutrients"] + COMPOST * bulk, 1.0)
		changed[square] = soil[square].duplicate()
	plants.erase(id)
	var words := "The %s seed goes back in the packet." if was_seed else "The %s goes into the soil, and will feed the next one."
	return {"soil": changed, "plants": {id: null}, "say": words % species.title}


func _harvest(id: int) -> Dictionary:
	var species := species_of(id)
	var plant := plants[id]
	var quality := quality_of(id)
	var is_past := stage_of(id) == Stage.PAST
	var tally: Array = stores.get(species.id, [0, 0.0])
	stores[species.id] = [tally[0] + species.amount, tally[1] + quality * species.amount]
	var say := "%s, %s." % [species.count_text(species.amount), species.taste]
	if is_past:
		say = "%s. %s" % [species.count_text(species.amount), species.past]
	elif quality < 0.55:
		say = "%s, small but sound." % species.count_text(species.amount)
	plant["picked"] += 1
	plant["ripe_nights"] = 0
	if species.regrow_days > 0.0:
		plant["growth"] = species.days - species.regrow_days
		return {"plants": {id: plant.duplicate()}, "stores": stores.duplicate(true), "say": say}
	# Pulling up a root leaves its soil loose, ready to plant again. Its leaves stay behind.
	var square := square_of(plant["slot"])
	soil[square]["nutrients"] = minf(soil[square]["nutrients"] + LEAF_COMPOST, 1.0)
	plants.erase(id)
	return {
		"soil": {square: soil[square].duplicate()}, "plants": {id: null},
		"stores": stores.duplicate(true), "say": say,
	}


# --- Overnight -------------------------------------------------------------------------

## Lets rain fall on every square and returns what changed.
func soak(amount: float) -> Dictionary:
	rained += amount
	var changed := {}
	for i in soil.size():
		soil[i]["moisture"] = minf(soil[i]["moisture"] + amount, 1.0)
		changed[i] = soil[i].duplicate()
	return {"soil": changed, "rained": rained}


func rain_to_come(today: DayWeather) -> float:
	return maxf(today.rainfall() - rained, 0.0)


## Whether a plant needs the can today. One resting in the cold hardly drinks, and rain that
## is still to come may be enough.
func wants_water(id: int, today: DayWeather) -> bool:
	var species := species_of(id)
	return (stage_of(id) != Stage.SPENT and species.warmth_score(today.high) >= RESTING_WARMTH
		and species.water_score(soil_under(id, "moisture") + rain_to_come(today)) < THIRSTY)


## Would tonight's frost harm this plant? Seeds are safe in the ground.
func fears_frost(id: int, today: DayWeather, snow := 0.0) -> bool:
	var species := species_of(id)
	if stage_of(id) in [Stage.SEED, Stage.SPENT] or today.low > species.hardy_to:
		return false
	return species.is_tender() or snow < SNOW_BLANKET


## A frost so far below what the plant can bear that it would end its season.
func fears_hard_frost(id: int, today: DayWeather, snow := 0.0) -> bool:
	return fears_frost(id, today, snow) and today.low < species_of(id).hardy_to - HARD_FROST_MARGIN


## Grows everything by one night at the end of today. Returns the species ids that
## sprouted, flowered, became ready, met frost or hail, or woke up thirsty.
func pass_night(today: DayWeather, tomorrow: DayWeather, snow := 0.0) -> Dictionary:
	var report := {
		"sprouted": {}, "flowering": {}, "ready": {}, "thirsty": {}, "cold": {},
		"nipped": {}, "ended": {}, "bruised": {},
	}
	var high := today.high
	# Going to bed early does not send the rain away.
	soak(maxf(today.rainfall() - rained, 0.0))
	rained = 0.0
	var is_planted: Dictionary[int, bool] = {}
	for id in plants:
		var before := stage_of(id)
		var species := species_of(id)
		var plant := plants[id]
		var score := lowest(needs(id, today))
		var squares := squares_in(area(plant["slot"], species))
		if before != Stage.SPENT:
			plant["care"] += score
			plant["nights"] += 1
			_change_stress(plant, score, before)
		if plant["growth"] >= species.days:
			plant["ripe_nights"] += 2 if high > species.best_high + HEAT_BOLT_MARGIN else 1
		elif before != Stage.SPENT:
			plant["growth"] = minf(plant["growth"] + score, species.days)
			# Allow for rounding, so ten tenths of a day make a whole one.
			if plant["growth"] > species.days - 0.001:
				plant["growth"] = species.days
		for square in squares:
			if before not in [Stage.SEED, Stage.SPENT]:
				is_planted[square] = true
				soil[square]["nutrients"] = clampf(soil[square]["nutrients"] - species.nutrients * score, LEAST_NUTRIENTS, 1.0)
		_weather_plant(id, today, snow, report)
		var after := stage_of(id)
		if before == Stage.SEED and after != Stage.SEED:
			_count(report["sprouted"], species.id)
		if after == Stage.FLOWERING and before == Stage.MATURE:
			_count(report["flowering"], species.id)
		if after == Stage.RIPE and before != Stage.RIPE:
			_count(report["ready"], species.id)
	for i in soil.size():
		soil[i]["moisture"] = maxf(soil[i]["moisture"] - _drying(today), 0.0)
		if not is_planted.has(i):
			soil[i]["nutrients"] = minf(soil[i]["nutrients"] + FALLOW_GAIN, 1.0)
	for id in plants:
		if stage_of(id) == Stage.SPENT:
			continue
		var scores := needs(id, tomorrow)
		# A plant that is too cold to grow is resting, and hardly drinks.
		if scores["warmth"] < RESTING_WARMTH:
			if tomorrow.high < species_of(id).best_low:
				_count(report["cold"], species_of(id).id)
		elif wants_water(id, tomorrow):
			_count(report["thirsty"], species_of(id).id)
	return report


## Frost and hail set a plant back. Only a hard frost, well below what it can bear, ends it.
func _weather_plant(id: int, today: DayWeather, snow: float, report: Dictionary) -> void:
	var plant := plants[id]
	var species := species_of(id)
	for mark: String in ["frosted", "bruised"]:
		plant[mark] = maxi(plant[mark] - 1, 0)
	if stage_of(id) in [Stage.SEED, Stage.SPENT]:
		return
	if today.kind == DayWeather.Kind.HAIL:
		plant["bruised"] = MARKED_NIGHTS
		plant["care"] = maxf(plant["care"] - HAIL_CARE_LOST, 0.0)
		_count(report["bruised"], species.id)
	if not fears_frost(id, today, snow):
		return
	if fears_hard_frost(id, today, snow):
		plant["ended"] = true
		_count(report["ended"], species.id)
		return
	plant["frosted"] = MARKED_NIGHTS
	plant["care"] = maxf(plant["care"] - FROST_CARE_LOST, 0.0)
	plant["stress"] = mini(plant["stress"] + 1, MAX_STRESS)
	_count(report["nipped"], species.id)


static func _drying(today: DayWeather) -> float:
	return clampf(0.22 + (today.high - 45.0) * 0.008, 0.12, 0.6) * DayWeather.DRYING[today.kind]


static func _change_stress(plant: Dictionary, score: float, stage: Stage) -> void:
	# Seeds simply wait for good conditions.
	if stage == Stage.SEED:
		return
	if score < BAD_NIGHT:
		plant["stress"] = mini(plant["stress"] + 1, MAX_STRESS)
	elif score >= GOOD_NIGHT:
		plant["stress"] = maxi(plant["stress"] - 3, 0)


static func _count(tally: Dictionary, key: String) -> void:
	tally[key] = tally.get(key, 0) + 1


# --- Sharing and saving ----------------------------------------------------------------

func to_dictionary() -> Dictionary:
	return {"soil": soil.duplicate(true), "plants": plants.duplicate(true), "stores": stores.duplicate(true), "next_id": _next_id, "rained": rained}


## Rebuilds a garden from saved or received data, or returns null if it does not add up.
static func from_dictionary(raw: Dictionary) -> Garden:
	var garden := Garden.new()
	var raw_soil: Variant = raw.get("soil")
	if not raw_soil is Array or raw_soil.size() != garden.soil.size():
		return null
	for i in garden.soil.size():
		if not _fits(raw_soil[i], garden.soil[i]):
			return null
		garden.soil[i] = raw_soil[i].duplicate()
	if not raw.get("plants") is Dictionary or not raw.get("stores") is Dictionary or not raw.get("next_id") is int:
		return null
	for id: Variant in raw["plants"]:
		if not id is int or not raw["plants"][id] is Dictionary:
			return null
		var plant: Dictionary = raw["plants"][id].merged(NEW_PLANT)
		if not is_plant(plant):
			return null
		garden.plants[id] = plant
	for species_id: Variant in raw["stores"]:
		var tally: Variant = raw["stores"][species_id]
		if Species.find(str(species_id)) == null or not tally is Array or tally.size() != 2:
			return null
		garden.stores[str(species_id)] = [int(tally[0]), float(tally[1])]
	garden._next_id = raw["next_id"]
	garden.rained = raw["rained"] if raw.get("rained") is float else 0.0
	return garden


static func is_plant(raw: Variant) -> bool:
	return _fits(raw, NEW_PLANT) and Species.find(raw["species"]) != null and has_slot(raw["slot"])


static func _fits(raw: Variant, example: Dictionary) -> bool:
	if not raw is Dictionary or not raw.has_all(example.keys()):
		return false
	for key: String in example:
		if typeof(raw[key]) != typeof(example[key]):
			return false
	return true


## Applies a change that the host made.
func apply_patch(patch: Dictionary) -> void:
	for square: int in patch.get("soil", {}):
		soil[square] = patch["soil"][square].duplicate()
	for id: int in patch.get("plants", {}):
		if patch["plants"][id] == null:
			plants.erase(id)
		else:
			plants[id] = patch["plants"][id].duplicate()
	rained = patch.get("rained", rained)
	if patch.has("stores"):
		stores.assign(patch["stores"].duplicate(true))
