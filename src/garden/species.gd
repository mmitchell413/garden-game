class_name Species
extends RefCounted
## What each kind of plant is like, read from data/plants.json. Adding a plant needs a new
## entry there and a shape in PlantShapes.

## Saved packets share the parent crop's growing rules and market price.
const SAVED := "saved:"
const DATA := preload("res://data/plants.json")
## Soil moisture at which growth stops, and at which it is as good as it gets.
const WATER_NEEDS := {"low": Vector2(0.0, 0.2), "medium": Vector2(0.05, 0.35), "high": Vector2(0.1, 0.5), "pond": Vector2(0.5, 0.9)}
## Degrees outside the best range at which growth stops.
const COOL_MARGIN := 16.0
const HEAT_MARGIN := 24.0
## Longest time from first flower or bud to harvest.
const LONGEST_BLOOM := 10.0
## A night colder than this counts towards the winter chill that some plants need.
const CHILL_BELOW := 45.0
## How much light keeps each kind happy, and the most that shade plants can bear.
const LIGHT_NEEDS := {"full": 1.0, "part": 0.7, "shade": 0.4}
const HARSH_LIGHT := 0.92
const HARSH_SCORE := 0.6
## Squares for a plant that likes one inch.
const SPACING_SCALE := 0.357
const TIERS: Array[String] = ["common", "rare", "exotic"]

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
## The advised distance between two of its kind in a real garden, and what that comes to in
## squares here. Big plants stand closer than life, or a few trees would fill the lawn.
var spacing_inches := 6
var spacing := 1.0
var harvest_tool := Garden.Tool.BASKET
var harvest_verb := "Pick"
var has_flowers := false
## Nights after it is ripe until it flowers, like a cabbage that nobody cut, or 0 if it never
## does. In life most of these wait for a winter first.
var bolts_after := 0
## What helps its flowers set fruit, one of the KINDS in pollination.gd. Empty when nothing would.
var pollination := ""
## Ids of the pieces that can hold it up, best first. Empty for plants that stand alone.
var supports: Array = []
## Coins for one, grown with full care.
var price := 1
var packet_seeds := 1
var packet_price := 1
## How many crops of any kind have to be harvested before the seed seller stocks it.
var unlock_after := 0
## How many different kinds, or different rare kinds, have to be harvested first.
var unlock_kinds := 0
var unlock_rare := 0
var tier := "common"
## True for names that take no "a", such as spinach.
var is_mass := false
## What is planted: a seed, bulb, sapling and so on.
var start := "seed"
## "full", "part" or "shade".
var sun := "full"
## Stays in the ground and crops again each year.
var is_yearly := false
## The seasons it can ripen in, or empty for any.
var crops: Array = []
## Days of growth from one yearly crop to the next.
var rest_days := 28.0
## For bulbs, the season they wake in after dying back to the ground. Empty for the rest.
var wakes := ""
## Cold nights needed before it can bloom or bulb up.
var chill_nights := 0
## Sleeps through winter, which counts towards its growing time.
var winters := false
var is_evergreen := false
var is_woody := false
## "shoots" and "pinch" while young, or "winter" while asleep. Empty when it needs none.
var prune := ""
## Frost makes it sweeter.
var sweetens := false
## Digging it up gives back something to plant, even after frost has ended it.
var lifts := false
## Too tender and slow to live outdoors here all year.
var wants_glass := false
## A true and friendly fact for the journal.
var note := ""
## The simple picture that stands for it: root, leaf, pod, fruit or flower.
var picture := "leaf"
## A key of WATER_NEEDS.
var water_level := "medium"
## From a small one to a giant, for fruits and vegetables. Flowers and herbs have none.
var smallest := 0.0
var biggest := 0.0
## "in" across or along, or "lb".
var size_unit := ""
## The one thing that is measured, such as "blueberry" from a handful of them.
var size_of := ""
var taste := ""
var past := ""
var color := Color.WHITE


static func all() -> Array[Species]:
	_load()
	return _all.values()


## The fruits and vegetables that are measured when picked.
static func measured() -> Array[Species]:
	return all().filter(func(species: Species) -> bool: return species.has_size())


