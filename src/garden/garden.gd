class_name Garden
extends RefCounted
## The garden and the rules for everything that happens in it. Holds no graphics and no
## networking: the host changes it, and guests receive the same changes as patches.
##
## Beds are built on the squares of the lawn, and each square of a bed keeps count of its own
## water and food. Holes and plants can be anywhere in a bed. Where they are is a "spot",
## counted in squares and parts of squares from the corner of the lawn.

enum Tool { SHOVEL, HOE, TROWEL, CAN, SHEARS, BASKET, HATCHET, PICK, ROD }
enum Stage { SEED, SPROUT, YOUNG, MATURE, FLOWERING, RIPE, PAST, SPENT }

const OldPlots := preload("res://src/garden/old_plots.gd")
const Pollination := preload("res://src/garden/pollination.gd")
## Lumps of beeswax that come with a jar of honey.
const WAX_PER_JAR := 2
## Holes and stems are never closer than this, so there is room for the trowel.
const LEAST_GAP := 0.25
## Looking this close to a plant or a hole means that one.
const NEARBY := 0.22
## Holes stay this far from the sides of a bed.
const BED_MARGIN := 0.14
## Plants share the ground without harm until they are closer than this part less than advised.
const LEEWAY := 0.08
## Even the most crowded plant gets this share of a good night.
const LEAST_ROOM := 0.3
## Below this share of its room a plant shows that it is crowded.
const CRAMPED := 0.8
## The part of its own space, as a square, that a plant needs its bed to have.
const BED_SHARE := 0.4
## How much of its room a plant takes at each stage. Seedlings can stand close for a while.
const BULK: Array[float] = [0.0, 0.3, 0.7, 1.0, 1.0, 1.0, 1.0, 0.0]
## How far the can and the hoe spread around the middle, with each better tool.
const SPREADS: Array[float] = [0.6, 1.15, 1.6]
## How far better trowels, shears and baskets reach. The first ones do one plant at a time.
const REACHES: Array[float] = [0.0, 1.0, 1.7]
## Holes the shovel can dig in one go, and how far from the middle they can be.
const HOLES_AT_ONCE: Array[int] = [1, 4, 9]
const DIG_REACH := 4.0
## How far from its stem, in squares, a click still puts a stake or cage at a plant.
const SUPPORT_REACH := 1.3
const TOOL_NAMES: Array[String] = ["shovel", "hoe", "trowel", "watering can", "shears", "basket", "hatchet", "pick", "fishing rod"]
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
const NEW_SOIL := {"moisture": START_MOISTURE, "nutrients": START_NUTRIENTS, "rainy_days": 0}

## What every plant keeps track of. Saves from older versions get these for anything new.
const NEW_PLANT := {
	"species": "", "variety": "", "spot": Vector2.ZERO, "settled": false, "growth": 0.0, "stress": 0, "care": 0.0, "nights": 0,
	"ripe_nights": 0, "waited": 0, "picked": 0, "by": 1, "frosted": 0, "bruised": 0, "bent": 0, "ended": false,
	"chill": 0, "cropped": 0, "asleep": false, "pruned": false, "pollinated": false, "well_set": false, "sweet": false, "luck": 0.5,
	"mystery": "", "crossed": "",
}

## Kinds that are nearly ready in gardens nobody is in now. Neighbors wait for those too.
var growing_elsewhere: Array[String] = []
var layout := Layout.new()
## The wallpaper in this garden's cottage. See Wallpaper.
var walls: Dictionary[int, Dictionary] = {}
## Square -> the entries of NEW_SOIL, for every square inside a bed. Moisture and nutrients
## run from 0 to 1.
var soil: Dictionary[Vector2i, Dictionary] = {}
## Hole id -> its spot. Holes wait for something to be planted in them.
var holes: Dictionary[int, Vector2] = {}
## Plant id -> the entries of NEW_PLANT. "settled" plants come from older saves and do not
## crowd each other. "by" is the player who planted it, "frosted",
## "bruised" and "bent" count the nights until damage has grown out, and "ended" means a hard
## frost finished it. "chill" counts cold nights, "cropped" is the last year a yearly plant
## finished its crop, and "asleep" means it is resting for the winter. "luck" is
## how lucky the next picking is in size, from 0 to 1. "pollinated" and "well_set" are the two
## steps of pollination.gd, and last until the next picking. "mystery" is the
## packet it grew from while nobody knows its variety, and "crossed" the packet of mystery seeds in its
## next picking, both from cross.gd. Add and remove plants with _put_plant and _remove_plant.
var plants: Dictionary[int, Dictionary] = {}
## The shared purse, seeds, basket and tools.
var market := Market.new():
	set(value):
		market = value
		market.project = project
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
## A catch uses up just this pond's spot. The journal travels with the players.
var fished_on := 0
## Stops reached in this garden during the current festival.
var festival_stops := 0


## Bed -> the plants in it, and plant -> its bed and the share of its roots in each square.
var _by_bed: Dictionary[int, Array] = {}
var _bed_of: Dictionary[int, int] = {}
var _roots: Dictionary[int, Dictionary] = {}
## Square -> nutrients, for lawn where a bed stood on tired soil. It recovers with time.
var _resting: Dictionary[Vector2i, float] = {}


func _init() -> void:
	market.project = project
	var first_bed := _new_piece(PieceKind.find("basic_bed"), Layout.FIRST_BED, 1)
	first_bed["paid"] = 0
	_put_piece(first_bed, {})


static func welcome_count(species: Species) -> int:
	return 3 if species.spacing < 2.0 else 2


## Gets the first bed ready for a group that comes to a new garden: moist, with a few
## half-grown plants along one side. In winter they are asleep.
func welcome(species: Species, today := DayWeather.usual(1)) -> void:
	current_day = today.day
	for square: Vector2i in soil:
		soil[square]["moisture"] = WELCOME_MOISTURE
	for i in welcome_count(species):
		_put_plant(_next_id, {"species": species.id, "spot": Vector2(Layout.FIRST_BED.position) + Vector2(0.5 + i * maxf(species.spacing, 1.0), 0.5),
			"growth": species.days * 0.5, "care": 1.0, "nights": 1}.merged(NEW_PLANT))
		plants[_next_id]["asleep"] = sleeps_on(species, today.day, high_for(_next_id, today))
		_next_id += 1


# --- Looking things up -----------------------------------------------------------------

## Whether there is soil here to plant in.
func has_spot(spot: Vector2) -> bool:
	return spot.is_finite() and soil.has(square_of(spot))


static func square_of(spot: Vector2) -> Vector2i:
	return Vector2i(spot.floor())


## The bed a spot is in, or 0.
func bed_under(spot: Vector2) -> int:
	return layout.bed_at(square_of(spot))


## The nearest place in the same bed that is clear of its sides.
func inside_bed(spot: Vector2) -> Vector2:
	var bed := Rect2(layout.area_of(bed_under(spot))).grow(-BED_MARGIN)
	return spot.clamp(bed.position, bed.end)


## The id of the plant at a spot, or 0.
func plant_at(spot: Vector2) -> int:
	var found := 0
	var best := NEARBY
	for id: int in _by_bed.get(bed_under(spot), []):
		var gap: float = spot.distance_to(plants[id]["spot"])
		if gap < best:
			best = gap
			found = id
	return found


## The id of the nearest hole, or 0.
func hole_at(spot: Vector2, within := NEARBY) -> int:
	var found := 0
	for id in holes:
		if spot.distance_to(holes[id]) < within and bed_under(holes[id]) == bed_under(spot):
			within = spot.distance_to(holes[id])
			found = id
	return found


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


## Whether it was left unpicked for so long that it flowers.
func has_bolted(id: int) -> bool:
	var species := species_of(id)
	return species.bolts() and plants[id]["ripe_nights"] >= species.bolts_after and is_ready(id)


## Heat ages what is ripe twice as fast.
func ages_fast(id: int, today: DayWeather) -> bool:
	return high_for(id, today) > species_of(id).best_high + HEAT_BOLT_MARGIN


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
		"room": room_of(id),
	}


## How much of the room it wants a plant has, from LEAST_ROOM to 1. Close neighbors share
## light, water and food, more so as they grow.
func room_of(id: int) -> float:
	if stage_of(id) in [Stage.SEED, Stage.SPENT]:
		return 1.0
	var plant := plants[id]
	var room := 1.0 / (1.0 + _crowding(plant["spot"], species_of(id), id, plant["settled"]))
	if not plant["settled"]:
		room *= _bed_room(species_of(id), _bed_of[id])
	return clampf(room, LEAST_ROOM, 1.0)


## A big plant in a small bed has nowhere to send its roots.
func _bed_room(species: Species, bed: int) -> float:
	return minf(layout.area_of(bed).get_area() / (BED_SHARE * species.spacing * species.spacing), 1.0) if bed else 1.0


