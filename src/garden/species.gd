class_name Species
extends RefCounted
## What each kind of plant is like, read from data/plants.json. Adding a plant needs a new
## entry there and a shape in PlantShapes.

const DATA := preload("res://data/plants.json")
## Soil moisture at which growth stops, and at which it is as good as it gets.
const WATER_NEEDS := {"low": Vector2(0.0, 0.2), "medium": Vector2(0.05, 0.35), "high": Vector2(0.1, 0.5)}
## Degrees outside the best range at which growth stops.
const COOL_MARGIN := 16.0
const HEAT_MARGIN := 24.0

static var _all: Dictionary[String, Species] = {}

var id := ""
## The harvested thing, such as "pea pod".
var item := ""
var plural := ""
## The plant itself, such as "pea".
var title := ""
## Game days from planting to first harvest when every need is met.
var days := 1.0
var sprout_days := 1.0
## Game days between pickings, or 0 for a plant harvested once.
var regrow_days := 0.0
var picks := 1
var amount := 1
## Nights a ripe harvest stays at its best.
var keeps_days := 5
var seasons: Array = []
var best_low := 50.0
var best_high := 70.0
## Nights colder than this nip it.
var hardy_to := 32.0
var water := Vector2.ZERO
## Soil nutrients used by each good day's growth. Peas give some back.
var nutrients := 0.0
## Width of the space it needs, in planting slots.
var size := 1
var harvest_tool := Garden.Tool.BASKET
var harvest_verb := "Pick"
var has_flowers := false
## Ids of the pieces that can hold it up, best first. Empty for plants that stand alone.
var supports: Array = []
## Coins for one, grown with full care.
var price := 1
var packet_seeds := 1
var packet_price := 1
## How many crops of any kind have to be harvested before the seed seller stocks it.
var unlock_after := 0
var taste := ""
var past := ""
var color := Color.WHITE


static func all() -> Array[Species]:
	_load()
	return _all.values()


## Null when there is no such plant.
static func find(species_id: String) -> Species:
	_load()
	return _all.get(species_id)


static func _load() -> void:
	if not _all.is_empty():
		return
	for species_id: String in DATA.data:
		_all[species_id] = Species.new(species_id, DATA.data[species_id])


func _init(species_id: String, entry: Dictionary) -> void:
	id = species_id
	item = entry["name"]
	plural = entry["plural"]
	title = entry.get("plant_name", item)
	days = GardenCalendar.to_game_days(entry["real_days"])
	sprout_days = entry["sprout_days"]
	regrow_days = entry["regrow_days"]
	picks = int(entry["picks"])
	amount = int(entry["yield"])
	keeps_days = int(entry["keeps_days"])
	seasons = entry["seasons"]
	best_low = entry["best_f"][0]
	best_high = entry["best_f"][1]
	hardy_to = entry["hardy_f"]
	water = WATER_NEEDS[entry["water"]]
	nutrients = entry["nutrients"]
	size = int(entry["size"])
	harvest_tool = Garden.Tool.SHEARS if entry["harvest_tool"] == "shears" else Garden.Tool.BASKET
	harvest_verb = entry["harvest_verb"]
	has_flowers = entry["flowers"]
	supports = entry.get("supports", [])
	price = int(entry["price"])
	packet_seeds = int(entry["packet_seeds"])
	packet_price = int(entry["packet_price"])
	unlock_after = int(entry["unlock_after"])
	taste = entry["taste"]
	past = entry["past"]
	color = Color(entry["color"])


## Tender plants are harmed by any frost at all.
func is_tender() -> bool:
	return hardy_to >= DayWeather.FREEZING - 1.0


func water_score(moisture: float) -> float:
	return clampf(inverse_lerp(water.x, water.y, moisture), 0.0, 1.0)


func warmth_score(temperature: float) -> float:
	if temperature < best_low:
		return clampf(1.0 - (best_low - temperature) / COOL_MARGIN, 0.0, 1.0)
	return clampf(1.0 - (temperature - best_high) / HEAT_MARGIN, 0.0, 1.0)


func count_text(count: int) -> String:
	const WORDS: Array[String] = ["No", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten"]
	var number := WORDS[count] if count < WORDS.size() else str(count)
	return "%s %s" % [number, item if count == 1 else plural]