## Null when there is no such plant.
static func packet(id: String) -> Species:
	if id.begins_with(Cross.MARK):
		var cross := Cross.in_packet(id)
		return cross.species if cross else null
	if not id.begins_with(SAVED):
		return find(id)
	var variety := Variety.in_packet(id)
	return variety.species if variety else null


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
	water_level = entry["water"]
	water = WATER_NEEDS[water_level]
	nutrients = entry["nutrients"]
	spacing_inches = int(entry["spacing_in"])
	spacing = SPACING_SCALE * sqrt(spacing_inches)
	harvest_tool = Garden.Tool.SHEARS if entry["harvest_tool"] == "shears" else Garden.Tool.BASKET
	harvest_verb = entry["harvest_verb"]
	has_flowers = entry["flowers"]
	bolts_after = int(entry.get("bolts_after", 0))
	pollination = entry.get("pollination", "")
	supports = entry.get("supports", [])
	price = int(entry["price"])
	packet_seeds = int(entry["packet_seeds"])
	packet_price = int(entry["packet_price"])
	unlock_after = int(entry.get("unlock_after", 0))
	unlock_kinds = int(entry.get("unlock_kinds", 0))
	unlock_rare = int(entry.get("unlock_rare", 0))
	tier = entry["tier"]
	is_mass = entry.get("is_mass", false)
	start = entry["start"]
	sun = entry["sun"]
	is_yearly = entry.get("is_yearly", false)
	crops = entry.get("crops", [])
	rest_days = entry.get("rest_days", rest_days)
	wakes = entry.get("wakes", "")
	chill_nights = int(entry.get("chill_nights", 0))
	winters = entry.get("winters", false)
	is_evergreen = entry.get("is_evergreen", false)
	is_woody = entry.get("is_woody", false)
	prune = entry.get("prune", "")
	lifts = entry.get("lifts", false)
	sweetens = entry.get("sweetens", false)
	wants_glass = entry.get("wants_glass", false)
	note = entry["note"]
	picture = entry["picture"]
	if entry.has("size_range"):
		smallest = entry["size_range"][0]
		biggest = entry["size_range"][1]
		size_unit = entry["size_unit"]
	size_of = entry.get("size_of", item)
	taste = entry["taste"]
	past = entry["past"]
	color = Color(entry["color"])


## Whether it is a fruit or vegetable that is measured when picked. See crop_size.gd.
func has_size() -> bool:
	return biggest > 0.0


func bolts() -> bool:
	return bolts_after > 0


func is_bulb() -> bool:
	return wakes != ""


func is_pond_plant() -> bool:
	return water == WATER_NEEDS["pond"]


func bloom_days() -> float:
	return minf(LONGEST_BLOOM, 0.28 * (days - sprout_days))


## How far it can grow while it waits for winter chill or for its season.
func waiting_growth() -> float:
	if is_bulb():
		return maxf(sprout_days - 0.01, 0.0)
	return days - bloom_days() if is_yearly or not crops.is_empty() else days * 0.5


## For the start of a line.
func label() -> String:
	return capitalized(title)


static func capitalized(text: String) -> String:
	return text[0].to_upper() + text.substr(1)


## How many squares of soil it lives on. Small plants count as one.
func squares() -> float:
	return clampf(spacing * spacing, 1.0, 9.0)


## Such as "8 in" or "4 ft".
func spacing_text() -> String:
	return "%d in" % spacing_inches if spacing_inches < 48 else "%s ft" % String.num(spacing_inches / 12.0, 1).trim_suffix(".0")


## Such as "a tomato", "an onion" or "spinach".
func named() -> String:
	if is_mass:
		return title
	return "%s %s" % ["an" if title[0].to_lower() in "aeiou" else "a", title]


## Such as "8 radish seeds" or "1 fig sapling".
func starts_text(count: int) -> String:
	return "%d %s" % [count, starts_name(count)]


func starts_name(count := 2) -> String:
	return "%s %s" % [title, starts_noun(count)]


## Such as "seeds", "sapling" or "potatoes".
func starts_noun(count := 2) -> String:
	if count == 1:
		return start
	return start + ("es" if start.ends_with("sh") or start.ends_with("ch") or start.ends_with("to") else "s")


## How well this much light suits it, from 0 to 1.
func light_score(light: float) -> float:
	if sun == "shade" and light > HARSH_LIGHT:
		return HARSH_SCORE
	return clampf(light / LIGHT_NEEDS[sun], 0.0, 1.0)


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
