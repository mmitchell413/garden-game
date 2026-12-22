class_name GardenWords
extends RefCounted
## What the game says about plants and soil: a kind neighbor, brief and never disappointed.

## Below this, soil will need water within a day or so.
const DRYING_MOISTURE := 0.5
## From this hour the night ahead matters more than the day.
const EVENING := 18.0
## Enough for a small bed.
const BUILD_TIP_COINS := 60
const TIRED_SOIL := "Tired soil. Peas, old plants dug in, or a rest will feed it."
const GROUND_NAMES: Array[String] = ["Rough ground", "Dug over", "Ready to plant"]


## The one most useful thing to know about a plant today.
static func plant_tip(garden: Garden, id: int, today: DayWeather, snow := 0.0) -> String:
	var species := garden.species_of(id)
	var stage := garden.stage_of(id)
	var scores := garden.needs(id, today)
	var plant := garden.plants[id]
	var fears_frost := garden.fears_frost(id, today, snow)
	if plant["ended"]:
		return "The hard frost ended its season. Dig it in to feed the soil."
	if stage == Garden.Stage.SPENT:
		return "Finished for the year. Dig it in to feed the soil."
	if stage in [Garden.Stage.RIPE, Garden.Stage.PAST] and fears_frost:
		return "Frost is coming tonight. Pick what is ready today."
	if stage == Garden.Stage.PAST:
		return species.past
	if stage == Garden.Stage.RIPE:
		return "Ready. Use the %s." % Garden.TOOL_NAMES[species.harvest_tool]
	if scores["warmth"] >= Garden.RESTING_WARMTH and scores["water"] < Garden.THIRSTY:
		if not garden.wants_water(id, today):
			return "Thirsty, but enough rain is on its way today."
		return "Thirsty: water today."
	if fears_frost and frost_cloth_saves(garden, id, today):
		return "Frost is coming tonight. Press B to cover the bed with frost cloth."
	if garden.fears_hard_frost(id, today, snow):
		return "A hard frost tonight will end its season. Real gardens do this too."
	if fears_frost:
		return "Frost is coming tonight, and may nip it."
	if garden.lacks_support(id):
		var support := PieceKind.find(species.supports[0]).with_article()
		if garden.fears_wind(id, today):
			return "Wind today may bend it. Press B to give it %s." % support
		return "Would love %s to climb. Press B to build one." % support
	if garden.is_soggy(id):
		return "Soggy from days of rain. Raised and metal beds drain better."
	var high := garden.high_for(id, today)
	if scores["warmth"] < 0.35:
		return "Too warm. Shade cloth would help, or cooler days." if high > species.best_high \
			else "Waiting for warmer days."
	if scores["nutrients"] < 0.6:
		return TIRED_SOIL
	if plant["stress"] > 0:
		return "On the mend."
	if scores["warmth"] < 0.75:
		return "A little cool, so growing slowly." if high < species.best_low \
			else "A little warm, so growing slowly."
	if garden.soil_under(id, "moisture") < DRYING_MOISTURE:
		return "Happy, and would enjoy a drink."
	return "Happy. Nothing needed today."


## Whether a frost cloth would keep this plant from harm tonight.
static func frost_cloth_saves(garden: Garden, id: int, today: DayWeather) -> bool:
	var gain := PieceKind.find("frost_cloth").night_gain
	return is_equal_approx(garden.low_for(id, today), today.low) and today.low + gain > garden.species_of(id).hardy_to


## Explains the marks that weather leaves on a plant.
static func mark_text(garden: Garden, id: int) -> String:
	var plant := garden.plants[id]
	if garden.stage_of(id) == Garden.Stage.SPENT:
		return ""
	if plant["frosted"] > 0:
		return "Nipped by frost, and recovering."
	if plant["bent"] > 0 and garden.lacks_support(id):
		return "Bent by the wind."
	return "Bruised by hail, and mending." if plant["bruised"] > 0 else ""


## The sky now and what is on its way, for the slip under the clock.
static func sky_text(today: DayWeather, hour: float) -> String:
	var text := today.name_text()
	if today.ends > today.starts:
		if hour < today.starts - DayWeather.RAMP:
			text = "%s from %s" % [text, clock_text(today.starts)]
		elif hour > today.ends + DayWeather.RAMP:
			text = "%s has passed" % text
	if hour >= EVENING:
		return "%s, %s%d°F tonight" % [text, "frost, " if today.has_frost() else "", roundi(today.low)]
	return "%s, %d°F%s" % [text, roundi(today.high), ", frost tonight" if today.has_frost() else ""]


static func clock_text(hour: float) -> String:
	var whole := roundi(hour)
	if whole == 12:
		return "noon"
	return "%d %s" % [whole % 12, "AM" if whole < 12 else "PM"]


