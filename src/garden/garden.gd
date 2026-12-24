class_name Garden
extends RefCounted
## The garden and the rules for everything that happens in it. Holds no graphics and no
## networking: the host changes it, and guests receive the same changes as patches.
##
## The lawn is a grid of squares. Those inside a bed have soil, and each of them has two by
## two planting slots. Slots are counted across the whole lawn, not from the corner of a bed.

enum Ground { ROUGH, DUG, TILLED }
enum Tool { SHOVEL, HOE, TROWEL, CAN, SHEARS, BASKET, HATCHET, PICK }
enum Stage { SEED, SPROUT, YOUNG, MATURE, FLOWERING, RIPE, PAST, SPENT }

const SLOTS_PER_SQUARE := 2
const SLOTS := Layout.SQUARES * SLOTS_PER_SQUARE
const TOOL_NAMES: Array[String] = ["shovel", "hoe", "trowel", "watering can", "shears", "basket", "hatchet", "pick"]
const STAGE_NAMES: Array[String] = [
	"Seed", "Sprout", "Young", "Grown", "In flower", "Ready to pick", "Past its best", "All picked",
]

const START_MOISTURE := 0.3
## Seeds need steady damp soil to wake up.
const SEED_DAMP := 0.45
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
const WIND_CARE_LOST := 0.4
## What a climber left to sprawl on the ground keeps of its quality.
const SPRAWLING := 0.85
## Beds without drainage turn soggy on the second day of heavy rain in a row.
const SOGGY_DAYS := 2
## Neighbors ask for something not yet planted only if it is ready within this many days.
const QUICK_DAYS := 14
const SOGGY_WATER := 0.5
## How moist sprinklers leave the soil each morning.
const SPRINKLED := 0.75

## Compost feeds a square this much, and only soil below the limit has room for it.
const COMPOST_SCOOP := 0.35
const COMPOST_LIMIT := 0.6
## Winter days warmer than this, as under glass, keep a plant awake.
const AWAKE_ABOVE := 55.0
## Fruit left this long past its best falls by itself, and the plant looks to next year.
const FALLS_AFTER := 10
## What pruning adds to each harvest, as a share of the usual one.
const PRUNED_SHARE := 0.34
const FROST_SWEETNESS := 0.2
## A plant this new can be dug up and planted again.
const JUST_PLANTED := 3.0
## A slow plant counts as nearly ready within this many days.
const NEARLY_READY := 14

const WELCOME_MOISTURE := 0.75
const NEW_SOIL := {"ground": Ground.ROUGH, "moisture": START_MOISTURE, "nutrients": START_NUTRIENTS, "rainy_days": 0}

## A bee can set one extra fruit per picking. Roots, greens and wind-pollinated crops are unaffected.
const BEE_CROPS := ["cucumber", "zucchini", "strawberry", "pumpkin", "cantaloupe", "butternut",
	"watermelon", "raspberry", "blueberry", "passionfruit", "meyer_lemon"]
## What every plant keeps track of. Saves from older versions get these for anything new.
const NEW_PLANT := {
	"species": "", "variety": false, "slot": Vector2i.ZERO, "growth": 0.0, "stress": 0, "care": 0.0, "nights": 0,
	"ripe_nights": 0, "waited": 0, "picked": 0, "by": 1, "frosted": 0, "bruised": 0, "bent": 0, "ended": false,
	"chill": 0, "cropped": 0, "asleep": false, "pruned": false, "pollinated": false, "sweet": false,
}

## Kinds that are nearly ready in gardens nobody is in now. Neighbors wait for those too.
var growing_elsewhere: Array[String] = []
var layout := Layout.new()
## Square -> the entries of NEW_SOIL, for every square inside a bed. Moisture and nutrients
## run from 0 to 1.
var soil: Dictionary[Vector2i, Dictionary] = {}
## Plant id -> the entries of NEW_PLANT. "by" is the player who planted it, "frosted",
## "bruised" and "bent" count the nights until damage has grown out, and "ended" means a hard
## frost finished it. "chill" counts cold nights, "cropped" is the last year a yearly plant
## finished its crop, and "asleep" means it is resting for the winter. Add and remove plants with _put_plant and _remove_plant.
var plants: Dictionary[int, Dictionary] = {}
## The shared purse, seeds, basket and tools.
var market := Market.new()
# A display is bought at placement and returned at full price, like garden pieces.
const FURNISHINGS := ["flower_sign", "bench", "glow_post", "butterfly_dish", "sanctuary",
	"moon_lamp", "bloom_bunny", "sun_wheel", "pie_pumpkin", "snow_friend"]
const DISPLAY_COUNT := 6
var furnishings: Dictionary[int, String] = {}
## Species id -> [count, total quality], shared by everyone.
var stores: Dictionary[String, Array]:
	get:
		return market.stores

## How much of today's rain has soaked in so far.
var rained := 0.0

var _next_id := 1
## The day it is, for yearly plants to count from. Kept up by pass_night and Session.
var current_day := 1
var first_days := preload("res://src/garden/first_days.gd").new()
var outing := preload("res://src/garden/discoveries.gd").new()
var project := preload("res://src/garden/season_projects.gd").new()
## The logs, stones and other things to gather around this garden today.
var wilds := WildNodes.new()
## Stops reached in this garden during the current festival.
var festival_stops := 0


## Slot -> the id of the plant covering it.
var _covered: Dictionary[Vector2i, int] = {}
## Square -> nutrients, for lawn where a bed stood on tired soil. It recovers with time.
var _resting: Dictionary[Vector2i, float] = {}


func _init() -> void:
	var first_bed := _new_piece(PieceKind.find("basic_bed"), Layout.FIRST_BED, 1)
	first_bed["paid"] = 0
	_put_piece(first_bed, {})


static func welcome_count(species: Species) -> int:
	return 3 if species.size <= SLOTS_PER_SQUARE else 2


## Gets the first bed ready for a group that comes to a new garden: dug, raked and moist,
## with a few half-grown plants in the back.
func welcome(species: Species) -> void:
	for square: Vector2i in soil:
		soil[square].merge({"ground": Ground.TILLED, "moisture": WELCOME_MOISTURE}, true)
	var step := maxi(species.size, SLOTS_PER_SQUARE)
	for i in welcome_count(species):
		_put_plant(_next_id, {"species": species.id, "slot": Layout.FIRST_BED.position * SLOTS_PER_SQUARE + Vector2i(i * step, 0),
			"growth": species.days * 0.5, "care": 1.0, "nights": 1}.merged(NEW_PLANT))
		_next_id += 1


# --- Looking things up -----------------------------------------------------------------

## Whether there is soil here to plant in.
func has_slot(slot: Vector2i) -> bool:
	return soil.has(square_of(slot)) and slot.x >= 0 and slot.y >= 0


static func square_of(slot: Vector2i) -> Vector2i:
	return slot / SLOTS_PER_SQUARE


static func slots_of(squares: Rect2i) -> Rect2i:
	return Rect2i(squares.position * SLOTS_PER_SQUARE, squares.size * SLOTS_PER_SQUARE)


## The corner slot of a plant set down around this slot. Large plants line up with squares,
## and with a cage or stake that is waiting for them.
func corner_for(species: Species, slot: Vector2i) -> Vector2i:
	if species.size == 1:
		return slot
	var support := layout.piece_at(PieceKind.Layer.SUPPORT, square_of(slot))
	if support and layout.pieces[support]["size"] * SLOTS_PER_SQUARE == Vector2i.ONE * species.size:
		return layout.pieces[support]["at"] * SLOTS_PER_SQUARE
	var corner := slot - Vector2i.ONE * (species.size / 2 - 1)
	corner = (corner / SLOTS_PER_SQUARE) * SLOTS_PER_SQUARE
	var bed := slots_of(layout.area_of(layout.bed_at(square_of(slot))))
	return corner.clamp(bed.position, (bed.end - Vector2i.ONE * species.size).max(bed.position))


static func area(corner: Vector2i, species: Species) -> Rect2i:
	return Rect2i(corner, Vector2i.ONE * species.size)


static func squares_in(slots: Rect2i) -> Array[Vector2i]:
	var first := square_of(slots.position)
	return Layout.squares_in(Rect2i(first, square_of(slots.end - Vector2i.ONE) - first + Vector2i.ONE))


## The id of the plant covering a slot, or 0.
func plant_at(slot: Vector2i) -> int:
	return _covered.get(slot, 0)


func species_of(id: int) -> Species:
	return Species.find(plants[id]["species"])


