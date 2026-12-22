class_name GardenWords
extends RefCounted
## What the game says about plants and soil: a kind neighbor, brief and never disappointed.

## Below this, soil will need water within a day or so.
const DRYING_MOISTURE := 0.5
const TIRED_SOIL := "Tired soil. Peas, old plants dug in, or a rest will feed it."
const GROUND_NAMES: Array[String] = ["Rough ground", "Dug over", "Ready to plant"]


## The one most useful thing to know about a plant today.
static func plant_tip(garden: Garden, id: int, day: int) -> String:
	var species := garden.species_of(id)
	var stage := garden.stage_of(id)
	var scores := garden.needs(id, day)
	if stage == Garden.Stage.SPENT:
		return "Finished for the year. Dig it in to feed the soil."
	if stage == Garden.Stage.PAST:
		return species.past
	if stage == Garden.Stage.RIPE:
		return "Ready. Use the %s." % Garden.TOOL_NAMES[species.harvest_tool]
	if scores["warmth"] >= Garden.RESTING_WARMTH and scores["water"] < Garden.THIRSTY:
		return "Thirsty: water today."
	if scores["warmth"] < 0.35:
		return "Too warm. It will pick up when it cools." if Climate.daytime_high(day) > species.best_high \
			else "Waiting for warmer days."
	if scores["nutrients"] < 0.6:
		return TIRED_SOIL
	if garden.plants[id]["stress"] > 0:
		return "On the mend."
	if scores["warmth"] < 0.75:
		return "A little cool, so growing slowly." if Climate.daytime_high(day) < species.best_low \
			else "A little warm, so growing slowly."
	if garden.soil_under(id, "moisture") < DRYING_MOISTURE:
		return "Happy, and would enjoy a drink."
	return "Happy. Nothing needed today."


static func ready_text(garden: Garden, id: int, day: int) -> String:
	var species := garden.species_of(id)
	var stage := garden.stage_of(id)
	var title := _stage_name(garden, id)
	if stage >= Garden.Stage.RIPE:
		return title
	var nights := _nights_left(garden, id, day)
	return "%s, waiting for its season" % title if nights < 0 else "%s, ready in about %s" % [title, _days(nights)]


static func _stage_name(garden: Garden, id: int) -> String:
	var stage := garden.stage_of(id)
	if stage == Garden.Stage.FLOWERING and PlantShapes.look_of(garden, id)["fruit"] > 0.4:
		return "Setting fruit" if garden.species_of(id).harvest_tool == Garden.Tool.BASKET else "In bud"
	return Garden.STAGE_NAMES[stage]


## Looks ahead through the usual temperatures, assuming the plant is kept watered. Returns
## -1 if it will not be ready within half a year.
static func _nights_left(garden: Garden, id: int, day: int) -> int:
	var species := garden.species_of(id)
	var growth: float = garden.plants[id]["growth"]
	var food: float = garden.needs(id, day)["nutrients"]
	for night in GardenCalendar.DAYS_PER_YEAR / 2:
		growth += minf(food, minf(Climate.light(day + night), species.warmth_score(Climate.daytime_high(day + night))))
		if growth > species.days - 0.001:
			return night + 1
	return -1


static func score_word(score: float) -> String:
	if score >= 0.75:
		return "Good"
	return "Fair" if score >= Garden.BAD_NIGHT else "Low"


static func seed_note(species: Species, day: int) -> String:
	var high := Climate.daytime_high(day)
	var months := " and ".join(species.seasons)
	var season := GardenCalendar.SEASON_NAMES[GardenCalendar.season_of(day)].to_lower()
	var fit := "Good to plant now."
	if species.warmth_score(high) < 0.35:
		fit = "Too cool to grow yet." if high < species.best_low else "Too hot for it now."
	elif species.warmth_score(high) < 0.75:
		fit = "Slow to grow just now."
	if not season in species.seasons:
		fit = "Best kept for %s." % species.seasons[0]
	if species.size > Garden.SLOTS_PER_SQUARE:
		fit += " Needs four squares."
	return "Plant in %s. Likes %d to %d°F.\n%s" % [months, species.best_low, species.best_high, fit]


## A few lines for the morning, good news first.
static func morning_notes(report: Dictionary) -> Array[String]:
	var notes: Array[String] = []
	if not report["sprouted"].is_empty():
		notes.append("New sprouts: %s." % _list(report["sprouted"]))
	if not report["flowering"].is_empty():
		notes.append("First flowers: %s." % _list(report["flowering"]))
	if not report["ready"].is_empty():
		notes.append("Ready to pick: %s." % _list(report["ready"]))
	if not report["thirsty"].is_empty():
		notes.append("Would like water: %s." % _list(report["thirsty"]))
	if not report["cold"].is_empty():
		notes.append("Waiting for warmer days: %s." % _list(report["cold"]))
	return notes


static func _list(tally: Dictionary) -> String:
	var names: Array[String] = []
	for species_id: String in tally:
		names.append(Species.find(species_id).title)
	return ", ".join(names)


static func _days(count: int) -> String:
	return "1 day" if count == 1 else "%d days" % count


static func moisture_word(moisture: float) -> String:
	if moisture >= 0.5:
		return "Moist"
	return "Drying" if moisture >= 0.2 else "Dry"


static func soil_tip(square: Dictionary) -> String:
	match square["ground"]:
		Garden.Ground.ROUGH:
			return "Dig it over with the shovel."
		Garden.Ground.DUG:
			return "Rake it smooth with the hoe."
	if square["nutrients"] < Garden.FULL_NUTRIENTS:
		return TIRED_SOIL
	if square["moisture"] < 0.2:
		return "Seeds will want water here."
	return "Ready for seeds."


static func stores_text(garden: Garden) -> String:
	if garden.stores.is_empty():
		return "Empty for now. Ripe crops land here."
	var parts: Array[String] = []
	for species_id in garden.stores:
		var species := Species.find(species_id)
		var count: int = garden.stores[species_id][0]
		parts.append("%d %s" % [count, species.item if count == 1 else species.plural])
	return ", ".join(parts)


## One gentle pointer at a time, until the first harvest.
static func next_step(garden: Garden) -> String:
	if not garden.stores.is_empty():
		return ""
	if garden.plants.is_empty():
		var grounds := garden.soil.map(func(square: Dictionary) -> int: return square["ground"])
		if grounds.has(Garden.Ground.TILLED):
			return "Plant a few seeds with the trowel."
		if grounds.has(Garden.Ground.DUG):
			return "Rake the dug soil smooth with the hoe."
		return "Your garden bed is through the gate. Try digging a little."
	for id in garden.plants:
		if garden.is_ready(id):
			return "Something is ready to pick."
	for id in garden.plants:
		if garden.soil_under(id, "moisture") < DRYING_MOISTURE:
			return "Give your plants a drink with the watering can."
	return "Plants grow overnight. Sleep at the cottage door whenever you like."