## The day of the year when hard frost usually ends this plant.
static func usual_end(species: Species) -> int:
	const COLD_SPELL := 4.0
	for day in range(Weather.LAST_FROST + 1, GardenCalendar.DAYS_PER_YEAR + 1):
		if Climate.night_low(day) - COLD_SPELL < species.hardy_to - Garden.HARD_FROST_MARGIN:
			return day
	return GardenCalendar.DAYS_PER_YEAR


## Whether something planted today would usually be ready before the cold ends it.
static func is_too_late(species: Species, day: int) -> bool:
	var day_of_year := (day - 1) % GardenCalendar.DAYS_PER_YEAR + 1
	var nights := _nights_until(species, 0.0, 1.0, day, PieceKind.find("basic_bed"))
	return day_of_year > Weather.LAST_FROST and (nights < 0 or day_of_year + nights > usual_end(species))


static func is_too_early(species: Species, day: int) -> bool:
	return species.is_tender() and (day - 1) % GardenCalendar.DAYS_PER_YEAR + 1 < Weather.LAST_FROST


static func ready_text(garden: Garden, id: int, today: DayWeather) -> String:
	var species := garden.species_of(id)
	var stage := garden.stage_of(id)
	var title := _stage_name(garden, id)
	if stage >= Garden.Stage.RIPE:
		return title
	var nights := _nights_left(garden, id, today)
	if nights < 0:
		return "%s, waiting for its season" % title
	var day_of_year := (today.day - 1) % GardenCalendar.DAYS_PER_YEAR + 1
	if day_of_year > Weather.LAST_FROST and day_of_year + nights > usual_end(species):
		return "%s, but frost may come before it is ready" % title
	return "%s, ready in about %s" % [title, _days(nights)]


static func _stage_name(garden: Garden, id: int) -> String:
	var stage := garden.stage_of(id)
	if garden.plants[id]["ended"]:
		return "Finished by frost"
	if stage == Garden.Stage.FLOWERING and PlantShapes.look_of(garden, id)["fruit"] > 0.4:
		return "Setting fruit" if garden.species_of(id).harvest_tool == Garden.Tool.BASKET else "In bud"
	return Garden.STAGE_NAMES[stage]


## Looks ahead through the usual temperatures, assuming the plant is kept watered. Returns
## -1 if it will not be ready within half a year.
static func _nights_left(garden: Garden, id: int, today: DayWeather) -> int:
	return _nights_until(garden.species_of(id), garden.plants[id]["growth"], garden.needs(id, today)["nutrients"], today.day, garden.bed_of(id))


static func _nights_until(species: Species, growth: float, food: float, day: int, bed: PieceKind) -> int:
	for night in GardenCalendar.DAYS_PER_YEAR / 2:
		growth += minf(food, minf(Climate.light(day + night), species.warmth_score(bed.felt_high(Climate.daytime_high(day + night)))))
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
	elif is_too_late(species, day):
		fit = "Too late to be ready before the cold."
	elif is_too_early(species, day):
		fit = "Safest after Spring %d, when frosts end." % Weather.LAST_FROST
	if species.size > Garden.SLOTS_PER_SQUARE:
		fit += " Needs four squares."
	return "Plant in %s. Likes %d to %d°F.\n%s" % [months, species.best_low, species.best_high, fit]


## A few lines for the morning, good news first.
static func morning_notes(report: Dictionary, garden: Garden, today: DayWeather, snow := 0.0) -> Array[String]:
	var notes: Array[String] = []
	if not report["sprouted"].is_empty():
		notes.append("New sprouts: %s." % _list(report["sprouted"]))
	if not report["flowering"].is_empty():
		notes.append("First flowers: %s." % _list(report["flowering"]))
	if not report["ready"].is_empty():
		notes.append("Ready to pick: %s." % _list(report["ready"]))
	if report["sprinkled"] > 0:
		notes.append("The sprinklers have watered this morning.")
	if not report["bent"].is_empty():
		notes.append("The wind bent: %s. A support will set them straight." % _list(report["bent"]))
	if not report["bruised"].is_empty():
		notes.append("Hail bruised a few leaves: %s. They will mend." % _list(report["bruised"]))
	if not report["nipped"].is_empty():
		notes.append("Nipped by frost: %s. They will recover." % _list(report["nipped"]))
	if not report["ended"].is_empty():
		notes.append("A hard frost ended the season for: %s." % _list(report["ended"]))
	if report["rescued"]:
		notes.append("%s left a packet of radish seeds at your door." % Neighbor.with_trade(Neighbor.Trade.SEEDS).title)
	for species_id: String in report["in_stock"]:
		notes.append("%s has %s seeds in stock now." % [Neighbor.with_trade(Neighbor.Trade.SEEDS).title, Species.find(species_id).title])
	for neighbor_id: String in report["asking"]:
		notes.append("%s has a small favor to ask, at the market." % Neighbor.find(neighbor_id).title)
	if today.is_wet():
		if today.rainfall() >= DayWeather.RAINFALL[DayWeather.Kind.RAIN]:
			notes.append("%s today will water the beds for you." % today.name_text())
		else:
			notes.append("%s today will help with the watering." % today.name_text())
	if not report["thirsty"].is_empty():
		notes.append("Would like water: %s." % _list(report["thirsty"]))
	if not report["cold"].is_empty():
		notes.append("Waiting for warmer days: %s." % _list(report["cold"]))
	var at_risk := {}
	var is_cloth_enough := false
	var in_wind := {}
	var in_hail := false
	for id in garden.plants:
		if garden.fears_wind(id, today):
			in_wind[garden.plants[id]["species"]] = 1
		in_hail = in_hail or garden.fears_hail(id, today)
		if garden.fears_frost(id, today, snow):
			at_risk[garden.plants[id]["species"]] = 1
			is_cloth_enough = is_cloth_enough or frost_cloth_saves(garden, id, today)
	if not at_risk.is_empty():
		notes.append("Frost tonight. Pick anything ready from: %s." % _list(at_risk))
		if is_cloth_enough:
			notes.append("Frost cloth over a bed would keep them safe.")
	elif today.kind == DayWeather.Kind.HEAT and not garden.plants.is_empty():
		notes.append("A very hot day. Soil will dry fast.")
	elif in_hail:
		notes.append("Hail is due this afternoon. Netting would shelter a bed, and leaves mend by themselves.")
	if not in_wind.is_empty():
		notes.append("Windy today. Would like a support: %s." % _list(in_wind))
	return notes