func stage_of(id: int) -> Stage:
	var plant := plants[id]
	var species := species_of(id)
	if plant["ended"] or (plant["picked"] >= species.picks and not species.is_yearly):
		return Stage.SPENT
	var growth: float = plant["growth"]
	if growth < species.sprout_days:
		return Stage.SEED
	if growth >= species.days:
		return Stage.PAST if plant["ripe_nights"] > species.keeps_days else Stage.RIPE
	var share := 1.0 if plant["cropped"] and not species.is_bulb() else inverse_lerp(species.sprout_days, species.days, growth)
	if share < 0.25:
		return Stage.SPROUT
	if share < 0.55:
		return Stage.YOUNG
	if species.has_flowers and growth > species.days - species.bloom_days():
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
		"water": species.water_score(soil_under(id, "moisture")) * (SOGGY_WATER if is_soggy(id) else 1.0),
		"warmth": species.warmth_score(high_for(id, today)),
		"light": species.light_score(light_for(id, today)),
		"nutrients": 1.0 if feeds_itself else clampf(soil_under(id, "nutrients") / FULL_NUTRIENTS, 0.0, 1.0),
	}


## The share of a clear summer day's light that reaches it.
func light_for(id: int, today: DayWeather) -> float:
	var cover := cover_of(id)
	return today.light() * cover.light if cover else today.light()


## A bulb that has bloomed waits underground until its waking season.
static func is_dormant(species: Species, plant: Dictionary, day: int) -> bool:
	return species.is_bulb() and plant["cropped"] > 0 and plant["growth"] <= 0.0 and GardenCalendar.season_name(day) != species.wakes


static func sleeps_on(species: Species, day: int, high: float) -> bool:
	return species.winters and GardenCalendar.season_of(day) == GardenCalendar.Season.WINTER and high < AWAKE_ABOVE


## Whether it is resting, and wants nothing for now.
func is_resting(id: int, day: int) -> bool:
	return plants[id]["asleep"] or is_dormant(species_of(id), plants[id], day)


## Adds one night's growth. A plant grows no further than its winter chill and season allow.
static func advance(species: Species, plant: Dictionary, score: float, day: int) -> void:
	if is_dormant(species, plant, day):
		return
	var most := species.days
	var is_waiting: bool = (plant["chill"] < species.chill_nights
		or (not species.crops.is_empty() and not GardenCalendar.season_name(day + 1) in species.crops)
		or (species.is_yearly and plant["cropped"] >= GardenCalendar.year_of(day + 1)))
	# Once ripening has begun it carries on into the next season.
	if is_waiting and plant["growth"] <= species.waiting_growth():
		most = species.waiting_growth()
	# Winter sleep is part of a slow plant's years, so those days count too.
	plant["growth"] = maxf(plant["growth"], minf(plant["growth"] + (1.0 if plant["asleep"] else score), most))
	# Allow for rounding, so ten tenths of a day make a whole one.
	if plant["growth"] > species.days - 0.001:
		plant["growth"] = species.days


## Ends a yearly plant's crop and sets it towards the next.
static func finish_year(species: Species, plant: Dictionary, day: int) -> void:
	# A crop that ripened before New Year belongs to the year before.
	plant["cropped"] = GardenCalendar.year_of(maxi(day - plant["ripe_nights"] - plant["waited"], 1))
	plant.merge({"picked": 0, "ripe_nights": 0, "waited": 0, "pruned": false, "pollinated": false, "sweet": false, "chill": 0, "care": 0.0, "nights": 0}, true)
	plant["growth"] = 0.0 if species.is_bulb() else maxf(species.days - species.rest_days, species.sprout_days)


func squares_under(id: int) -> Array[Vector2i]:
	return squares_in(area(plants[id]["slot"], species_of(id)))


## The kind of bed a plant grows in.
func bed_of(id: int) -> PieceKind:
	return layout.kind_of(layout.bed_at(square_of(plants[id]["slot"])))


## The cover over a plant, or null.
func cover_of(id: int) -> PieceKind:
	var cover := layout.piece_at(PieceKind.Layer.COVER, square_of(plants[id]["slot"]))
	return layout.kind_of(cover) if cover else null


## The day's high as a plant feels it, in its bed and under its cover.
func high_for(id: int, today: DayWeather) -> float:
	var high := bed_of(id).felt_high(today.high)
	var cover := cover_of(id)
	return cover.felt_high(high) if cover else high


func low_for(id: int, today: DayWeather) -> float:
	var cover := cover_of(id)
	return cover.felt_low(today.low) if cover else today.low


## Days of heavy rain in a bed that cannot drain. Seeds and finished plants do not mind.
func is_soggy(id: int) -> bool:
	return (not stage_of(id) in [Stage.SEED, Stage.SPENT]
		and squares_under(id).any(func(square: Vector2i) -> bool: return soil[square]["rainy_days"] >= SOGGY_DAYS))


## True for a climber or tall plant with nothing to hold on to, once it is big enough to care.
func lacks_support(id: int) -> bool:
	var species := species_of(id)
	if species.supports.is_empty() or stage_of(id) in [Stage.SEED, Stage.SPROUT, Stage.SPENT]:
		return false
	for square in squares_under(id):
		var support := layout.piece_at(PieceKind.Layer.SUPPORT, square)
		if not support or not layout.pieces[support]["kind"] in species.supports:
			return true
	return false


func fears_wind(id: int, today: DayWeather) -> bool:
	var cover := cover_of(id)
	return today.kind in [DayWeather.Kind.WIND, DayWeather.Kind.STORM] and lacks_support(id) and not (cover and cover.is_heated())


func fears_hail(id: int, today: DayWeather) -> bool:
	var cover := cover_of(id)
	return (today.kind == DayWeather.Kind.HAIL and not stage_of(id) in [Stage.SEED, Stage.SPENT]
		and not (cover and cover.stops_hail))


## The average moisture or nutrients under a plant.
func soil_under(id: int, measure: String) -> float:
	var total := 0.0
	var squares := squares_under(id)
	for square in squares:
		total += soil[square][measure]
	return total / squares.size()