## How far neighbors reach into the space of a plant, all together. "when_grown" counts them
## at their full size.
func _crowding(spot: Vector2, species: Species, skipped := 0, is_settled := false, when_grown := false) -> float:
	var total := 0.0
	for id: int in _by_bed.get(bed_under(spot), []):
		if id == skipped or (is_settled and plants[id]["settled"]):
			continue
		var overlap := _overlap(spot, species, plants[id]["spot"], species_of(id))
		if overlap > 0.0:
			var stage := stage_of(id)
			total += overlap * (float(stage != Stage.SPENT) if when_grown else BULK[stage])
	return total


## How much closer than advised two plants are, as a part of the advised distance.
static func _overlap(spot: Vector2, species: Species, other_spot: Vector2, other: Species) -> float:
	return 1.0 - LEEWAY - spot.distance_to(other_spot) / distance_between(species, other)


## Different plants keep the average of what each likes.
static func distance_between(one: Species, other: Species) -> float:
	return (one.spacing + other.spacing) / 2.0


## The neighbor that crowds a plant the most, or would crowd one planted here, or 0.
func closest_neighbor(spot: Vector2, species: Species, skipped := 0) -> int:
	var found := 0
	var most := 0.0
	for id: int in _by_bed.get(bed_under(spot), []):
		if id == skipped or stage_of(id) == Stage.SPENT or (skipped and plants[skipped]["settled"] and plants[id]["settled"]):
			continue
		var overlap := _overlap(spot, species, plants[id]["spot"], species_of(id))
		if overlap > most:
			most = overlap
			found = id
	return found


## Whether a plant is short of room, or will be once it and its neighbors have grown.
func is_crowded(id: int) -> bool:
	var plant := plants[id]
	if stage_of(id) == Stage.SPENT:
		return false
	return 1.0 / (1.0 + _crowding(plant["spot"], species_of(id), id, plant["settled"], true)) < CRAMPED or room_of(id) < CRAMPED


## Whether something planted here would come to want more room.
func is_cramped(spot: Vector2, species: Species) -> bool:
	return _crowding(spot, species, 0, false, true) > 0.0 or _bed_room(species, bed_under(spot)) < 1.0


## The same for a new hole, which should also keep its distance from holes that are waiting.
func is_hole_cramped(spot: Vector2, species: Species) -> bool:
	return is_cramped(spot, species) or holes.values().any(func(hole: Vector2) -> bool:
		return hole != spot and bed_under(hole) == bed_under(spot) and _overlap(spot, species, hole, species) > 0.0)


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
	plant.merge({"picked": 0, "ripe_nights": 0, "waited": 0, "pruned": false, "pollinated": false, "well_set": false, "sweet": false, "chill": 0, "care": 0.0, "nights": 0}, true)
	plant["growth"] = 0.0 if species.is_bulb() else maxf(species.days - species.rest_days, species.sprout_days)


## A mystery plant shows what it is once it flowers. Returns whether it just did.
func reveal(id: int) -> bool:
	var plant := plants[id]
	if plant["mystery"] == "" or not Cross.has_opened(self, id):
		return false
	plant["variety"] = Cross.in_packet(plant["mystery"]).grow(randf())
	plant["mystery"] = ""
	return true


## The plant keeps its own looks and puts the surprise in its seeds, except for corn.
func accept_pollen(id: int, cross: Cross) -> void:
	if cross.by_wind:
		plants[id]["variety"] = cross.gives.keys()[0]
	else:
		plants[id]["crossed"] = cross.packet


## Whether nothing has been picked from this plant yet, in this year or an earlier one.
static func is_first_crop(plant: Dictionary) -> bool:
	return plant["picked"] == 0 and plant["cropped"] == 0


## The ids of the varieties in the beds, whether or not their seeds were saved before.
func growing_varieties() -> Array[String]:
	var found: Array[String] = []
	for plant in plants.values():
		if plant["variety"] != "" and not plant["variety"] in found:
			found.append(plant["variety"])
	return found