## What the weather-watcher sees coming in the week ahead.
static func outlook(weather: Weather, day: int) -> String:
	for ahead in range(1, Market.FORECAST_DAYS + 1):
		var coming := weather.on(day + ahead)
		var when := "tomorrow" if ahead == 1 else "in %d days" % ahead
		match coming.kind:
			DayWeather.Kind.HAIL:
				return "I feel hail %s. Netting over a bed keeps leaves whole." % when
			DayWeather.Kind.STORM:
				return "A storm %s, I'd say. Tall plants will want something to lean on." % when
			DayWeather.Kind.HEAT:
				return "Great heat %s. Water well, and think about shade cloth." % when
			DayWeather.Kind.SNOW:
				return "Snow %s. I can smell it." % when
		if coming.has_frost() and not weather.on(day).has_frost():
			return "Frost comes back %s. Frost cloth would see most things through." % when
	return "Nothing but ordinary sky for a week. Enjoy it."


static func quality_word(quality: float) -> String:
	if quality >= 0.85:
		return "beautifully grown"
	if quality >= 0.55:
		return "well grown"
	return "small but sound"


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
	if square["rainy_days"] >= Garden.SOGGY_DAYS:
		return "Soggy after days of rain. It will drain when it stops."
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
static func next_step(garden: Garden, today: DayWeather) -> String:
	if garden.layout.beds().is_empty():
		return "Press B to build a garden bed."
	var is_first_bed_alone := garden.layout.pieces.size() == 1
	const BUILD_TIP := "Want more room? Press B to build beds and paths."
	var market := garden.market
	if not market.harvested.is_empty():
		if market.earned == 0:
			return "Take your basket to the market, along the path beyond the far gate." if not garden.stores.is_empty() \
				else "The market has opened, along the path beyond the far gate."
		if garden.plants.is_empty() and not market.seeds.values().any(func(left: int) -> bool: return left > 0):
			return "Out of seeds? %s sells them at the market." % Neighbor.with_trade(Neighbor.Trade.SEEDS).title
		return BUILD_TIP if is_first_bed_alone and market.coins >= BUILD_TIP_COINS else ""
	if garden.plants.is_empty():
		var grounds := garden.soil.values().map(func(square: Dictionary) -> int: return square["ground"])
		if grounds.has(Garden.Ground.TILLED):
			return "Plant a few seeds with the trowel."
		if grounds.has(Garden.Ground.DUG):
			return "Rake the dug soil smooth with the hoe."
		return "Your garden bed is through the gate. Try digging a little."
	for id in garden.plants:
		if garden.is_ready(id):
			return "Something is ready to pick."
	for id in garden.plants:
		var is_growing: bool = garden.stage_of(id) != Garden.Stage.SPENT and garden.needs(id, today)["warmth"] >= Garden.RESTING_WARMTH
		if is_growing and garden.soil_under(id, "moisture") + garden.rain_to_come(today) < DRYING_MOISTURE:
			return "Give your plants a drink with the watering can."
	if today.day >= 2 and market.coins == Market.START_COINS:
		return "While these grow, %s sells seeds at the market, along the path beyond the far gate." % Neighbor.with_trade(Neighbor.Trade.SEEDS).title
	return "Plants grow overnight. Sleep at the cottage door whenever you like."