## The squares a watering can wets: all of a large plant, and more around it with a better can.
func watered_squares(slot: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for square in squares_in(touched_slots(Tool.CAN, slot)):
		if soil.has(square):
			found.append(square)
	return found


## The squares a tool works on at once: more with better tools, but never beyond one bed.
func tool_area(tool: Tool, slot: Vector2i) -> Rect2i:
	var square := square_of(slot)
	var width := maxi(_tool_width(tool), 1)
	var corner := square - Vector2i.ONE * (width / 2)
	if width == 2:
		# Spread towards the half of the square that is looked at.
		corner = square - Vector2i.ONE + slot % SLOTS_PER_SQUARE
	# Near an edge it slides inwards, to stay as wide as the bed allows.
	var bed := layout.area_of(layout.bed_at(square))
	var size := (Vector2i.ONE * width).min(bed.size)
	return Rect2i(corner.clamp(bed.position, bed.end - size), size)


## In squares. Nothing means one plant at a time.
func _tool_width(tool: Tool) -> int:
	var level := market.level_of(Upgrade.TOOLS[tool])
	return level + 1 if tool in [Tool.SHOVEL, Tool.HOE, Tool.CAN] else level


## The slots that using a tool here would touch, for the marker on the ground.
func touched_slots(tool: Tool, slot: Vector2i, seed_id := "") -> Rect2i:
	var id := plant_at(slot)
	var squares := slots_of(tool_area(tool, slot))
	if id:
		var own := area(plants[id]["slot"], species_of(id))
		if tool == Tool.CAN:
			return own.merge(squares)
		var is_wide := tool in [Tool.SHEARS, Tool.BASKET] and _tool_width(tool) > 0
		return own.merge(squares) if is_wide and offer(tool, slot)["can"] else own
	var species := Species.packet(seed_id)
	if tool == Tool.TROWEL and species and (species.size > 1 or _tool_width(tool) == 0):
		return area(corner_for(species, slot), species)
	return squares if tool in [Tool.SHOVEL, Tool.HOE, Tool.TROWEL, Tool.CAN] else slots_of(Rect2i(square_of(slot), Vector2i.ONE))


## Growth follows the scarcest need (Liebig's law of the minimum).
static func lowest(scores: Dictionary) -> float:
	return scores.values().min()


## Average care so far, from 0 to 1.
func quality_of(id: int) -> float:
	var plant := plants[id]
	var care: float = plant["care"] / plant["nights"] if plant["nights"] > 0 else 1.0
	var quality := care * (0.7 if stage_of(id) == Stage.PAST else 1.0) * (SPRAWLING if lacks_support(id) else 1.0)
	return minf(quality + (FROST_SWEETNESS if plant["sweet"] else 0.0), 1.0)


## What one picking gives.
func yield_of(id: int) -> int:
	var species := species_of(id)
	return species.amount + int(plants[id]["pollinated"]) + (maxi(1, roundi(species.amount * PRUNED_SHARE)) if plants[id]["pruned"] else 0)


func wants_pruning(id: int) -> bool:
	var species := species_of(id)
	var plant := plants[id]
	if plant["pruned"] or plant["ended"]:
		return false
	match species.prune:
		"shoots", "pinch":
			return plant["picked"] == 0 and stage_of(id) in [Stage.YOUNG, Stage.MATURE, Stage.FLOWERING]
		"winter":
			return plant["asleep"] and stage_of(id) == Stage.MATURE
	return false


## The squares under a plant, or that the hoe would work, with room for compost.
func hungry_squares(tool: Tool, slot: Vector2i) -> Array[Vector2i]:
	var id := plant_at(slot)
	var found: Array[Vector2i] = []
	if id and (species_of(id).nutrients <= 0.0 or stage_of(id) == Stage.SPENT):
		return found
	for square in squares_under(id) if id else Layout.squares_in(tool_area(tool, slot)):
		if soil[square]["nutrients"] < COMPOST_LIMIT and soil[square]["ground"] == Ground.TILLED:
			found.append(square)
	return found

# --- Using tools -----------------------------------------------------------------------

## What a tool would do here, for the prompt on screen and for the host's check:
## "can" (whether it works), "text", "tool" (a better tool, or -1), "advice" (what the better
## tool would do) and "hold" (needs a steady press, because it cannot be undone).
## With "today" given, it only suggests watering plants that need it.
func offer(tool: Tool, slot: Vector2i, seed_id := "", today: DayWeather = null) -> Dictionary:
	if not has_slot(slot):
		return _refuse("")
	var id := plant_at(slot)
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
			if _has_ground(tool, slot, Ground.ROUGH):
				return _allow("Dig the soil")
		Tool.HOE:
			if not id and _has_ground(tool, slot, Ground.DUG):
				return _allow("Rake it smooth")
			if not hungry_squares(tool, slot).is_empty():
				if market.compost > 0:
					return _allow("Feed with compost, %d left" % market.compost)
				if not id:
					return _refuse("No compost left.\n%s sells it, and old plants dug in make more" % Neighbor.with_trade(Neighbor.Trade.SEEDS).title)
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
			if id and tool == Tool.SHEARS and wants_pruning(id):
				return _allow("Prune the %s" % species_of(id).title)
	return _suggest(slot, id, today)


## Whether any soil within the tool's reach is in this state.
func _has_ground(tool: Tool, slot: Vector2i, ground: int) -> bool:
	for square in Layout.squares_in(tool_area(tool, slot)):
		if soil[square]["ground"] == ground:
			return true
	return false


func _allow(text: String, hold := false) -> Dictionary:
	return {"can": true, "text": text, "tool": -1, "advice": "", "hold": hold}


func _refuse(text: String, tool := -1) -> Dictionary:
	return {"can": false, "text": text, "tool": tool, "advice": text, "hold": false}


func _harvest_name(id: int) -> String:
	var species := species_of(id)
	# "Cut the chard" reads better than "Cut the bunch of chard".
	if " of " in species.item and species.item != species.title:
		return species.plural.get_slice(" of ", 1)
	return species.item if species.amount == 1 else species.plural


## The tool that would help here, when the one in hand does not.
func _suggest(slot: Vector2i, id: int, today: DayWeather) -> Dictionary:
	if not id:
		match soil[square_of(slot)]["ground"]:
			Ground.ROUGH:
				return _refuse("Dig the soil", Tool.SHOVEL)
			Ground.DUG:
				return _refuse("Rake it smooth", Tool.HOE)
		return _refuse("Plant something", Tool.TROWEL)
	var species := species_of(id)
	match stage_of(id):
		Stage.SPENT:
			return _refuse("Dig in the %s" % species.title, Tool.SHOVEL)
		Stage.RIPE, Stage.PAST:
			return _refuse("%s the %s" % [species.harvest_verb, _harvest_name(id)], species.harvest_tool)
	if today and is_resting(id, today.day):
		return _refuse("Prune the %s" % species.title, Tool.SHEARS) if wants_pruning(id) else _refuse("Resting")
	var is_dry := species.water_score(soil_under(id, "moisture")) < THIRSTY
	if is_dry and (today == null or wants_water(id, today)):
		return _refuse("Water", Tool.CAN)
	if is_dry:
		return _refuse("")
	if stage_of(id) == Stage.SEED and soil_under(id, "moisture") < SEED_DAMP and (today == null or rain_to_come(today) <= 0.0):
		return _refuse("Water the seeds", Tool.CAN)
	if wants_pruning(id):
		return _refuse("Prune the %s" % species.title, Tool.SHEARS)
	if market.compost > 0 and species.nutrients > 0.0 and soil_under(id, "nutrients") < FULL_NUTRIENTS:
		return _refuse("Feed with compost", Tool.HOE)
	return _refuse("Growing nicely" if plants[id]["stress"] == 0 else "Getting better")


func _offer_planting(slot: Vector2i, seed_id: String) -> Dictionary:
	var species := Species.packet(seed_id)
	if species == null:
		return _refuse("")
	var is_pond := layout.kind_of(layout.bed_at(square_of(slot))).is_pond
	if species.is_pond_plant() and not is_pond:
		return _refuse("%s grows in a pond.\nPress {build} to build one" % species.label())
	if is_pond and not species.is_pond_plant():
		return _refuse("%s would not like living in a pond" % species.label())
	var slots := area(corner_for(species, slot), species)
	for square in squares_in(slots):
		if not soil.has(square):
			return _refuse("This bed is too small for %s" % species.named())
	for covered in Layout.squares_in(slots):
		if _covered.has(covered):
			return _refuse("Not enough room for %s here" % species.named())
	# Large plants need several squares, which is easy to miss when the nearest one is ready.
	if species.size > SLOTS_PER_SQUARE and soil[square_of(slot)]["ground"] == Ground.TILLED:
		for square in squares_in(slots):
			if soil[square]["ground"] != Ground.TILLED:
				return _refuse("%s needs %s squares.\nDig and rake the others first" % [species.label(), species.squares_word()])
	for square in squares_in(slots):
		if soil[square]["ground"] == Ground.ROUGH:
			return _refuse("Dig the soil", Tool.SHOVEL)
	for square in squares_in(slots):
		if soil[square]["ground"] == Ground.DUG:
			return _refuse("Rake it smooth", Tool.HOE)
	if seed_id.begins_with(Species.SAVED):
		var name: String = Species.VARIETIES[species.id]
		if market.seeds.get(seed_id, 0) < 1:
			return _refuse("No %s seeds left. Grow more %s to find another." % [name, species.title])
		return _allow("Plant %s" % name)
	if market.seeds.get(seed_id, 0) < 1:
		return _refuse("No %s left.\n%s sells them at the market" % [species.starts_name(), Neighbor.with_trade(Neighbor.Trade.SEEDS).title])
	return _allow("Plant %s" % species.named())


## Uses a tool and returns what changed, or an empty dictionary if it could not be used.
## "say" is a line for the gnome who did it.
func use(tool: Tool, slot: Vector2i, seed_id := "", player := 1) -> Dictionary:
	if not offer(tool, slot, seed_id)["can"]:
		return {}
	var id := plant_at(slot)
	match tool:
		Tool.SHOVEL:
			return _dig_in(id) if id else _work_ground(tool, slot, Ground.ROUGH, Ground.DUG)
		Tool.HOE:
			if not id and _has_ground(tool, slot, Ground.DUG):
				return _work_ground(tool, slot, Ground.DUG, Ground.TILLED)
			return _feed(hungry_squares(tool, slot))
		Tool.TROWEL:
			return _plant(slot, seed_id, player)
		Tool.CAN:
			var wetter := {}
			for wet_square in watered_squares(slot):
				soil[wet_square]["moisture"] = minf(soil[wet_square]["moisture"] + ONE_POUR, 1.0)
				wetter[wet_square] = soil[wet_square].duplicate()
			return {"soil": wetter}
		Tool.SHEARS, Tool.BASKET:
			return _harvest(tool, slot) if is_ready(id) and species_of(id).harvest_tool == tool else _prune(id)
	return {}


func _prune(id: int) -> Dictionary:
	const WORDS := {
		"shoots": "The side shoots are off, so more will go into the fruit.",
		"pinch": "Pinched out. It will branch, and give more.",
		"winter": "A tidy winter shape. Expect more from it next year.",
	}
	plants[id]["pruned"] = true
	return {"plants": {id: plants[id].duplicate()}, "say": WORDS[species_of(id).prune]}


## One scoop of compost for each square, as far as it goes.
func _feed(squares: Array[Vector2i]) -> Dictionary:
	var changed := {}
	for square in squares:
		if market.compost < 1:
			break
		market.compost -= 1
		soil[square]["nutrients"] = minf(soil[square]["nutrients"] + COMPOST_SCOOP, 1.0)
		changed[square] = soil[square].duplicate()
	return {"soil": changed, "market": market.to_dictionary(), "say": "A good meal for the soil."}


func _work_ground(tool: Tool, slot: Vector2i, from: int, to: int) -> Dictionary:
	var changed := {}
	for square in Layout.squares_in(tool_area(tool, slot)):
		if soil[square]["ground"] == from:
			soil[square]["ground"] = to
			changed[square] = soil[square].duplicate()
	return {"soil": changed}


func _plant(slot: Vector2i, seed_id: String, player: int) -> Dictionary:
	var spots: Array[Vector2i] = [slot]
	if Species.packet(seed_id).size == 1 and _tool_width(Tool.TROWEL) > 0:
		spots.append_array(Layout.squares_in(slots_of(tool_area(Tool.TROWEL, slot))))
	var planted := {}
	for spot in spots:
		if not _offer_planting(spot, seed_id)["can"]:
			continue
		var id := _next_id
		_next_id += 1
		market.seeds[seed_id] -= 1
		var species := Species.packet(seed_id)
		_put_plant(id, {"species": species.id, "variety": seed_id.begins_with(Species.SAVED),
			"slot": corner_for(species, spot), "by": player}.merged(NEW_PLANT))
		planted[id] = plants[id].duplicate()
	return {"plants": planted, "market": market.to_dictionary()}


func _dig_in(id: int) -> Dictionary:
	var species := species_of(id)
	var changed := {}
	# Yearly plants can be moved, and dahlia tubers lifted for another year.
	var is_moved: bool = species.is_yearly and not plants[id]["ended"]
	var was_seed: bool = stage_of(id) == Stage.SEED or plants[id]["growth"] < JUST_PLANTED or is_moved or species.lifts
	var bulk: float = 0.0 if was_seed and not plants[id]["ended"] else plants[id]["growth"] / species.days
	for square in squares_under(id):
		soil[square]["nutrients"] = minf(soil[square]["nutrients"] + COMPOST * bulk, 1.0)
		changed[square] = soil[square].duplicate()
	var packet := (Species.SAVED if plants[id]["variety"] else "") + species.id
	_remove_plant(id)
	if bulk >= 0.5:
		market.compost += maxi(species.squares(), 1)
	if was_seed:
		market.seeds[packet] = market.seeds.get(packet, 0) + 1
	var words := "The %s goes back in your seed box." if was_seed else "The %s goes into the soil, and will feed the next one."
	return {"soil": changed, "plants": {id: null}, "market": market.to_dictionary(), "say": words % (species.starts_name(1) if was_seed else species.title)}


## Picks the plant here, and with a better tool the ripe ones of its kind around it too.
func _harvest(tool: Tool, slot: Vector2i) -> Dictionary:
	var first := plant_at(slot)
	var species := species_of(first)
	var picked: Array[int] = [first]
	if _tool_width(tool) > 0:
		for near in Layout.squares_in(slots_of(tool_area(tool, slot))):
			var id := plant_at(near)
			if id and not id in picked and plants[id]["species"] == species.id and is_ready(id):
				picked.append(id)
	var is_past := stage_of(first) == Stage.PAST
	var quality := 0.0
	var patch := {"soil": {}, "plants": {}}
	var total := 0
	var saved := 0
	for id in picked:
		if plants[id]["variety"] and plants[id]["picked"] == 0:
			saved += 2
		total += yield_of(id)
		quality += quality_of(id) / picked.size()
		_pick(id, patch)
	var count := species.count_text(total)
	patch["say"] = "%s, %s." % [count, species.taste]
	if is_past:
		patch["say"] = "%s. %s" % [count, species.past]
	elif quality < 0.55:
		patch["say"] = "%s, small but sound." % count
	if saved:
		var packet := Species.SAVED + species.id
		market.seeds[packet] = market.seeds.get(packet, 0) + saved
		patch["say"] += " Saved %d %s seeds." % [saved, Species.VARIETIES[species.id]]
	patch["market"] = market.to_dictionary()
	return patch


func _pick(id: int, patch: Dictionary) -> void:
	var species := species_of(id)
	var plant := plants[id]
	market.put_in_basket(species, yield_of(id), quality_of(id))
	plant["pollinated"] = false
	plant["picked"] += 1
	if species.is_yearly and (plant["picked"] >= species.picks or species.regrow_days <= 0.0):
		finish_year(species, plant, current_day)
		patch["plants"][id] = plant.duplicate()
		return
	plant["ripe_nights"] = 0
	plant["waited"] = 0
	if species.regrow_days > 0.0:
		plant["growth"] = species.days - species.regrow_days
		patch["plants"][id] = plant.duplicate()
		return
	# Pulling up a root leaves its soil loose, ready to plant again. Its leaves stay behind.
	var square := square_of(plant["slot"])
	soil[square]["nutrients"] = minf(soil[square]["nutrients"] + LEAF_COMPOST, 1.0)
	_remove_plant(id)
	patch["soil"][square] = soil[square].duplicate()
	patch["plants"][id] = null


func _put_plant(id: int, plant: Dictionary) -> void:
	if plants.has(id):
		_remove_plant(id)
	plants[id] = plant
	for slot in Layout.squares_in(area(plant["slot"], species_of(id))):
		_covered[slot] = id


func _remove_plant(id: int) -> void:
	for slot in Layout.squares_in(area(plants[id]["slot"], species_of(id))):
		if _covered.get(slot) == id:
			_covered.erase(slot)
	plants.erase(id)


# --- Gathering and crafting ------------------------------------------------------------

## What a tool would do to a resource node, in the same form as offer().
func offer_node(id: int, tool: Tool) -> Dictionary:
	if not wilds.standing.has(id):
		return _refuse("")
	var kind := RawMaterial.find(wilds.standing[id]["kind"])
	if tool == kind.tool:
		return _allow("%s the %s" % [kind.verb, kind.node])
	return _refuse(kind.node[0].to_upper() + kind.node.substr(1), kind.tool)


## Takes one piece of material from a node. Returns what changed, or an empty dictionary.
func gather(id: int, tool: Tool, feet: Vector2, allowance := 0.0) -> Dictionary:
	if not offer_node(id, tool)["can"] or feet.distance_to(wilds.standing[id]["at"]) > WildNodes.REACH + allowance:
		return {}
	var node := wilds.standing[id]
	var kind: String = node["kind"]
	market.materials[kind] = market.materials.get(kind, 0) + 1
	node["left"] -= 1
	var is_done: bool = node["left"] <= 0
	if is_done:
		wilds.standing.erase(id)
	return {"nodes": {id: null if is_done else node.duplicate()}, "market": market.to_dictionary(),
		"gathered": {"kind": kind, "at": node["at"], "tool": tool}}


## Makes one decoration out of materials, ready to place.
func craft(kind_id: String) -> Dictionary:
	var kind := PieceKind.find(kind_id)
	if kind == null or not market.make(kind):
		return {}
	return {"market": market.to_dictionary(), "crafted": kind_id}


# --- Building --------------------------------------------------------------------------

## The squares a new piece would take. A cage or stake settles around the plant it is for.
func building_area(kind: PieceKind, from: Vector2i, to: Vector2i) -> Rect2i:
	if kind.layer == PieceKind.Layer.SUPPORT and kind.placing == PieceKind.Placing.FIXED:
		for slot in Layout.squares_in(slots_of(Rect2i(from, Vector2i.ONE))):
			var id := plant_at(slot)
			if id and species_of(id).size == kind.size.x * SLOTS_PER_SQUARE:
				return Rect2i(square_of(plants[id]["slot"]), kind.size)
	var bed := rebuilt_bed(kind, from, to)
	return layout.area_of(bed) if bed else layout.area_for(kind, from, to)


## The bed that a click with another kind of bed would rebuild in place, or 0.
func rebuilt_bed(kind: PieceKind, from: Vector2i, to: Vector2i) -> int:
	var bed := layout.bed_at(from) if kind.is_bed() and from == to else 0
	return bed if bed and layout.kind_of(bed) != kind else 0


func why_not_build(kind: PieceKind, from: Vector2i, to: Vector2i, player := 1) -> String:
	if not market.has_plan(kind.id):
		if kind.id == "sanctuary":
			return "Catch a bug at the path flowers first"
		if kind.id == "moon_lamp":
			return "Find fireflies on all three paths after 8 pm"
		return "Earn this at the seasonal festival"
	var bed := rebuilt_bed(kind, from, to)
	if bed:
		if not layout.belongs_to(bed, player):
			return "Only the host can change this bed"
		if kind.is_pond != layout.kind_of(bed).is_pond and not _plants_in(bed).is_empty():
			return "Its plants would not like that.\nDig them up first"
	else:
		var reason := layout.why_not(kind, building_area(kind, from, to), 0, player)
		if reason != "":
			return reason
	if kind.is_craft_only() and not market.crafted.has(kind.id):
		return "Craft this in your inventory first"
	var cost := build_cost(kind, from, to, player)
	return "That costs %d coins, and you have %d" % [cost, market.coins] if cost > market.coins else ""


## The coins that building here takes, less what it replaces. Below nothing, coins come back.
func build_cost(kind: PieceKind, from: Vector2i, to: Vector2i, player := 1) -> int:
	var bed := rebuilt_bed(kind, from, to)
	if bed:
		var squares := layout.area_of(bed).get_area()
		var difference := kind.cost_for(squares) - layout.kind_of(bed).cost_for(squares)
		return maxi(difference, -layout.pieces[bed]["paid"])
	var space := building_area(kind, from, to)
	if not kind.placing in [PieceKind.Placing.EACH, PieceKind.Placing.LINE]:
		return 0 if market.crafted.has(kind.id) else kind.cost_for(space.get_area())
	var cost := 0
	# Crafted ones go first, and coins pay for the rest.
	var ready: int = market.crafted.get(kind.id, 0)
	for square in layout.free_squares(kind, space, player):
		if ready > 0:
			ready -= 1
			continue
		var old := layout.piece_at(kind.layer, square)
		cost += kind.cost - (layout.pieces[old]["paid"] if old else 0)
	return cost


## The coins that taking a piece back returns: all that was paid for it and what stands in it.
func refund_of(id: int) -> int:
	var total: int = layout.pieces[id]["paid"]
	if layout.kind_of(id).is_bed():
		for fitting in layout.fittings_of(id):
			total += layout.pieces[fitting]["paid"]
	return total


## Places a piece, or fills an area with single squares of it. Returns what changed, or an
## empty dictionary if it does not fit.
func build(kind_id: String, from: Vector2i, to: Vector2i, player := 1) -> Dictionary:
	var kind := PieceKind.find(kind_id)
	if kind == null or not Layout.LAWN.has_point(from) or not Layout.LAWN.has_point(to):
		return {}
	var space := building_area(kind, from, to)
	if why_not_build(kind, from, to, player) != "":
		return {}
	var cost := build_cost(kind, from, to, player)
	market.coins -= cost
	var patch := {"pieces": {}, "soil": {}, "market": market.to_dictionary()}
	var bed := rebuilt_bed(kind, from, to)
	if bed:
		var rebuilt := layout.pieces[bed].duplicate()
		rebuilt["kind"] = kind.id
		rebuilt["paid"] += cost
		layout.put(bed, rebuilt)
		patch["pieces"][bed] = rebuilt.duplicate()
		if kind.is_pond:
			for square in Layout.squares_in(layout.area_of(bed)):
				_flood(square)
				patch["soil"][square] = soil[square].duplicate()
		# Its plants stand at a new height.
		patch["plants"] = {}
		for id in _plants_in(bed):
			patch["plants"][id] = plants[id].duplicate()
		return patch
	if kind.placing in [PieceKind.Placing.EACH, PieceKind.Placing.LINE]:
		for square in layout.free_squares(kind, space, player):
			var old := layout.piece_at(kind.layer, square)
			if old:
				layout.drop(old)
				patch["pieces"][old] = null
			_put_piece(_take_piece(kind, Rect2i(square, Vector2i.ONE), player), patch)
	else:
		_put_piece(_take_piece(kind, space, player), patch)
	patch["market"] = market.to_dictionary()
	if kind.group == "water":
		patch["soil"].merge(sprinkle(), true)
	return patch


## A crafted one from the inventory if there is any, and otherwise a new one for coins.
func _take_piece(kind: PieceKind, space: Rect2i, player: int) -> Dictionary:
	var piece := _new_piece(kind, space, player)
	if market.crafted.has(kind.id):
		market.store(kind.id, -1)
		piece.merge({"paid": 0, "made": true}, true)
	return piece


static func _new_piece(kind: PieceKind, space: Rect2i, player: int) -> Dictionary:
	return {"kind": kind.id, "at": space.position, "size": space.size, "by": player, "paid": kind.cost_for(space.get_area())}


func _put_piece(piece: Dictionary, patch: Dictionary) -> void:
	var id := layout.next_id
	layout.next_id += 1
	layout.put(id, piece)
	if patch.has("pieces"):
		patch["pieces"][id] = piece.duplicate()
	if not layout.kind_of(id).is_bed():
		return
	for square in Layout.squares_in(layout.area_of(id)):
		soil[square] = NEW_SOIL.duplicate()
		soil[square]["nutrients"] = _resting.get(square, START_NUTRIENTS)
		_resting.erase(square)
		if layout.kind_of(id).is_pond:
			_flood(square)
		if patch.has("soil"):
			patch["soil"][square] = soil[square].duplicate()


## Pond mud needs no digging and never dries.
func _flood(square: Vector2i) -> void:
	soil[square]["ground"] = Ground.TILLED
	soil[square]["moisture"] = 1.0


## Why a piece cannot be taken back, or "" when it can.
func why_keep(id: int) -> String:
	if layout.pieces[id].has("honey"):
		return "Bottle the honey first, or move the hive instead"
	if layout.kind_of(id).is_heated():
		var bed := layout.bed_at(layout.pieces[id]["at"])
		for plant in _plants_in(bed) if bed else ([] as Array[int]):
			if Climate.here().needs_glass(species_of(plant)) and stage_of(plant) != Stage.SPENT:
				return "The %s needs this to stay warm.\nMove the whole bed instead" % species_of(plant).title
	if not layout.kind_of(id).is_bed():
		return ""
	for plant in _plants_in(id):
		if stage_of(plant) != Stage.SPENT:
			return "Something is growing here.\nMove the bed instead, or dig up its plants first"
	if layout.beds().size() == 1:
		return "This is your only bed.\nMove it instead, or build another first"
	return ""


## Returns a piece to the shed. Finished plants go with their bed, and so do its supports
## and cover.
func take_back(id: int) -> Dictionary:
	if not layout.pieces.has(id) or why_keep(id) != "":
		return {}
	market.coins += refund_of(id)
	if layout.pieces[id].get("made", false):
		market.store(layout.pieces[id]["kind"], 1)
	var patch := {"pieces": {id: null}, "soil": {}, "plants": {}, "market": market.to_dictionary()}
	if layout.kind_of(id).is_bed():
		for plant in _plants_in(id):
			_remove_plant(plant)
			patch["plants"][plant] = null
		for fitting in layout.fittings_of(id):
			layout.drop(fitting)
			patch["pieces"][fitting] = null
		for square in Layout.squares_in(layout.area_of(id)):
			if soil[square]["nutrients"] < START_NUTRIENTS:
				_resting[square] = soil[square]["nutrients"]
			soil.erase(square)
			patch["soil"][square] = null
	layout.drop(id)
	return patch


## The squares a piece would fill at a new corner, turned by a quarter or not.
func moved_area(id: int, corner: Vector2i, is_turned: bool) -> Rect2i:
	var kind := layout.kind_of(id)
	if kind.placing == PieceKind.Placing.BED:
		return layout.area_for(kind, corner, corner)
	if kind.placing == PieceKind.Placing.FIXED and kind.needs_bed():
		return building_area(kind, corner, corner)
	var size: Vector2i = layout.pieces[id]["size"]
	size = Vector2i(size.y, size.x) if is_turned else size
	return Rect2i(corner.clamp(Vector2i.ZERO, (Layout.SQUARES - size).max(Vector2i.ZERO)), size)


func why_not_move(id: int, space: Rect2i) -> String:
	return layout.why_not(layout.kind_of(id), space, id)


## Moves a piece. A bed takes its soil, plants, supports and cover along.
func move_piece(id: int, corner: Vector2i, is_turned: bool, half_turn := false) -> Dictionary:
	if not layout.pieces.has(id) or not Layout.LAWN.has_point(corner):
		return {}
	var from := layout.area_of(id)
	var to := moved_area(id, corner, is_turned)
	if why_not_move(id, to) != "":
		return {}
	var patch := {"pieces": {}, "soil": {}, "plants": {}}
	var is_bed := layout.kind_of(id).is_bed()
	var fittings: Array[int] = []
	var growing: Array[int] = []
	if is_bed:
		fittings = layout.fittings_of(id)
		growing = _plants_in(id)
	var moving: Dictionary[int, Dictionary] = {}
	moving[id] = {"at": to.position, "size": to.size}
	if layout.kind_of(id).group == "decor":
		moving[id]["facing"] = (layout.pieces[id].get("facing", 0) + int(is_turned) + 2 * int(half_turn)) % 4
	for fitting in fittings:
		var old := layout.area_of(fitting)
		moving[fitting] = {
			"at": to.position + _carried(old.position - from.position, old.size, from.size, is_turned),
			"size": Vector2i(old.size.y, old.size.x) if is_turned else old.size,
		}
	# Lift everything before setting anything down, because old and new places may overlap.
	var pieces: Dictionary[int, Dictionary] = {}
	for piece: int in moving:
		pieces[piece] = moving[piece].merged(layout.pieces[piece])
		layout.drop(piece)
	for piece in pieces:
		layout.put(piece, pieces[piece])
		patch["pieces"][piece] = pieces[piece].duplicate()
	if is_bed:
		_carry_soil(from, to, is_turned, patch)
		_carry_plants(growing, from, to, is_turned, patch)
	if layout.kind_of(id).group == "water" or is_bed:
		patch["soil"].merge(sprinkle(), true)
	return patch


func _carry_soil(from: Rect2i, to: Rect2i, is_turned: bool, patch: Dictionary) -> void:
	var carried: Dictionary[Vector2i, Dictionary] = {}
	for square in Layout.squares_in(from):
		carried[to.position + _carried(square - from.position, Vector2i.ONE, from.size, is_turned)] = soil[square]
		soil.erase(square)
		patch["soil"][square] = null
	for square in carried:
		soil[square] = carried[square]
		patch["soil"][square] = soil[square].duplicate()


func _carry_plants(growing: Array[int], from: Rect2i, to: Rect2i, is_turned: bool, patch: Dictionary) -> void:
	var lifted: Dictionary[int, Dictionary] = {}
	for id in growing:
		var offset: Vector2i = plants[id]["slot"] - from.position * SLOTS_PER_SQUARE
		lifted[id] = plants[id].duplicate()
		lifted[id]["slot"] = to.position * SLOTS_PER_SQUARE + _carried(
			offset, Vector2i.ONE * species_of(id).size, from.size * SLOTS_PER_SQUARE, is_turned)
		_remove_plant(id)
	for id in lifted:
		_put_plant(id, lifted[id])
		patch["plants"][id] = lifted[id].duplicate()


## Where something of this size ends up inside a bed of the given size, once it is turned.
static func _carried(offset: Vector2i, size: Vector2i, bed_size: Vector2i, is_turned: bool) -> Vector2i:
	return Vector2i(bed_size.y - offset.y - size.y, offset.x) if is_turned else offset


func _plants_in(bed: int) -> Array[int]:
	var found: Array[int] = []
	for slot in Layout.squares_in(slots_of(layout.area_of(bed))):
		var id := plant_at(slot)
		if id and plants[id]["slot"] == slot:
			found.append(id)
	return found


## Runs every connected sprinkler and returns the soil it changed.
func sprinkle() -> Dictionary:
	var changed := {}
	for sprinkler in layout.running_sprinklers():
		for square in layout.watered_by(sprinkler):
			if soil[square]["moisture"] < SPRINKLED:
				soil[square]["moisture"] = SPRINKLED
				changed[square] = soil[square].duplicate()
	return changed


# --- Overnight -------------------------------------------------------------------------

## Lets rain fall on every square and returns what changed.
func soak(amount: float) -> Dictionary:
	rained += amount
	var changed := {}
	for square in soil:
		soil[square]["moisture"] = minf(soil[square]["moisture"] + amount, 1.0)
		changed[square] = soil[square].duplicate()
	return {"soil": changed, "rained": rained}


func rain_to_come(today: DayWeather) -> float:
	return maxf(today.rainfall() - rained, 0.0)


## Whether a plant needs the can today. One resting in the cold hardly drinks, and rain that
## is still to come may be enough.
func wants_water(id: int, today: DayWeather) -> bool:
	var species := species_of(id)
	return (stage_of(id) != Stage.SPENT and not is_resting(id, today.day) and species.warmth_score(high_for(id, today)) >= RESTING_WARMTH
		and species.water_score(soil_under(id, "moisture") + rain_to_come(today)) < THIRSTY)


## Would tonight's frost harm this plant? Seeds are safe in the ground.
func fears_frost(id: int, today: DayWeather, snow := 0.0) -> bool:
	var species := species_of(id)
	# Asleep for the winter, a plant can bear any cold.
	if plants[id]["asleep"] or stage_of(id) in [Stage.SEED, Stage.SPENT] or low_for(id, today) > species.hardy_to:
		return false
	return species.is_tender() or snow < SNOW_BLANKET


## A frost so far below what the plant can bear that it would end its season.
func fears_hard_frost(id: int, today: DayWeather, snow := 0.0) -> bool:
	return fears_frost(id, today, snow) and low_for(id, today) < species_of(id).hardy_to - HARD_FROST_MARGIN


## Grows everything by one night at the end of today. Returns the species ids that
## sprouted, flowered, became ready, met frost, hail or wind, or woke up thirsty.
func pass_night(today: DayWeather, tomorrow: DayWeather, snow := 0.0) -> Dictionary:
	var report := {
		"sprouted": {}, "flowering": {}, "ready": {}, "thirsty": {}, "cold": {},
		"nipped": {}, "ended": {}, "bruised": {}, "bent": {}, "sprinkled": 0,
		"asking": [], "in_stock": [], "rescued": false,
	}
	# Going to bed early does not send the rain away.
	soak(maxf(today.rainfall() - rained, 0.0))
	rained = 0.0
	if not GardenCalendar.festival_open(tomorrow.day) or GardenCalendar.day_of_season(tomorrow.day) == GardenCalendar.FESTIVAL_START:
		festival_stops = 0
	current_day = tomorrow.day
	for square in soil:
		var is_filling := today.rainfall() >= DayWeather.RAINFALL[DayWeather.Kind.RAIN]
		var bed := layout.kind_of(layout.bed_at(square))
		soil[square]["rainy_days"] = soil[square]["rainy_days"] + 1 if is_filling and not bed.drains else 0
	report["honey"] = _fill_hives(today.day)
	# Bees work during the day just ending. The next morning may be rainy.
	var bees := insects_fly(today) and layout.pieces.values().any(func(piece: Dictionary) -> bool: return piece["kind"] == "bee_hotel")
	report["pollinated"] = {}
	report["varieties"] = {}
	var is_planted: Dictionary[Vector2i, bool] = {}
	for id in plants:
		var before := stage_of(id)
		var was_small: bool = plants[id]["growth"] < JUST_PLANTED
		var species := species_of(id)
		var plant := plants[id]
		var score := lowest(needs(id, today))
		var squares := squares_in(area(plant["slot"], species))
		var is_idle := is_resting(id, today.day)
		# Cold only makes a plant wait. It is not a sign of poor care.
		var high := high_for(id, today)
		var is_paused := high < species.best_low and species.warmth_score(high) < RESTING_WARMTH
		if before != Stage.SPENT and not is_idle and not is_paused:
			plant["care"] += score
			plant["nights"] += 1
			_change_stress(plant, score, before)
		if low_for(id, today) < Species.CHILL_BELOW:
			plant["chill"] = mini(plant["chill"] + 1, 999)
		if plant["growth"] >= species.days:
			plant["ripe_nights"] += 2 if high_for(id, today) > species.best_high + HEAT_BOLT_MARGIN else 1
		elif before != Stage.SPENT:
			advance(species, plant, score, today.day)
		for square in squares:
			if before not in [Stage.SEED, Stage.SPENT] and not is_idle:
				is_planted[square] = true
				soil[square]["nutrients"] = clampf(soil[square]["nutrients"] - species.nutrients * score, LEAST_NUTRIENTS, 1.0)
		_weather_plant(id, today, snow, report)
		_turn_season(id, tomorrow)
		var after := stage_of(id)
		if was_small and plant["growth"] >= JUST_PLANTED and not plant["variety"] and plant["picked"] == 0 \
				and after != Stage.SPENT and market.try_variety(species.id, id, plant["slot"]):
			plant["variety"] = true
			_count(report["varieties"], species.id)
		if bees and before == Stage.FLOWERING and not is_idle and not plant["pollinated"] \
				and species.id in BEE_CROPS and after in [Stage.FLOWERING, Stage.RIPE] and not cover_of(id):
			plant["pollinated"] = true
			_count(report["pollinated"], species.id)
		if before == Stage.SEED and after != Stage.SEED:
			_count(report["sprouted"], species.id)
		if after == Stage.FLOWERING and before == Stage.MATURE:
			_count(report["flowering"], species.id)
		if after == Stage.RIPE and before != Stage.RIPE:
			_count(report["ready"], species.id)
	for square in soil:
		var bed := layout.kind_of(layout.bed_at(square))
		soil[square]["moisture"] = maxf(soil[square]["moisture"] - _drying(today) * bed.drying, 0.0)
		if not is_planted.has(square):
			soil[square]["nutrients"] = minf(soil[square]["nutrients"] + FALLOW_GAIN, 1.0)
	for square: Vector2i in _resting.keys():
		_resting[square] += FALLOW_GAIN
		if _resting[square] >= START_NUTRIENTS:
			_resting.erase(square)
	# The sprinklers come on before breakfast, unless the rain will do it.
	if tomorrow.rainfall() < DayWeather.RAINFALL[DayWeather.Kind.RAIN]:
		report["sprinkled"] = sprinkle().size()
	for id in plants:
		if stage_of(id) == Stage.SPENT or is_resting(id, tomorrow.day):
			continue
		var scores := needs(id, tomorrow)
		# A plant that is too cold to grow is resting, and hardly drinks.
		if scores["warmth"] < RESTING_WARMTH:
			if high_for(id, tomorrow) < species_of(id).best_low:
				_count(report["cold"], species_of(id).id)
		elif wants_water(id, tomorrow):
			_count(report["thirsty"], species_of(id).id)
	report["visitors"] = []
	for habitat: String in visitor_spots(tomorrow):
		if market.visits.has(habitat):
			continue
		market.visits[habitat] = true
		var gift := Species.find(Market.VISITOR_GIFTS[habitat])
		market.seeds[gift.id] = market.seeds.get(gift.id, 0) + gift.packet_seeds
		report["visitors"].append(habitat)
	market.nights += 1
	market.tended_today = false
	report["mail"] = market.post.deliver(tomorrow, Place.here.id, market.nights)
	report["asking"] = market.pass_night(market.nights, _crops_in_reach(tomorrow.day), growing_elsewhere)
	report["in_stock"] = market.new_on_the_shelf()
	report["rescued"] = market.rescue(plants.keys().any(func(id: int) -> bool: return stage_of(id) != Stage.SPENT))
	return report


const HIVE_REACH := 2.35
const FULL_COMB := 3


## The flavor is set on the day the comb fills, even if bottled next season.
func _fill_hives(day: int) -> int:
	var filled := 0
	var gain := 0
	for piece: Dictionary in layout.pieces.values():
		if piece.kind != "beehive" or piece.has("honey"):
			continue
		if gain == 0:
			gain = 2 if _has_blossoms(day) else 1
		piece.comb = mini(FULL_COMB, piece.get("comb", 0) + gain)
		if piece.comb == FULL_COMB:
			piece.honey = Market.HONEY.keys()[GardenCalendar.season_of(day)]
			filled += 1
	return filled


func bottle_honey(id: int, feet: Vector2) -> Dictionary:
	var hive: Dictionary = layout.pieces.get(id, {})
	if hive.get("kind") != "beehive" or not hive.has("honey"):
		return {}
	var at := MapData.area_middle(layout.area_of(id))
	if feet.distance_to(Vector2(at.x, at.z)) > HIVE_REACH:
		return {}
	var flavor: String = hive.honey
	hive.erase("honey")
	hive.erase("comb")
	market.jars[flavor] = market.jars.get(flavor, 0) + 1
	return {"market": market.to_dictionary(), "pieces": {id: hive.duplicate()}, "bottled": flavor}


func observe_bird(feet: Vector2, path: int, map: MapData, hour: float) -> Dictionary:
	if not Market.WINGS.perching(hour) or path < 0 or path >= map.nectar.size():
		return {}
	if feet.distance_to(map.nectar[path]) > Market.WINGS.REACH:
		return {}
	var index := Market.WINGS.bird(path, current_day)
	if market.birds & (1 << index):
		return {}
	market.birds |= 1 << index
	return {"market": market.to_dictionary(), "bird_seen": index}


func net_butterfly(feet: Vector2, path: int, map: MapData, hour: float) -> Dictionary:
	if not Market.WINGS.flying(hour) or path < 0 or path >= map.nectar.size():
		return {}
	if feet.distance_to(map.nectar[path]) > Market.WINGS.REACH:
		return {}
	var index := Market.WINGS.species(path, current_day)
	if market.butterflies & (1 << index):
		return {}
	var unlock := market.butterflies == 0
	market.butterflies |= 1 << index
	return {"market": market.to_dictionary(), "butterfly": index, "sanctuary": unlock}


func gather_light(feet: Vector2, map: MapData, hour: float) -> Dictionary:
	if hour < Market.FIREFLY_HOUR or market.has_plan("moon_lamp"):
		return {}
	for i in map.mooncaps.size():
		if not (market.fireflies & (1 << i)) and feet.distance_squared_to(map.mooncaps[i]) <= 2.25 * 2.25:
			market.fireflies |= 1 << i
			return {"market": market.to_dictionary(), "firefly": Market.TRAILS[i]}
	return {}


func visit_festival(feet: Vector2, map: MapData) -> Dictionary:
	if not GardenCalendar.festival_open(current_day) or festival_stops == GardenCalendar.ALL_STOPS:
		return {}
	for i in map.festival_stops.size():
		if (festival_stops & (1 << i)) or feet.distance_to(map.festival_stops[i]) > 1.22:
			continue
		festival_stops |= 1 << i
		var patch := {"festival_stops": festival_stops}
		if festival_stops == GardenCalendar.ALL_STOPS:
			var season := GardenCalendar.season_of(current_day)
			var prize: String = GardenCalendar.PRIZES[season]
			if market.has_plan(prize):
				market.compost += 3
				patch["repeat_festival"] = true
			else:
				market.prizes |= 1 << season
			patch["market"] = market.to_dictionary()
			patch["festival_reward"] = prize
		return patch
	return {}


func festival_clues() -> String:
	var left: Array[String] = []
	for i in GardenCalendar.STOPS.size():
		if not (festival_stops & (1 << i)):
			left.append(GardenCalendar.STOPS[i])
	return ", ".join(left)


static func insects_fly(weather: DayWeather) -> bool:
	return weather.high > 55.0 and weather.rainfall() == 0.0 and weather.kind != DayWeather.Kind.WIND


## One visitor per kind. A second shelter gives it a different stop each day.
func visitor_spots(weather: DayWeather) -> Dictionary[String, int]:
	var stops: Dictionary[String, int] = {}
	if weather.kind in [DayWeather.Kind.STORM, DayWeather.Kind.HAIL]:
		return stops
	var insects := insects_fly(weather)
	for habitat: String in Market.VISITOR_GIFTS:
		if habitat == "pond":
			if weather.high <= 50.0:
				continue
		elif habitat != "birdhouse" and not insects:
			continue
		var choices: Array[int] = []
		for id in layout.pieces:
			if layout.pieces[id]["kind"] != habitat:
				continue
			if habitat == "pond" and layout.piece_at(PieceKind.Layer.COVER, layout.area_of(id).position):
				continue
			choices.append(id)
		if choices.is_empty() or (habitat == "butterfly_dish" and not _has_blossoms(weather.day)):
			continue
		choices.sort()
		stops[habitat] = choices[weather.day % choices.size()]
	return stops


func _has_blossoms(day: int) -> bool:
	for id in plants:
		var stage := stage_of(id)
		if stage == Stage.FLOWERING or (stage == Stage.RIPE and species_of(id).picture == "flower"):
			if not is_resting(id, day):
				return true
	return false


## Lets a yearly plant drop what nobody picked, and go to sleep or wake for the new day.
func _turn_season(id: int, tomorrow: DayWeather) -> void:
	var species := species_of(id)
	var plant := plants[id]
	if plant["ended"]:
		return
	if species.is_yearly:
		var is_over: bool = plant["ripe_nights"] > species.keeps_days + FALLS_AFTER
		if not species.crops.is_empty() and not GardenCalendar.season_name(tomorrow.day) in species.crops:
			is_over = is_over or plant["picked"] > 0 or stage_of(id) == Stage.PAST
		if is_over:
			finish_year(species, plant, tomorrow.day - 1)
	var is_ripe: bool = plant["growth"] >= species.days
	# Fruit that ripens in winter keeps its plant awake until it is picked.
	plant["asleep"] = sleeps_on(species, tomorrow.day, high_for(id, tomorrow)) and not (is_ripe and "winter" in species.crops)
	if plant["asleep"] and is_ripe and species.is_yearly:
		finish_year(species, plant, tomorrow.day - 1)


## What a neighbor could fairly ask for: in the basket, growing, or in season and quick to grow.
func nearly_ready() -> Array[String]:
	var found: Array[String] = []
	for id in plants:
		if stage_of(id) != Stage.SPENT and not plants[id]["asleep"] and species_of(id).days - plants[id]["growth"] <= NEARLY_READY and not plants[id]["species"] in found:
			found.append(plants[id]["species"])
	return found


func _crops_in_reach(day: int) -> Array[String]:
	var season := GardenCalendar.season_name(day)
	var growing := nearly_ready()
	var found: Array[String] = []
	for species in Species.all():
		if market.is_unlocked(species) and (stores.has(species.id) or species.id in growing or (season in species.seasons and species.days <= QUICK_DAYS)):
			found.append(species.id)
	return found


## Makes a deal at the market and returns what changed, with "say" for whoever made it.
func trade(deal: String, what: String, count: int) -> Dictionary:
	var say := market.trade(deal, what, count)
	return {} if say == "" else {"market": market.to_dictionary(), "say": say}


## Frost and hail set a plant back. Only a hard frost, well below what it can bear, ends it.
func _weather_plant(id: int, today: DayWeather, snow: float, report: Dictionary) -> void:
	var plant := plants[id]
	var species := species_of(id)
	for mark: String in ["frosted", "bruised", "bent"]:
		plant[mark] = maxi(plant[mark] - 1, 0)
	# Something to lean on puts a bent plant right by morning.
	if not lacks_support(id):
		plant["bent"] = 0
	if stage_of(id) in [Stage.SEED, Stage.SPENT]:
		return
	if fears_wind(id, today):
		plant["bent"] = MARKED_NIGHTS
		plant["care"] = maxf(plant["care"] - WIND_CARE_LOST, 0.0)
		_count(report["bent"], species.id)
	if fears_hail(id, today):
		plant["bruised"] = MARKED_NIGHTS
		plant["care"] = maxf(plant["care"] - HAIL_CARE_LOST, 0.0)
		_count(report["bruised"], species.id)
	if species.sweetens and stage_of(id) >= Stage.MATURE and low_for(id, today) <= DayWeather.FREEZING:
		plant["sweet"] = true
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
	return clampf(0.22 + (today.high - 45.0) * 0.008, 0.12, 0.6) * DayWeather.DRYING[today.kind] * today.climate.drying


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

func furnish(slot: int, item: String) -> Dictionary:
	if slot < 0 or slot >= DISPLAY_COUNT or item == furnishings.get(slot, ""):
		return {}
	if item != "" and (item not in FURNISHINGS or not market.has_plan(item)):
		return {}
	var cost := furnishing_cost(slot, item)
	if cost > market.coins:
		return {}
	market.coins -= cost
	if item == "":
		furnishings.erase(slot)
	else:
		furnishings[slot] = item
	return {"furnishings": furnishings.duplicate(), "market": market.to_dictionary()}


func furnishing_cost(slot: int, item: String) -> int:
	var credit := PieceKind.find(furnishings[slot]).cost if furnishings.has(slot) else 0
	return (PieceKind.find(item).cost if item != "" else 0) - credit


func to_dictionary() -> Dictionary:
	return {"furnishings": furnishings.duplicate(), "pieces": layout.pieces.duplicate(true), "next_piece": layout.next_id,
		"first_days": first_days.snapshot(),
		"outing": outing.snapshot(),
		"project": project.snapshot(),
		"wilds": wilds.to_dictionary(),
		"resting": _resting.duplicate(), "soil": soil.duplicate(true), "plants": plants.duplicate(true), "market": market.to_dictionary(), "next_id": _next_id, "rained": rained, "today": current_day, "festival_stops": festival_stops}


## Rebuilds a garden from saved or received data, or returns null if it does not add up.
static func from_dictionary(raw: Dictionary) -> Garden:
	if not raw.get("plants") is Dictionary or not raw.get("next_id") is int:
		return null
	if raw.get("soil") is Array:
		raw = _from_one_bed(raw)
	if not raw.get("soil") is Dictionary or not raw.get("pieces") is Dictionary or not raw.get("next_piece") is int:
		return null
	var garden := Garden.new()
	if raw.get("market") is Dictionary:
		garden.market = Market.from_dictionary(raw["market"])
	elif raw.get("stores") is Dictionary:
		garden.market = Market.for_older_garden(raw["stores"])
	else:
		return null
	if garden.market == null:
		return null
	garden.soil.clear()
	garden.layout = Layout.new()
	garden.layout.next_id = raw["next_piece"]
	# Beds first, because supports and covers stand on them.
	for beds_only: bool in [true, false]:
		for id: Variant in raw["pieces"]:
			var piece: Variant = raw["pieces"][id]
			if piece is Dictionary:
				piece = piece.merged(Layout.NEW_PIECE)
			if not id is int or not Layout.is_piece(piece):
				return null
			var kind := PieceKind.find(piece["kind"])
			if kind.is_bed() != beds_only:
				continue
			if garden.layout.why_not(kind, Rect2i(piece["at"], piece["size"]), id) != "":
				return null
			garden.layout.put(id, piece.duplicate())
	for bed in garden.layout.beds():
		for square in Layout.squares_in(garden.layout.area_of(bed)):
			var ground: Variant = raw["soil"].get(square)
			if not ground is Dictionary or not _fits(ground.merged(NEW_SOIL), NEW_SOIL):
				return null
			garden.soil[square] = ground.merged(NEW_SOIL)
	for id: Variant in raw["plants"]:
		if not id is int or not raw["plants"][id] is Dictionary:
			return null
		var plant: Dictionary = raw["plants"][id].merged(NEW_PLANT)
		if not garden._can_hold(plant):
			return null
		garden._put_plant(id, plant)
	garden._next_id = raw["next_id"]
	var resting: Variant = raw.get("resting", {})
	if resting is Dictionary:
		for square: Variant in resting:
			if square is Vector2i and resting[square] is float:
				garden._resting[square] = clampf(resting[square], 0.0, 1.0)
	garden.current_day = raw["today"] if raw.get("today") is int else 1
	garden.first_days.restore(raw.get("first_days"), garden.current_day)
	garden.outing.restore(raw.get("outing"))
	garden.project.restore(raw.get("project"))
	garden.wilds.restore(raw.get("wilds"))
	# Before there were other gardens, neighbors counted by the date.
	if GardenCalendar.festival_open(garden.current_day) and raw.get("festival_stops") is int:
		garden.festival_stops = clampi(raw.festival_stops, 0, GardenCalendar.ALL_STOPS)
	var room: Variant = raw.get("furnishings", {})
	if not room is Dictionary:
		return null
	for slot: Variant in room:
		if not slot is int or slot < 0 or slot >= DISPLAY_COUNT or not room[slot] is String:
			return null
		if room[slot] not in FURNISHINGS or not garden.market.has_plan(room[slot]):
			return null
		garden.furnishings[slot] = room[slot]
	if garden.market.nights == 0:
		garden.market.nights = garden.current_day
	garden.rained = raw["rained"] if raw.get("rained") is float else 0.0
	return garden


func _can_hold(plant: Dictionary) -> bool:
	if not _fits(plant, NEW_PLANT) or Species.find(plant["species"]) == null:
		return false
	if plant["variety"] and not Species.VARIETIES.has(plant["species"]):
		return false
	return Layout.squares_in(area(plant["slot"], Species.find(plant["species"]))).all(
		func(slot: Vector2i) -> bool: return has_slot(slot) and not _covered.has(slot))


## Saves from before there was building had one bed, with squares and slots counted from its
## corner, and plants that brought their own supports.
static func _from_one_bed(raw: Dictionary) -> Dictionary:
	var squares := Layout.squares_in(Layout.FIRST_BED)
	if raw["soil"].size() != squares.size():
		return {}
	var garden := Garden.new()
	garden.market.coins = 1 << 20
	var soil_by_square := {}
	for i in squares.size():
		soil_by_square[squares[i]] = raw["soil"][i]
	var moved := {}
	for id: Variant in raw["plants"]:
		var plant: Variant = raw["plants"][id]
		if not plant is Dictionary or not plant.get("slot") is Vector2i or not plant.get("species") is String:
			return {}
		moved[id] = plant.duplicate()
		moved[id]["slot"] += slots_of(Layout.FIRST_BED).position
		var species := Species.find(plant["species"])
		if species and not species.supports.is_empty():
			var square := square_of(moved[id]["slot"])
			garden.build(species.supports[0], square, square)
	# These were never paid for.
	for id in garden.layout.pieces:
		garden.layout.pieces[id]["paid"] = 0
	return raw.merged({
		"soil": soil_by_square, "plants": moved,
		"pieces": garden.layout.pieces, "next_piece": garden.layout.next_id,
	}, true)


static func _fits(raw: Variant, example: Dictionary) -> bool:
	if not raw is Dictionary or not raw.has_all(example.keys()):
		return false
	for key: String in example:
		if typeof(raw[key]) != typeof(example[key]):
			return false
	return true


## Applies a change that the host made.
func apply_patch(patch: Dictionary) -> void:
	if patch.has("furnishings"):
		furnishings.assign(patch.furnishings)
	if patch.has("outing"):
		outing.restore(patch.outing)
	if patch.has("project"):
		project.restore(patch.project)
	if patch.has("first_days"):
		first_days.restore(patch.first_days, current_day)
	if patch.has("festival_stops"):
		festival_stops = patch.festival_stops
	# Clear what has gone before adding, because pieces and plants may swap places.
	for id: int in patch.get("pieces", {}):
		if layout.pieces.has(id):
			layout.drop(id)
	for id: int in patch.get("plants", {}):
		if plants.has(id):
			_remove_plant(id)
	for id: int in patch.get("pieces", {}):
		if patch["pieces"][id] != null:
			layout.put(id, patch["pieces"][id].duplicate())
	for square: Vector2i in patch.get("soil", {}):
		if patch["soil"][square] == null:
			soil.erase(square)
		else:
			soil[square] = patch["soil"][square].duplicate()
	for id: int in patch.get("plants", {}):
		if patch["plants"][id] != null:
			_put_plant(id, patch["plants"][id].duplicate())
	for id: int in patch.get("nodes", {}):
		if patch["nodes"][id] == null:
			wilds.standing.erase(id)
		else:
			wilds.standing[id] = patch["nodes"][id].duplicate()
	rained = patch.get("rained", rained)
	if patch.has("market"):
		market = Market.from_dictionary(patch["market"])