## The squares its roots reach.
func squares_under(id: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	found.assign(_roots[id].keys())
	return found


## The share of a plant's roots in each square: a circle as wide as the space it likes.
func _spread_roots(spot: Vector2, species: Species, bed: int) -> Dictionary:
	const RINGS := 2
	const AROUND := 8
	var shares := {}
	var points: Array[Vector2] = [spot]
	for ring in RINGS:
		for i in AROUND:
			points.append(spot + Vector2.from_angle(TAU * i / AROUND) * minf(species.spacing / 2.0, 1.5) * (ring + 1.0) / RINGS)
	var count := 0
	for point in points:
		if layout.bed_at(square_of(point)) == bed:
			shares[square_of(point)] = shares.get(square_of(point), 0.0) + 1.0
			count += 1
	for square: Vector2i in shares:
		shares[square] /= count
	return shares


## The kind of bed a plant grows in.
func bed_of(id: int) -> PieceKind:
	return layout.kind_of(layout.bed_at(square_of(plants[id]["spot"])))


## The cover over a plant, or null.
func cover_of(id: int) -> PieceKind:
	var cover := layout.piece_at(PieceKind.Layer.COVER, square_of(plants[id]["spot"]))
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
	var support := layout.piece_at(PieceKind.Layer.SUPPORT, square_of(plants[id]["spot"]))
	return not support or not layout.pieces[support]["kind"] in species.supports


func fears_wind(id: int, today: DayWeather) -> bool:
	var cover := cover_of(id)
	return today.kind in [DayWeather.Kind.WIND, DayWeather.Kind.STORM] and lacks_support(id) and not (cover and cover.is_heated())


func fears_hail(id: int, today: DayWeather) -> bool:
	var cover := cover_of(id)
	return (today.kind == DayWeather.Kind.HAIL and not stage_of(id) in [Stage.SEED, Stage.SPENT]
		and not (cover and cover.stops_hail))


## The moisture or nutrients that a plant's roots find.
func soil_under(id: int, measure: String) -> float:
	var total := 0.0
	for square: Vector2i in _roots[id]:
		total += soil[square][measure] * _roots[id][square]
	return total


## The squares a watering can wets: all around a plant's roots, and more with a better can.
func watered_squares(spot: Vector2) -> Array[Vector2i]:
	var found := _squares_near(Tool.CAN, spot)
	var id := plant_at(spot)
	for square in squares_under(id) if id else ([] as Array[Vector2i]):
		if not square in found:
			found.append(square)
	return found


## The squares that a pour or a scoop reaches, but never beyond one bed.
func _squares_near(tool: Tool, spot: Vector2) -> Array[Vector2i]:
	var found: Array[Vector2i] = [square_of(spot)]
	for square in Layout.squares_in(Rect2i(square_of(spot), Vector2i.ONE).grow(2)):
		if square != found[0] and layout.bed_at(square) == bed_under(spot) and spot.distance_to(Vector2(square) + Vector2.ONE * 0.5) <= reach_of(tool):
			found.append(square)
	return found


## How far around the middle a tool works, in squares, or 0 for one spot at a time.
func reach_of(tool: Tool) -> float:
	match tool:
		Tool.CAN, Tool.HOE:
			return SPREADS[_level(tool)]
		Tool.TROWEL, Tool.SHEARS, Tool.BASKET:
			return REACHES[_level(tool)]
	return 0.0


func _level(tool: Tool) -> int:
	return market.level_of(Upgrade.TOOLS[tool])


## The most holes the group's shovel can dig in one go.
func most_holes() -> int:
	return HOLES_AT_ONCE[_level(Tool.SHOVEL)]


## Where the shovel would dig: one hole, or a block of them spaced for a kind of seed. The
## block slides to fit in the bed, and leaves out holes that would crowd something.
func dig_spots(spot: Vector2, seed_id := "", count := 1) -> Array[Vector2]:
	var found: Array[Vector2] = []
	if not has_spot(spot) or layout.kind_of(bed_under(spot)).is_pond:
		return found
	spot = inside_bed(spot)
	var species := Species.packet(seed_id)
	var side := roundi(sqrt(clampi(count, 1, most_holes())))
	if species and side > 1:
		var room := Rect2(layout.area_of(bed_under(spot))).grow(-BED_MARGIN)
		var step := maxf(species.spacing, LEAST_GAP * 1.01)
		var across := mini(side, floori(room.size.x / step) + 1)
		var down := mini(side, floori(room.size.y / step) + 1)
		var block := Vector2(across - 1, down - 1) * step
		var corner := (spot - block / 2.0).clamp(room.position, room.end - block)
		for y in down:
			for x in across:
				var place := inside_bed(corner + Vector2(x, y) * step)
				if place.distance_to(spot) <= DIG_REACH and _is_free(place) and not is_hole_cramped(place, species):
					found.append(place)
	if found.is_empty() and _is_free(spot):
		found.append(spot)
	return found


## Whether there is room for the shovel between the plants and holes.
func _is_free(spot: Vector2) -> bool:
	return (not holes.values().any(func(hole: Vector2) -> bool: return spot.distance_to(hole) < LEAST_GAP)
		and not _by_bed.get(bed_under(spot), []).any(func(id: int) -> bool: return spot.distance_to(plants[id]["spot"]) < LEAST_GAP))


## The spots that the trowel would plant, nearest first. Pond plants need no hole.
func planting_spots(spot: Vector2) -> Array[Vector2]:
	var found: Array[Vector2] = []
	if not has_spot(spot):
		return found
	if layout.kind_of(bed_under(spot)).is_pond:
		if _is_free(inside_bed(spot)):
			found.append(inside_bed(spot))
		return found
	var first := hole_at(spot, LEAST_GAP * 1.2)
	if first:
		found.append(holes[first])
	for hole: Vector2 in holes.values():
		if not hole in found and spot.distance_to(hole) <= reach_of(Tool.TROWEL) and bed_under(hole) == bed_under(spot):
			found.append(hole)
	found.sort_custom(func(a: Vector2, b: Vector2) -> bool: return spot.distance_squared_to(a) < spot.distance_squared_to(b))
	return found


## Growth follows the scarcest need (Liebig's law of the minimum), and plants short of room
## get less of everything.
static func lowest(scores: Dictionary) -> float:
	var room: float = scores["room"]
	return minf(minf(scores["water"], scores["warmth"]), minf(scores["light"], scores["nutrients"])) * room


## Average care so far, from 0 to 1.
func quality_of(id: int) -> float:
	var plant := plants[id]
	var care: float = plant["care"] / plant["nights"] if plant["nights"] > 0 else 1.0
	var quality := care * (0.7 if stage_of(id) == Stage.PAST else 1.0) * (SPRAWLING if lacks_support(id) else 1.0)
	return minf(quality + (FROST_SWEETNESS if plant["sweet"] else 0.0), 1.0)


## How big its next picking is, in the unit of its species, or 0 for flowers and herbs. Age and
## frost change the taste but not the size.
func size_of(id: int) -> float:
	var species := species_of(id)
	if not species.has_size():
		return 0.0
	var plant := plants[id]
	var care: float = plant["care"] / plant["nights"] if plant["nights"] > 0 else 1.0
	return CropSize.at(species, CropSize.share_for(care * (SPRAWLING if lacks_support(id) else 1.0), plant["luck"]))


func size_tier(id: int) -> CropSize.Tier:
	return CropSize.tier_of(species_of(id), size_of(id))


## Whether good pollination has set one more fruit for the next picking.
func has_extra_fruit(id: int) -> bool:
	return plants[id]["pollinated"] and not species_of(id).pollination in Pollination.SIZE_ONLY


## What one picking gives.
func yield_of(id: int) -> int:
	var species := species_of(id)
	return species.amount + int(has_extra_fruit(id)) + (maxi(1, roundi(species.amount * PRUNED_SHARE)) if plants[id]["pruned"] else 0)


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
func hungry_squares(spot: Vector2) -> Array[Vector2i]:
	var id := plant_at(spot)
	var found: Array[Vector2i] = []
	if layout.kind_of(bed_under(spot)).is_pond or id and (species_of(id).nutrients <= 0.0 or stage_of(id) == Stage.SPENT):
		return found
	for square in squares_under(id) if id else _squares_near(Tool.HOE, spot):
		if soil[square]["nutrients"] < COMPOST_LIMIT:
			found.append(square)
	return found

# --- Using tools -----------------------------------------------------------------------

## What a tool would do here, for the prompt on screen and for the host's check:
## "can" (whether it works), "text", "tool" (a better tool, or -1), "advice" (what the better
## tool would do), "hold" (needs a steady press, because it cannot be undone) and "close" (a new
## hole here would leave too little room for these seeds).
## With "today" given, it only suggests watering plants that need it.
func offer(tool: Tool, spot: Vector2, seed_id := "", today: DayWeather = null, count := 1) -> Dictionary:
	if not has_spot(spot):
		return _refuse("")
	var id := plant_at(spot)
	match tool:
		Tool.SHOVEL:
			if id:
				if stage_of(id) == Stage.SPENT:
					return _allow("Dig in the %s" % species_of(id).title, true)
				var digging := _allow("Dig up the %s" % species_of(id).title, true)
				var better := _suggest(spot, id, today)
				digging["tool"] = better["tool"]
				digging["advice"] = better["text"]
				return digging
			if not hole_at(spot):
				var spots := dig_spots(spot, seed_id, count)
				if not spots.is_empty():
					return _offer_digging(spots, seed_id)
				if not layout.kind_of(bed_under(spot)).is_pond:
					return _refuse("No room for another hole here")
		Tool.HOE:
			if not id and hole_at(spot):
				return _allow("Fill in the hole" if _holes_to_fill(spot).size() == 1 else "Fill in the holes")
			if not hungry_squares(spot).is_empty():
				if market.compost > 0:
					return _allow("Feed with compost, %d left" % market.compost)
				if not id:
					return _refuse("No compost left.\n%s sells it, and old plants dug in make more" % Neighbor.with_trade(Neighbor.Trade.SEEDS).title)
		Tool.TROWEL:
			if not id:
				return _offer_planting(spot, seed_id)
		Tool.CAN:
			for wet_square in watered_squares(spot):
				if soil[wet_square]["moisture"] < FULL_MOISTURE:
					return _allow("Water")
			return _refuse("Well watered")
		Tool.SHEARS, Tool.BASKET:
			if id and is_ready(id) and species_of(id).harvest_tool == tool:
				return _allow("%s the %s" % [species_of(id).harvest_verb, _harvest_name(id)])
			if id and tool == Tool.SHEARS and wants_pruning(id):
				return _allow("Prune the %s" % species_of(id).title)
	return _suggest(spot, id, today)


func _offer_digging(spots: Array[Vector2], seed_id: String) -> Dictionary:
	var words := "Dig a hole" if spots.size() == 1 else "Dig %d holes" % spots.size()
	var species := Species.packet(seed_id)
	var is_close := species != null and spots.any(func(place: Vector2) -> bool: return is_hole_cramped(place, species))
	if is_close:
		var is_small := spots.all(func(place: Vector2) -> bool: return _crowd_warning(place, species).contains("bigger"))
		words += "\nA bigger bed would suit %s better" % species.starts_name() if is_small else "\nA little close for %s" % species.starts_name()
	return _allow(words).merged({"close": is_close}, true)


func _holes_to_fill(spot: Vector2) -> Array[int]:
	var found: Array[int] = [hole_at(spot)]
	for id in holes:
		if _level(Tool.HOE) > 0 and id != found[0] and bed_under(holes[id]) == bed_under(spot) and spot.distance_to(holes[id]) <= reach_of(Tool.HOE):
			found.append(id)
	return found


func _allow(text: String, hold := false) -> Dictionary:
	return {"can": true, "text": text, "tool": -1, "advice": "", "hold": hold, "close": false}


func _refuse(text: String, tool := -1) -> Dictionary:
	return {"can": false, "text": text, "tool": tool, "advice": text, "hold": false, "close": false}


func _harvest_name(id: int) -> String:
	var species := species_of(id)
	# "Cut the chard" reads better than "Cut the bunch of chard".
	if " of " in species.item and species.item != species.title:
		return species.plural.get_slice(" of ", 1)
	return species.item if species.amount == 1 else species.plural


## The tool that would help here, when the one in hand does not.
func _suggest(spot: Vector2, id: int, today: DayWeather) -> Dictionary:
	if not id:
		if hole_at(spot) or layout.kind_of(bed_under(spot)).is_pond:
			return _refuse("Plant something", Tool.TROWEL)
		return _refuse("Dig a hole", Tool.SHOVEL)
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
	if is_crowded(id):
		return _refuse("A little crowded")
	return _refuse("Growing nicely" if plants[id]["stress"] == 0 else "Getting better")


func _offer_planting(spot: Vector2, seed_id: String) -> Dictionary:
	var species := Species.packet(seed_id)
	if species == null:
		return _refuse("")
	# Settle the packet before asking anyone to dig a hole for it.
	if market.seeds.get(seed_id, 0) < 1:
		if market.has_seeds():
			return _refuse("Choose another packet")
		if Cross.in_packet(seed_id):
			return _refuse("No mystery seeds left.\nCross those two again for more")
		var variety := Variety.in_packet(seed_id)
		if variety and not variety.is_known(market):
			return _refuse("Name it to take %s from it" % variety.starts_noun(2) if variety.is_own else "Grow more %s to find one" % species.plural)
		return _refuse("Out of seeds. Visit %s at the market" % Neighbor.with_trade(Neighbor.Trade.SEEDS).title)
	var is_pond := layout.kind_of(bed_under(spot)).is_pond
	if species.is_pond_plant() and not is_pond:
		return _refuse("%s grows in a pond.\nPress {build} to build one" % species.label())
	if is_pond and not species.is_pond_plant():
		return _refuse("%s would not like living in a pond" % species.label())
	var spots := planting_spots(spot)
	if spots.is_empty():
		if is_pond:
			return _refuse("Not enough room here")
		# A basic trowel can be aimed between the holes of a freshly dug block.
		return _refuse("Aim at a hole or dig here" if hole_at(spot, 1.0) else "Dig a hole first", Tool.SHOVEL)
	var count := mini(spots.size(), market.seeds[seed_id])
	var verb := "Sow" if GardenWords.packet_unit(seed_id, 1) == "seed" else "Plant"
	var what := GardenWords.packet_name(seed_id) if count == 1 else "%d %s" % [count, GardenWords.packet_title(seed_id, count)]
	# A pond has no holes to aim for, so holding the button there keeps its distance too.
	var words := _crowd_warnings(spots, species, count)
	if words == "" and Pollination.wants_block(self, spots[0], species, count):
		words = "\nFour or more in a block fill more ears"
	return _allow("%s %s%s" % [verb, what, words]).merged({
		"close": is_pond and is_cramped(spots[0], species)}, true)


## The first warning about any of the places the trowel would plant, or "".
func _crowd_warnings(spots: Array[Vector2], species: Species, count: int) -> String:
	for spot in spots.slice(0, count):
		var warning := _crowd_warning(spot, species)
		if warning != "":
			return warning
	return ""


## A word before planting something where it will want more room, or "".
func _crowd_warning(spot: Vector2, species: Species) -> String:
	var neighbor := closest_neighbor(spot, species)
	if neighbor:
		return "\nClose to the %s, so both will grow slowly" % species_of(neighbor).title
	if _bed_room(species, bed_under(spot)) < 1.0:
		return "\nA bigger bed would suit it better"
	return "\nClose to another hole" if is_hole_cramped(spot, species) else ""


## Uses a tool and returns what changed, or an empty dictionary if it could not be used.
## "say" is a line for the gnome who did it.
func use(tool: Tool, spot: Vector2, seed_id := "", player := 1, count := 1) -> Dictionary:
	if not offer(tool, spot, seed_id, null, count)["can"]:
		return {}
	var id := plant_at(spot)
	match tool:
		Tool.SHOVEL:
			if id:
				return _dig_in(id)
			var dug := {"holes": {}}
			for place in dig_spots(spot, seed_id, count):
				_open_hole(place, dug)
			return dug
		Tool.HOE:
			if not id and hole_at(spot):
				var filled := {"holes": {}}
				for hole in _holes_to_fill(spot):
					holes.erase(hole)
					filled["holes"][hole] = null
				return filled
			return _feed(hungry_squares(spot))
		Tool.TROWEL:
			return _plant(spot, seed_id, player)
		Tool.CAN:
			var wetter := {}
			for wet_square in watered_squares(spot):
				soil[wet_square]["moisture"] = minf(soil[wet_square]["moisture"] + ONE_POUR, 1.0)
				wetter[wet_square] = soil[wet_square].duplicate()
			return {"soil": wetter}
		Tool.SHEARS, Tool.BASKET:
			return _harvest(tool, id, player) if is_ready(id) and species_of(id).harvest_tool == tool else _prune(id)
	return {}


func _open_hole(spot: Vector2, patch: Dictionary) -> void:
	if not patch.has("holes"):
		patch["holes"] = {}
	holes[_next_id] = spot
	patch["holes"][_next_id] = spot
	_next_id += 1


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
	return {"soil": changed, "market": market.to_dictionary(), "fed": true, "say": "A good meal for the soil."}


func _plant(spot: Vector2, seed_id: String, player: int) -> Dictionary:
	var species := Species.packet(seed_id)
	var patch := {"plants": {}, "holes": {}}
	for place in planting_spots(spot):
		if market.seeds[seed_id] < 1:
			break
		# A plant keeps the number of its hole. Ponds have none.
		var id := hole_at(place)
		if id:
			holes.erase(id)
			patch["holes"][id] = null
		else:
			id = _next_id
			_next_id += 1
		market.seeds[seed_id] -= 1
		_put_plant(id, {"species": species.id, "variety": seed_id.trim_prefix(Species.SAVED) if seed_id.begins_with(Species.SAVED) else "",
			"mystery": seed_id if seed_id.begins_with(Cross.MARK) else "",
			"spot": place, "by": player, "luck": randf()}.merged(NEW_PLANT))
		patch["plants"][id] = plants[id].duplicate()
	market.drop_empty()
	patch["market"] = market.to_dictionary()
	return patch


func _dig_in(id: int) -> Dictionary:
	var species := species_of(id)
	var changed := {}
	# Yearly plants can be moved, and dahlia tubers lifted for another year.
	var is_moved: bool = species.is_yearly and not plants[id]["ended"]
	var was_seed: bool = stage_of(id) == Stage.SEED or plants[id]["growth"] < JUST_PLANTED or is_moved or species.lifts
	var bulk: float = 0.0 if was_seed and not plants[id]["ended"] else plants[id]["growth"] / species.days
	for square in squares_under(id):
		soil[square]["nutrients"] = minf(soil[square]["nutrients"] + COMPOST * bulk * _pull(id, square), 1.0)
		changed[square] = soil[square].duplicate()
	var packet: String = plants[id]["mystery"] if plants[id]["mystery"] != "" else Cross.parent_of(plants[id])
	var spot: Vector2 = plants[id]["spot"]
	var is_pond := bed_of(id).is_pond
	_remove_plant(id)
	if bulk >= 0.5:
		market.compost += roundi(species.squares())
	if was_seed:
		market.seeds[packet] = market.seeds.get(packet, 0) + 1
	var variety := Variety.in_packet(packet)
	var seed_name := "%s %s" % [variety.title, variety.starts_noun(1)] if variety else species.starts_name(1)
	if packet.begins_with(Cross.MARK):
		seed_name = "mystery " + Cross.in_packet(packet).starts_noun(1)
	var words := "The %s goes back in your seed box." if was_seed else "The %s goes into the soil, and will feed the next one."
	var patch := {"soil": changed, "plants": {id: null}, "market": market.to_dictionary(), "say": words % (seed_name if was_seed else species.title)}
	if not is_pond:
		_open_hole(spot, patch)
	return patch


## How strongly a plant draws on a square, where 1 is a plant with that square to itself.
func _pull(id: int, square: Vector2i) -> float:
	return minf(species_of(id).squares() * _roots[id][square], 1.0)


## Picks the plant here, and with a better tool the ripe ones of its kind around it too.
func _harvest(tool: Tool, first: int, player: int) -> Dictionary:
	var species := species_of(first)
	var first_harvest := market.pickings == 0
	var picked: Array[int] = [first]
	for id: int in _by_bed[_bed_of[first]]:
		# Anyone who keeps a cabbage for its flowers can still pick the ones around it, and the
		# other way round. Two kinds in flower may be there to be crossed.
		if has_bolted(first) and plants[id]["variety"] != plants[first]["variety"]:
			continue
		if id != first and plants[id]["species"] == species.id and is_ready(id) and has_bolted(id) == has_bolted(first) and plants[id]["spot"].distance_to(plants[first]["spot"]) <= reach_of(tool):
			picked.append(id)
	var is_past := stage_of(first) == Stage.PAST
	var quality := 0.0
	var patch := {"soil": {}, "plants": {}}
	var total := 0
	var saved: Dictionary[String, int] = {}
	var has_unnamed := false
	var mysteries := 0
	var biggest := 0.0
	for id in picked:
		if plants[id]["variety"] != "" and is_first_crop(plants[id]):
			# A new flower is only kept once somebody likes it enough to name it.
			var kind := Variety.find(plants[id]["variety"])
			if kind.is_own and not kind.is_known(market):
				has_unnamed = true
			else:
				saved[kind.id] = saved.get(kind.id, 0) + 2
		if plants[id]["crossed"] != "":
			market.seeds[plants[id]["crossed"]] = market.seeds.get(plants[id]["crossed"], 0) + Cross.SEEDS
			mysteries += Cross.SEEDS
		total += yield_of(id)
		quality += quality_of(id) / picked.size()
		biggest = maxf(biggest, size_of(id))
		_pick(id, patch)
	var count := species.count_text(total)
	patch["say"] = "%s, %s." % [count, species.taste]
	if is_past:
		patch["say"] = "%s. %s" % [count, species.past]
	elif quality < 0.55:
		patch["say"] = "%s, plain but sound." % count
	for id in saved:
		var variety := Variety.find(id)
		market.seeds[variety.packet] = market.seeds.get(variety.packet, 0) + saved[id]
		patch["say"] += " Saved %d %s %s." % [saved[id], variety.title, variety.starts_noun(saved[id])]
	if has_unnamed:
		patch["say"] += " There is no other like it. Name the plant to keep it."
	if mysteries:
		patch["say"] += " Saved %d mystery seeds. Plant them to see what they are!" % mysteries
	if biggest > 0.0:
		var measured := market.measure(species, biggest)
		patch["say"] += "\n" + GardenWords.size_text(species, measured, total)
		if measured["is_record"]:
			patch["record"] = measured.merged({"by": player})
	if first_harvest and not market.has_companion("zen"):
		patch["say"] += "\n" + Market.ZEN_READY
	var stirring := market.pick_near_pebble(Place.here.id, picked.size())
	if stirring != "":
		patch["say"] += "\n" + stirring
	patch["market"] = market.to_dictionary()
	return patch


func _pick(id: int, patch: Dictionary) -> void:
	var species := species_of(id)
	var plant := plants[id]
	market.put_in_basket(species, yield_of(id), quality_of(id))
	plant["pollinated"] = false
	plant["well_set"] = false
	plant["crossed"] = ""
	plant["luck"] = randf()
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
	# Pulling up a root leaves a hole, ready to plant again. Its leaves stay behind.
	var square := square_of(plant["spot"])
	soil[square]["nutrients"] = minf(soil[square]["nutrients"] + LEAF_COMPOST, 1.0)
	_remove_plant(id)
	_open_hole(plant["spot"], patch)
	patch["soil"][square] = soil[square].duplicate()
	patch["plants"][id] = null


func _put_plant(id: int, plant: Dictionary) -> void:
	if plants.has(id):
		_remove_plant(id)
	var bed := bed_under(plant["spot"])
	plants[id] = plant
	_bed_of[id] = bed
	if not _by_bed.has(bed):
		_by_bed[bed] = []
	_by_bed[bed].append(id)
	_roots[id] = _spread_roots(plant["spot"], species_of(id), bed)


func _remove_plant(id: int) -> void:
	_by_bed[_bed_of[id]].erase(id)
	_bed_of.erase(id)
	_roots.erase(id)
	plants.erase(id)


# --- Gathering and crafting ------------------------------------------------------------

## What a tool would do to a resource node, in the same form as offer().
func offer_node(id: int, tool: Tool) -> Dictionary:
	if not wilds.standing.has(id):
		return _refuse("")
	var kind := RawMaterial.find(wilds.standing[id]["kind"])
	var is_drift: bool = wilds.standing[id].has("drift")
	var called := "driftwood" if is_drift else kind.node
	if tool == kind.tool:
		return _allow("%s the driftwood" % kind.verb if is_drift else kind.doing)
	return _refuse(called[0].to_upper() + called.substr(1), kind.tool)


## Takes one piece of material from a node. Returns what changed, or an empty dictionary.
func gather(id: int, tool: Tool, feet: Vector2, allowance := 0.0) -> Dictionary:
	if not offer_node(id, tool)["can"] or feet.distance_to(wilds.standing[id]["at"]) > WildNodes.REACH + allowance:
		return {}
	var node := wilds.standing[id]
	var kind: String = node["kind"]
	var is_first := not market.materials.has(kind)
	market.materials[kind] = market.materials.get(kind, 0) + 1
	node["left"] -= 1
	var is_done: bool = node["left"] <= 0
	if is_done:
		wilds.standing.erase(id)
	if kind == "pinecone":
		market.note_pinecones()
	return {"nodes": {id: null if is_done else node.duplicate()}, "market": market.to_dictionary(),
		"gathered": {"kind": kind, "at": node["at"], "tool": tool, "first": is_first}}


## Makes one decoration out of materials, ready to place.
func craft(kind_id: String) -> Dictionary:
	var kind := PieceKind.find(kind_id)
	if kind == null or kind.has_choice() or not market.make(kind):
		return {}
	return {"market": market.to_dictionary(), "crafted": kind_id}


# --- Building --------------------------------------------------------------------------

## The squares a new piece would take. A cage or stake settles around the plant it is for.
func building_area(kind: PieceKind, from: Vector2i, to: Vector2i) -> Rect2i:
	if kind.layer == PieceKind.Layer.SUPPORT and kind.placing == PieceKind.Placing.FIXED:
		var middle := Vector2(from) + Vector2.ONE * 0.5
		var best := SUPPORT_REACH
		for id: int in _by_bed.get(layout.bed_at(from), []):
			var square := square_of(plants[id]["spot"])
			var gap: float = 0.0 if square == from else middle.distance_to(plants[id]["spot"])
			if gap < best and kind.id in species_of(id).supports and not layout.piece_at(kind.layer, square):
				best = gap
				from = square
	var bed := rebuilt_bed(kind, from, to)
	return layout.area_of(bed) if bed else layout.area_for(kind, from, to)


## Where a cage or stake stands: around a plant in its square that it can hold, or in the middle.
func propped_spot(space: Rect2i, kind: PieceKind) -> Vector2:
	var middle := Vector2(space.position) + Vector2(space.size) / 2.0
	if space.size != Vector2i.ONE or kind.placing != PieceKind.Placing.FIXED:
		return middle
	var found := middle
	var best := INF
	for id: int in _by_bed.get(layout.bed_at(space.position), []):
		var spot: Vector2 = plants[id]["spot"]
		if square_of(spot) == space.position and kind.id in species_of(id).supports and spot.distance_to(middle) < best:
			best = spot.distance_to(middle)
			found = spot
	return found


## The bed that a click with another kind of bed would rebuild in place, or 0.
func rebuilt_bed(kind: PieceKind, from: Vector2i, to: Vector2i) -> int:
	var bed := layout.bed_at(from) if kind.is_bed() and from == to else 0
	return bed if bed and layout.kind_of(bed) != kind else 0


## Why the group cannot make this kind yet, or "".
func why_no_plan(kind: PieceKind) -> String:
	if kind.is_paint():
		return "Paint goes on something that stands here"
	if market.has_plan(kind.id):
		return ""
	if kind.id == "sanctuary":
		return "Take a close photo of a bug first"
	if kind.id == "moon_lamp":
		return "Find fireflies on all three paths after 8 pm"
	return "Earn this at the seasonal festival"


func why_not_build(kind: PieceKind, from: Vector2i, to: Vector2i, player := 1) -> String:
	var no_plan := why_no_plan(kind)
	if no_plan != "":
		return no_plan
	var bed := rebuilt_bed(kind, from, to)
	if bed:
		if not layout.belongs_to(bed, player):
			return "Only the host can change this bed"
		if kind.is_pond != layout.kind_of(bed).is_pond and not plants_in(bed).is_empty():
			return "Its plants would not like that.\nDig them up first"
	else:
		var reason := layout.why_not(kind, building_area(kind, from, to), 0, player)
		if reason != "":
			return reason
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
		return kind.cost_for(space.get_area())
	var cost := 0
	for square in layout.free_squares(kind, space, player):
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
## empty dictionary if it does not fit. What stands free goes in the middle of the square.
func build(kind_id: String, from: Vector2i, to: Vector2i, player := 1) -> Dictionary:
	var kind := PieceKind.find(kind_id)
	if kind == null or not Layout.LAWN.has_point(from) or not Layout.LAWN.has_point(to):
		return {}
	if kind.is_free():
		return decorate(kind_id, MapData.area_middle(Rect2i(from, Vector2i.ONE)), MapData.area_middle(Rect2i(to, Vector2i.ONE)), 0.0, false, player)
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
			_drop_holes(bed, patch)
		# Its plants stand at a new height.
		patch["plants"] = {}
		for id in plants_in(bed):
			patch["plants"][id] = plants[id].duplicate()
		return patch
	if kind.placing in [PieceKind.Placing.EACH, PieceKind.Placing.LINE]:
		for square in layout.free_squares(kind, space, player):
			var old := layout.piece_at(kind.layer, square)
			if old:
				layout.drop(old)
				patch["pieces"][old] = null
			_put_piece(_new_piece(kind, Rect2i(square, Vector2i.ONE), player), patch)
	else:
		_put_piece(_new_piece(kind, space, player), patch)
	if kind.group == "water":
		patch["soil"].merge(sprinkle(), true)
	return patch


## What of a planned decoration, or row of fence, has room where it would stand.
func with_room(planned: Array[Dictionary]) -> Array[Dictionary]:
	var map := Place.here.map()
	var fitting := planned.filter(func(piece: Dictionary) -> bool: return DecorSpots.why_not(self, piece, map, market) == "")
	# Coins cannot make up for panels that nobody has crafted.
	var kind := PieceKind.find(planned[0]["kind"])
	return fitting.slice(0, market.crafted.get(kind.id, 0)) if kind.is_craft_only() else fitting


## Why none of what is planned can be put down, or "" when at least some of it can. "fitting" is
## the part of it with room.
func why_not_decorate(planned: Array[Dictionary], fitting := with_room(planned)) -> String:
	var kind := PieceKind.find(planned[0]["kind"])
	var no_plan := why_no_plan(kind)
	if no_plan != "":
		return no_plan
	if fitting.is_empty():
		var reason := DecorSpots.why_not(self, planned[0], Place.here.map(), market)
		return reason if reason != "" else "Craft this in your inventory first"
	var cost := decor_cost(kind, fitting.size())
	return "That costs %d coins, and you have %d" % [cost, market.coins] if cost > market.coins else ""


## Crafted ones go first, and coins pay for the rest.
func decor_cost(kind: PieceKind, count: int) -> int:
	return maxi(count - int(market.crafted.get(kind.id, 0)), 0) * kind.cost


## Puts a decoration or a wildlife home down at a point, or a fence from one point to another.
## In the cottage, points count from the middle of the floor.
func decorate(kind_id: String, from: Vector3, to: Vector3, turn: float, inside: bool, player := 1, paint := "") -> Dictionary:
	var kind := PieceKind.find(kind_id)
	if kind == null or not kind.is_free() or kind.has_choice() or not from.is_finite() or not to.is_finite() or not is_finite(turn):
		return {}
	var planned := DecorSpots.plan(kind, from, to, turn, inside, Place.here.map())
	var fitting := with_room(planned)
	if why_not_decorate(planned, fitting) != "":
		return {}
	var patch := {"pieces": {}}
	for piece in fitting:
		piece["by"] = player
		if kind.takes_paint and paint in market.paints:
			piece["paint"] = paint
		if market.crafted.has(kind.id):
			market.store(kind.id, -1)
			piece["made"] = true
		else:
			market.coins -= kind.cost
			piece["paid"] = kind.cost
		SetToys.unpack(self, piece)
		_put_piece(piece, patch)
	patch["market"] = market.to_dictionary()
	return patch


## The same piece somewhere else, before it is moved there.
func moved_decor(id: int, stand: Vector3, turn: float) -> Dictionary:
	var moved := layout.pieces[id].merged({"stand": stand, "turn": wrapf(turn, -PI, PI)}, true)
	if layout.kind_of(id).is_ceiling:
		moved["stand"] = DecorSpots.under_ceiling(stand)
	if layout.kind_of(id).is_building:
		moved["stand"] = DecorSpots.on_level(moved)
	return DecorSpots.hung(moved) if layout.kind_of(id).hangs else moved


func why_not_arrange(id: int, stand: Vector3, turn: float) -> String:
	var reason := DecorSpots.why_not(self, moved_decor(id, stand, turn), Place.here.map(), market, id)
	if reason != "" or not layout.kind_of(id).is_building:
		return reason
	var carried := moved_riders(id, stand, turn)
	var along: Array[int] = [id]
	along.append_array(carried.keys())
	for rider in carried:
		reason = DecorSpots.why_no_room(self, carried[rider], along)
		if reason != "":
			return reason
	return ""


## What stands on a piece or in it, where it would be after a move.
func moved_riders(id: int, stand: Vector3, turn: float) -> Dictionary[int, Dictionary]:
	var found: Dictionary[int, Dictionary] = {}
	var old := layout.pieces[id]
	var moved := moved_decor(id, stand, turn)
	var shift := BuildView.pose_of(moved) * BuildView.pose_of(old).affine_inverse()
	for rider in DecorSpots.riders(layout, id):
		var carried := layout.pieces[rider]
		var there: Vector3 = carried["stand"] + shift * DecorSpots.place_of(carried) - DecorSpots.place_of(carried)
		found[rider] = carried.merged({"stand": there, "turn": wrapf(carried["turn"] + moved["turn"] - old["turn"], -PI, PI)}, true)
	return found


## Moves and turns a piece that stands free, along with what stands on it. It stays indoors or
## outdoors.
func arrange(id: int, stand: Vector3, turn: float) -> Dictionary:
	if not layout.pieces.has(id) or not layout.kind_of(id).is_free() or not stand.is_finite() or not is_finite(turn):
		return {}
	if why_not_arrange(id, stand, turn) != "":
		return {}
	var moved := moved_decor(id, stand, turn)
	var patch := {"pieces": {}}
	var carried := moved_riders(id, stand, turn)
	for rider in carried:
		layout.put(rider, carried[rider])
		patch["pieces"][rider] = carried[rider].duplicate()
	layout.put(id, moved)
	patch["pieces"][id] = moved.duplicate()
	return patch


## The paint on a piece, or "" for the finish it came with.
func paint_on(id: int) -> String:
	return layout.pieces[id].get("paint", "")


## What would change if this got a new coat: the piece, or all of the fence it is part of. Friends
## leave what somebody else has put up alone.
func pieces_to_paint(paint: String, id: int, whole_fence: bool, player := 1) -> Array[int]:
	var found: Array[int] = []
	for one in DecorSpots.fence_of(self, id) if whole_fence else ([id] as Array[int]):
		if layout.pieces.has(one) and layout.kind_of(one).takes_paint and paint_on(one) != paint and layout.belongs_to(one, player):
			found.append(one)
	return found


## Why this cannot be painted, or "". Paint costs nothing once it is brewed, and "" is the finish a
## piece came with.
func why_not_paint(paint: String, id: int, whole_fence := false, player := 1) -> String:
	if not layout.pieces.has(id) or not layout.kind_of(id).takes_paint:
		return "This keeps its own colors"
	var kind := PieceKind.find(paint)
	if paint != "" and (kind == null or not kind.is_paint()):
		return "There is no such paint"
	if paint != "" and not paint in market.paints:
		return "Brew %s first" % kind.title
	if pieces_to_paint(paint, id, whole_fence, player).is_empty():
		if paint_on(id) != paint or not layout.belongs_to(id, player):
			return "Only the host can paint this"
		return "This has %s already" % kind.title if paint != "" else "This has its original finish"
	return ""


func paint(color: String, id: int, whole_fence := false, player := 1) -> Dictionary:
	if why_not_paint(color, id, whole_fence, player) != "":
		return {}
	var patch := {"pieces": {}, "painted": id}
	for one in pieces_to_paint(color, id, whole_fence, player):
		if color == "":
			layout.pieces[one].erase("paint")
		else:
			layout.pieces[one]["paint"] = color
		patch["pieces"][one] = layout.pieces[one].duplicate()
	return patch


## The wallpaper on a wall of the cottage, or what lies on its floor or hangs at a window, or "".
## All of these are in "walls", see Wallpaper.
func paper_on(wall: int) -> String:
	return walls[wall]["paper"] if walls.has(wall) else ""


## Which of the walls asked for would change, out of one or Wallpaper.EVERY_WALL. Friends leave
## what somebody else has hung alone.
func walls_to_paper(paper: String, wall: int, player := 1) -> Array[int]:
	var found: Array[int] = []
	var kind := Wallpaper.find(paper)
	for one in Wallpaper.places_for(kind.sort if kind else Wallpaper.sort_of(maxi(wall, 0))):
		if wall in [one, Wallpaper.EVERY_WALL] and paper_on(one) != paper and (player == 1 or not walls.has(one) or walls[one]["by"] == player):
			found.append(one)
	return found


## What changing these walls costs, with all that was paid for the old paper given back. Less
## than nothing when coins come back.
func paper_cost(paper: String, changing: Array[int]) -> int:
	var cost := 0
	for wall in changing:
		cost += (Wallpaper.find(paper).cost if paper != "" else 0) - (int(walls[wall]["paid"]) if walls.has(wall) else 0)
	return cost


## Why this paper cannot go up, or "". An empty "paper" takes down what hangs there.
func why_not_paper(paper: String, wall: int, player := 1) -> String:
	if paper != "" and Wallpaper.find(paper) == null:
		return "There is no such wallpaper"
	var changing := walls_to_paper(paper, wall, player)
	if changing.is_empty():
		var sort := Wallpaper.find(paper).sort if paper != "" else Wallpaper.sort_of(maxi(wall, 0))
		if wall >= 0 and wall < Wallpaper.PLACES and paper_on(wall) != paper:
			return "Only the host can change this %s" % {Wallpaper.PAPER: "wall", Wallpaper.FLOORING: "floor", Wallpaper.CURTAINS: "window"}[Wallpaper.sort_of(wall)]
		if paper != "":
			return ("%s is on the floor" if sort == Wallpaper.FLOORING else "%s hangs here") % Wallpaper.find(paper).title
		return {Wallpaper.PAPER: "There is no wallpaper here", Wallpaper.FLOORING: "These are the boards the cottage came with", Wallpaper.CURTAINS: "There are no curtains here"}[sort]
	var cost := paper_cost(paper, changing)
	return "That costs %d coins, and you have %d" % [cost, market.coins] if cost > market.coins else ""


func hang_paper(paper: String, wall: int, player := 1) -> Dictionary:
	if why_not_paper(paper, wall, player) != "":
		return {}
	var changing := walls_to_paper(paper, wall, player)
	market.coins -= paper_cost(paper, changing)
	var patch := {"walls": {}}
	for one in changing:
		walls.erase(one)
		if paper != "":
			walls[one] = {"paper": paper, "by": player, "paid": Wallpaper.find(paper).cost}
		patch["walls"][one] = walls[one].duplicate() if walls.has(one) else null
	patch["market"] = market.to_dictionary()
	return patch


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


func _holes_in(bed: int) -> Array[int]:
	var found: Array[int] = []
	for id in holes:
		if bed_under(holes[id]) == bed:
			found.append(id)
	return found


func _drop_holes(bed: int, patch: Dictionary) -> void:
	patch["holes"] = {}
	for id in _holes_in(bed):
		holes.erase(id)
		patch["holes"][id] = null


## Pond mud needs no digging and never dries.
func _flood(square: Vector2i) -> void:
	soil[square]["moisture"] = 1.0


## Why a piece cannot be taken back, or "" when it can.
func why_keep(id: int) -> String:
	if layout.pieces[id].has("honey"):
		return "Bottle the honey first, or move the hive instead"
	if not DecorSpots.riders(layout, id).is_empty():
		return "To take it back, move out what is inside first" if layout.kind_of(id).is_building else "To take it back, clear the top first"
	if layout.kind_of(id).is_heated():
		var bed := layout.bed_at(layout.pieces[id]["at"])
		for plant in plants_in(bed) if bed else ([] as Array[int]):
			if Climate.here().needs_glass(species_of(plant)) and stage_of(plant) != Stage.SPENT:
				return "The %s needs this to stay warm.\nMove the whole bed instead" % species_of(plant).title
	if not layout.kind_of(id).is_bed():
		return ""
	for plant in plants_in(id):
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
		SetToys.pack(self, layout.pieces[id])
	var patch := {"pieces": {id: null}, "soil": {}, "plants": {}, "market": market.to_dictionary()}
	if layout.kind_of(id).is_bed():
		_drop_holes(id, patch)
		for plant in plants_in(id):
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
	var size: Vector2i = layout.pieces[id]["size"]
	if kind.placing == PieceKind.Placing.FIXED and kind.needs_bed() and size == kind.size:
		return building_area(kind, corner, corner)
	size = Vector2i(size.y, size.x) if is_turned else size
	return Rect2i(corner.clamp(Vector2i.ZERO, (Layout.SQUARES - size).max(Vector2i.ZERO)), size)


func why_not_move(id: int, space: Rect2i) -> String:
	return layout.why_not(layout.kind_of(id), space, id)


## Moves a piece. A bed takes its soil, plants, supports and cover along.
func move_piece(id: int, corner: Vector2i, is_turned: bool) -> Dictionary:
	if not layout.pieces.has(id) or not Layout.LAWN.has_point(corner) or layout.kind_of(id).is_free():
		return {}
	var from := layout.area_of(id)
	var to := moved_area(id, corner, is_turned)
	if why_not_move(id, to) != "":
		return {}
	var patch := {"pieces": {}, "soil": {}, "plants": {}}
	var is_bed := layout.kind_of(id).is_bed()
	var fittings: Array[int] = []
	var growing: Array[int] = []
	var open: Array[int] = []
	if is_bed:
		open = _holes_in(id)
		fittings = layout.fittings_of(id)
		growing = plants_in(id)
	var moving: Dictionary[int, Dictionary] = {}
	moving[id] = {"at": to.position, "size": to.size}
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
		patch["holes"] = {}
		for hole in open:
			holes[hole] = _carried_spot(holes[hole], from, to, is_turned)
			patch["holes"][hole] = holes[hole]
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
		lifted[id] = plants[id].duplicate()
		lifted[id]["spot"] = _carried_spot(plants[id]["spot"], from, to, is_turned)
		_remove_plant(id)
	for id in lifted:
		_put_plant(id, lifted[id])
		patch["plants"][id] = lifted[id].duplicate()


## Where something of this size ends up inside a bed of the given size, once it is turned.
static func _carried(offset: Vector2i, size: Vector2i, bed_size: Vector2i, is_turned: bool) -> Vector2i:
	return Vector2i(bed_size.y - offset.y - size.y, offset.x) if is_turned else offset


static func _carried_spot(spot: Vector2, from: Rect2i, to: Rect2i, is_turned: bool) -> Vector2:
	var offset := spot - Vector2(from.position)
	if not is_turned:
		return Vector2(to.position) + offset
	# On the line between two squares, stay with the one it was in.
	if offset.y == floorf(offset.y):
		offset.y += 0.001
	return Vector2(to.position) + Vector2(from.size.y - offset.y, offset.x)


func plants_in(bed: int) -> Array[int]:
	var found: Array[int] = []
	found.assign(_by_bed.get(bed, []))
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
	var bees := insects_fly(today) and Pollination.has_bees(self)
	var pollen := Pollination.survey(self, today.day, bees)
	report["pollinated"] = {}
	report["well_set"] = {}
	report["varieties"] = {}
	report["revealed"] = {}
	report["crossed"] = {}
	var crossed := Cross.overnight(self, today.day, bees)
	var is_planted: Dictionary[Vector2i, bool] = {}
	for id in plants:
		var before := stage_of(id)
		var had_bolted := has_bolted(id)
		var was_small: bool = plants[id]["growth"] < JUST_PLANTED
		var species := species_of(id)
		var plant := plants[id]
		var score := lowest(needs(id, today))
		var squares := squares_under(id)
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
			plant["ripe_nights"] += 2 if ages_fast(id, today) else 1
		elif before != Stage.SPENT:
			advance(species, plant, score, today.day)
		for square in squares:
			if before not in [Stage.SEED, Stage.SPENT] and not is_idle:
				is_planted[square] = true
				soil[square]["nutrients"] = clampf(soil[square]["nutrients"] - species.nutrients * score * _pull(id, square), LEAST_NUTRIENTS, 1.0)
		_weather_plant(id, today, snow, report)
		_turn_season(id, tomorrow)
		var after := stage_of(id)
		if was_small and plant["growth"] >= JUST_PLANTED and plant["variety"] == "" and plant["mystery"] == "" and is_first_crop(plant) and after != Stage.SPENT:
			plant["variety"] = market.try_variety(species.id, id, square_of(plant["spot"]), growing_varieties())
			if plant["variety"] != "":
				_count(report["varieties"], plant["variety"])
		if reveal(id):
			_count(report["revealed"], plant["variety"])
		if crossed.has(id) and after != Stage.SPENT:
			accept_pollen(id, Cross.in_packet(crossed[id]))
			_count(report["crossed"], crossed[id])
		if pollen.has(id) and after in [Stage.FLOWERING, Stage.RIPE]:
			var had_extra := has_extra_fruit(id)
			# Crops that are picked again and again make the news only once.
			if Pollination.raise(plant, pollen[id]) and plant["picked"] == 0:
				if has_extra_fruit(id) and not had_extra:
					_count(report["pollinated"], species.id)
				if plant["well_set"]:
					_count(report["well_set"], species.id)
		if before == Stage.SEED and after != Stage.SEED:
			_count(report["sprouted"], species.id)
		if (after == Stage.FLOWERING and before == Stage.MATURE) or (has_bolted(id) and not had_bolted):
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
	market.new_day_with_friends()
	WinterEvening.pass_night(market.folk)
	report["mail"] = market.post.deliver(tomorrow, Place.here.id, market.nights, market)
	ForgottenStash.come_up(self, tomorrow, report)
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


## Whether brushing a plant's flowers now would do it good.
func can_brush(id: int, hour: float) -> bool:
	if not plants.has(id) or plants[id]["well_set"]:
		return false
	return Pollination.level_by_brush(self, id, hour) > Pollination.level_of(plants[id])


## The plants that brushing this one would help: itself, and others of its kind close by.
func brush_round(id: int, hour: float) -> Array[int]:
	var ids: Array[int] = []
	if not can_brush(id, hour):
		return ids
	ids.append(id)
	for other in plants:
		if other != id and plants[other]["species"] == plants[id]["species"] \
				and plants[other]["spot"].distance_to(plants[id]["spot"]) <= Pollination.BRUSH_AROUND and can_brush(other, hour):
			ids.append(other)
	return ids


## Carries pollen by hand between the flowers of a plant and its kin close by, and crosses it with the plant that the brush
## took pollen "from". Does nothing if that would not help, such as when a friend was just ahead.
func brush(id: int, hour: float, from := 0) -> Dictionary:
	var changed := {}
	var brushed := {"plant": id}
	var cross := Cross.possible(self, from, id)
	if cross and not cross.by_wind:
		accept_pollen(id, cross)
		changed[id] = plants[id].duplicate()
		brushed["crossed"] = true
	for each in brush_round(id, hour):
		Pollination.raise(plants[each], Pollination.level_by_brush(self, each, hour))
		changed[each] = plants[each].duplicate()
	# Taking pollen changes nothing yet, but friends see it done.
	if changed.is_empty() and Cross.partners(self, id).is_empty():
		return {}
	var patch := {"plants": changed, "brushed": brushed}
	if cross:
		patch["say"] = "Crossed with %s!\nIts next harvest will hold %d mystery seeds." % [("another " if cross.parents[0] == cross.parents[1] else "") + Cross.parent_title(cross.other_parent(Cross.parent_of(plants[id]))), Cross.SEEDS]
	return patch


func bottle_honey(id: int, feet: Vector2) -> Dictionary:
	var hive: Dictionary = layout.pieces.get(id, {})
	if hive.get("kind") != "beehive" or not hive.has("honey"):
		return {}
	var at := layout.place_of(id)
	if feet.distance_to(Vector2(at.x, at.z)) > HIVE_REACH:
		return {}
	var flavor: String = hive.honey
	hive.erase("honey")
	hive.erase("comb")
	market.jars[flavor] = market.jars.get(flavor, 0) + 1
	var is_first := not market.materials.has("beeswax")
	market.materials["beeswax"] = market.materials.get("beeswax", 0) + WAX_PER_JAR
	return {"market": market.to_dictionary(), "pieces": {id: hive.duplicate()}, "bottled": flavor, "first_wax": is_first}


## Session checks framing and line of sight against the live animal. The shared
## record survives even if the photographer removes their personal print.
func photograph(index: int, is_bird: bool, hour: float, distance: float) -> Dictionary:
	if not is_finite(distance) or distance <= 0.0 or distance > Market.WINGS.photo_range(is_bird):
		return {}
	if not (Market.WINGS.perching(hour) if is_bird else Market.WINGS.flying(hour)):
		return {}
	if not index in Market.WINGS.visitors(current_day, is_bird):
		return {}
	if is_bird:
		if market.birds & (1 << index):
			return {}
		market.birds |= 1 << index
		return {"market": market.to_dictionary(), "bird_seen": index}
	var patch := {}
	if not (market.butterflies & (1 << index)):
		var unlock := market.butterflies == 0
		market.butterflies |= 1 << index
		patch = {"market": market.to_dictionary(), "butterfly": index, "sanctuary": unlock}
	# An outing can feature a species already in the journal.
	if Place.here.id == Place.HOME and outing.day == current_day and outing.active("wings"):
		if index == Market.WINGS.species(outing.variant, current_day):
			patch.merge(outing.portrait())
	return patch


## One of the animals that wander, see fauna.gd. It counts once a day.
func photograph_wild(id: String, hour: float, distance: float, is_stormy := false) -> Dictionary:
	if not is_finite(distance) or distance <= 0.0 or distance > Fauna.photo_range(id) or not (Fauna.is_out(id, hour) or Fauna.is_called(id, Place.here.id, current_day, market)):
		return {}
	if not id in Fauna.today(Place.here.id, current_day, market, is_stormy) or market.met_on.get(id, -1) == market.nights:
		return {}
	market.met_on[id] = market.nights
	market.finds[id] = market.finds.get(id, 0) + 1
	return {"market": market.to_dictionary(), "wild": id}


func photograph_visitor(habitat: String, distance: float) -> Dictionary:
	if not Market.VISITOR_NAMES.has(habitat) or market.portraits.has(habitat):
		return {}
	if not is_finite(distance) or distance <= 0.0 or distance > Market.WINGS.photo_range(habitat == "birdhouse"):
		return {}
	market.portraits[habitat] = true
	return {"market": market.to_dictionary(), "portrait": habitat}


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
			if layout.pieces[id]["kind"] != habitat or layout.pieces[id].get("inside", false):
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
		if stage == Stage.FLOWERING or (stage == Stage.RIPE and species_of(id).picture == "flower") or has_bolted(id):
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

func to_dictionary() -> Dictionary:
	return {"pieces": layout.pieces.duplicate(true), "next_piece": layout.next_id,
		"walls": walls.duplicate(true),
		"first_days": first_days.snapshot(),
		"outing": outing.snapshot(),
		"project": project.snapshot(),
		"wilds": wilds.to_dictionary(),
		"fished_on": fished_on,
		"resting": _resting.duplicate(), "soil": soil.duplicate(true), "holes": holes.duplicate(), "plants": plants.duplicate(true), "market": market.to_dictionary(), "next_id": _next_id, "rained": rained, "today": current_day, "festival_stops": festival_stops}


## Rebuilds a garden from saved or received data, or returns null if it does not add up.
static func from_dictionary(raw: Dictionary) -> Garden:
	if not raw.get("plants") is Dictionary or not raw.get("next_id") is int:
		return null
	if raw.get("soil") is Array:
		raw = _from_one_bed(raw)
	if not raw.get("soil") is Dictionary or not raw.get("pieces") is Dictionary or not raw.get("next_piece") is int:
		return null
	raw = DecorSpots.settle(raw)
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
	# Beds first, because supports and covers stand on them. What stands free comes last, so an
	# older save never loses a bed to a decoration that is wider than its square.
	for round in 3:
		for id: Variant in raw["pieces"]:
			var piece: Variant = raw["pieces"][id]
			if piece is Dictionary and not DecorSpots.is_free(piece):
				piece = piece.merged(Layout.NEW_PIECE)
			if not id is int or not Layout.is_piece(piece):
				return null
			var kind := PieceKind.find(piece["kind"])
			if round != (0 if kind.is_bed() else (2 if kind.is_free() else 1)):
				continue
			if not kind.is_free() and garden.layout.why_not(kind, Rect2i(piece["at"], piece["size"]), id) != "":
				return null
			piece = piece.duplicate()
			if piece.has("paint") and not (kind.takes_paint and piece["paint"] is String and PieceKind.coat_of(piece["paint"]).a > 0.0):
				piece.erase("paint")
			garden.layout.put(id, piece)
	for bed in garden.layout.beds():
		for square in Layout.squares_in(garden.layout.area_of(bed)):
			var ground: Variant = raw["soil"].get(square)
			if not ground is Dictionary or not _fits(ground.merged(NEW_SOIL), NEW_SOIL):
				return null
			garden.soil[square] = ground.merged(NEW_SOIL)
			garden.soil[square].erase("ground")
	for id: Variant in raw["plants"]:
		if not id is int or not raw["plants"][id] is Dictionary:
			return null
		var plant: Dictionary = OldPlots.settle(raw["plants"][id]).merged(NEW_PLANT)
		# Plants from before there were sizes get their luck now.
		if not raw["plants"][id].has("luck"):
			plant["luck"] = randf()
		# When every plant had one variety at most, saves only said whether it was that.
		if plant["variety"] is bool:
			plant["variety"] = plant["species"] if plant["variety"] else ""
		if not garden._can_hold(plant):
			return null
		garden._put_plant(id, plant)
	garden._next_id = raw["next_id"]
	var open: Variant = raw.get("holes", {})
	if not open is Dictionary:
		return null
	for id: Variant in open:
		if not id is int or not open[id] is Vector2 or not garden.has_spot(open[id]):
			return null
		garden.holes[id] = open[id]
	var resting: Variant = raw.get("resting", {})
	if resting is Dictionary:
		for square: Variant in resting:
			if square is Vector2i and resting[square] is float:
				garden._resting[square] = clampf(resting[square], 0.0, 1.0)
	garden.walls = Wallpaper.settle(raw.get("walls"))
	garden.current_day = raw["today"] if raw.get("today") is int else 1
	garden.first_days.restore(raw.get("first_days"), garden.current_day)
	garden.outing.restore(raw.get("outing"))
	garden.project.restore(raw.get("project"))
	garden.wilds.restore(raw.get("wilds"))
	if raw.get("fished_on") is int and raw.fished_on > 0 and raw.fished_on <= garden.current_day:
		garden.fished_on = raw.fished_on
	# Before there were other gardens, neighbors counted by the date.
	if GardenCalendar.festival_open(garden.current_day) and raw.get("festival_stops") is int:
		garden.festival_stops = clampi(raw.festival_stops, 0, GardenCalendar.ALL_STOPS)
	# Older saves did not count the nights.
	if not (raw.get("market") is Dictionary and raw["market"].has("nights")):
		garden.market.nights = garden.current_day
	garden.rained = raw["rained"] if raw.get("rained") is float else 0.0
	return garden


func _can_hold(plant: Dictionary) -> bool:
	if not _fits(plant, NEW_PLANT) or Species.find(plant["species"]) == null:
		return false
	if plant["variety"] != "" and (Variety.find(plant["variety"]) == null or Variety.find(plant["variety"]).species.id != plant["species"]):
		return false
	for key: String in ["mystery", "crossed"]:
		if plant[key] != "" and Cross.in_packet(plant[key]) == null:
			return false
	if plant["mystery"] != "" and (plant["variety"] != "" or Cross.in_packet(plant["mystery"]).species.id != plant["species"]):
		return false
	return has_spot(plant["spot"])


## Saves from before there was building had one bed, with squares and planting places counted
## from its corner, and plants that brought their own supports.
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
		moved[id]["slot"] += Layout.FIRST_BED.position * OldPlots.PLACES
		var species := Species.find(plant["species"])
		if species and not species.supports.is_empty():
			var square := square_of(OldPlots.spot_of(species.id, moved[id]["slot"]))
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
	if patch.has("fished_on"):
		fished_on = patch.fished_on
	if patch.has("companions"):
		market.restore_companions(patch.companions)
	if patch.has("outing"):
		outing.restore(patch.outing)
	if patch.has("project"):
		project.restore(patch.project)
	if patch.has("post"):
		market.post.restore(patch.post)
	if patch.has("folk"):
		market.folk.restore(patch.folk)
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
	for id: int in patch.get("holes", {}):
		if patch["holes"][id] == null:
			holes.erase(id)
		else:
			holes[id] = patch["holes"][id]
	for id: int in patch.get("plants", {}):
		if patch["plants"][id] != null:
			_put_plant(id, patch["plants"][id].duplicate())
	for id: int in patch.get("nodes", {}):
		if patch["nodes"][id] == null:
			wilds.standing.erase(id)
		else:
			wilds.standing[id] = patch["nodes"][id].duplicate()
	for wall: int in patch.get("walls", {}):
		if patch["walls"][wall] == null:
			walls.erase(wall)
		else:
			walls[wall] = patch["walls"][wall].duplicate()
	rained = patch.get("rained", rained)
	if patch.has("market"):
		market = Market.from_dictionary(patch["market"])
