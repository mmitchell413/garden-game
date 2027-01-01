class_name GardenWords
extends RefCounted
## What the game says about plants and soil: a kind neighbor, brief and never disappointed.

## Below this, soil will need water within a day or so.
const DRYING_MOISTURE := 0.5
## From this hour the night ahead matters more than the day.
const EVENING := 18.0
## Enough for a small bed.
const BUILD_TIP_COINS := 60
const TIRED_SOIL := "Tired soil. Compost, peas or a rest will feed it."
## How far ahead to look for a harvest: slow plants take years.
const FORECAST_NIGHTS := 4 * GardenCalendar.DAYS_PER_YEAR
## A usual end this late means that winter does not stop it.
const NEVER := 1 << 20
const GOOD_NOW := "Good to plant now."
## How each kind of flower sets fruit, for the journal. See pollination.gd.
const WELL_POLLINATED := "Well pollinated. Expect one extra."
const POLLEN_FACTS := {
	"bees": "Bees give it an extra fruit. With two kinds of flower in bloom close by, fruit can grow bigger too.",
	"partner": "Bees give it an extra fruit. With another of its kind in bloom close by, fruit can grow bigger too.",
	"block": "A block of four gives an extra ear on each plant. Three rows of five can grow bigger ears too.",
	"helped": "Sets fruit by itself. Visits from bees can make it bigger.",
	"wind": "Sets fruit by itself. Pollen on the wind from another close by can make it bigger.",
	"hand": "Each flower opens for one morning, and nothing here visits it. Brush its flowers before noon for an extra pod.",
	"night": "Opens at dusk. Brush its flowers from 7 PM until 8 AM for an extra fruit. With another of its kind in bloom close by, fruit can grow bigger too.",
	"midge": "Tiny midges pollinate it in the wild. Brush its flowers here for bigger fruit.",
}


## Answers of _nights_until, by what was asked.
static var _forecasts := {}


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
	if garden.is_resting(id, today.day):
		return _resting_tip(garden, id)
	if stage in [Garden.Stage.RIPE, Garden.Stage.PAST] and fears_frost:
		if species.bolts() and frost_cloth_saves(garden, id, today):
			return "%s tonight. Pick it today, or press {build} to cover it with frost cloth." % _threat(today)
		return "%s tonight. Pick what is ready today." % _threat(today)
	if garden.has_bolted(id):
		return _flower_tip(garden, id, today)
	if stage == Garden.Stage.PAST:
		return species.past
	if stage == Garden.Stage.RIPE:
		var bonus := " Well pollinated, so there is one extra!" if garden.has_extra_fruit(id) else ""
		match garden.size_tier(id):
			CropSize.Tier.SILVER:
				bonus += " This one looks big."
			CropSize.Tier.GOLD:
				bonus += " What a giant!"
		if species.bolts():
			bonus += " Left alone, it flowers in about %s." % _days(_nights_to_age(garden, id, today, species.bolts_after))
		return "Ready. Use the %s.%s" % [Garden.TOOL_NAMES[species.harvest_tool], bonus]
	if scores["warmth"] >= Garden.RESTING_WARMTH and scores["water"] < Garden.THIRSTY:
		if not garden.wants_water(id, today):
			return "Thirsty, but enough rain is on its way today."
		return "Thirsty: water today."
	if fears_frost and frost_cloth_saves(garden, id, today):
		return "%s tonight. Press {build} to cover the bed with frost cloth." % _threat(today)
	if Climate.here().needs_glass(species) and fears_frost:
		return "Tonight will be too cold for it. Press {build} to put a heated glasshouse over the bed."
	if garden.fears_hard_frost(id, today, snow):
		return "A hard frost tonight will end its season. Real gardens do this too."
	if fears_frost:
		return "%s tonight, and may nip it." % _threat(today)
	if garden.lacks_support(id):
		var support := PieceKind.find(species.supports[0]).with_article()
		if garden.fears_wind(id, today):
			return "Wind today may bend it. Press {build} to give it %s." % support
		return "Would love %s to climb. Press {build} to build one." % support
	if garden.is_soggy(id):
		return "Soggy from days of rain. Raised and metal beds drain better."
	if garden.wants_pruning(id):
		return {
			"shoots": "Snip its side shoots with the shears for more fruit.",
			"pinch": "Pinch out its tip with the shears for more stems.",
		}[species.prune]
	var high := garden.high_for(id, today)
	if scores["warmth"] < 0.35:
		return "Too warm. Shade cloth would help, or cooler days." if high > species.best_high \
			else "Waiting for warmer days." if not Climate.here().needs_glass(species) \
			else "Too cool for it outdoors. A heated glasshouse would suit it."
	if garden.light_for(id, today) > Species.HARSH_LIGHT and species.sun == "shade":
		return "The sun is strong for it here. Shade cloth would help."
	if garden.is_crowded(id):
		return room_tip(garden, id)
	if scores["nutrients"] < 0.6:
		return TIRED_SOIL
	if plant["stress"] > 0:
		return "On the mend."
	if scores["warmth"] < 0.75:
		return "A little cool, so growing slowly." if high < species.best_low \
			else "A little warm, so growing slowly."
	var waiting := _waiting_text(garden, id, today.day)
	if waiting != "":
		return waiting
	if garden.soil_under(id, "moisture") < DRYING_MOISTURE:
		return "Happy, and would enjoy a drink."
	return "Happy. Nothing needed today."


## For a cabbage or an onion that flowers because nobody picked it.
static func _flower_tip(garden: Garden, id: int, today: DayWeather) -> String:
	var cover := garden.cover_of(id)
	var bees := "Bees love its flowers." if cover == null else "In flower, but bees can't reach it under the %s." % cover.title
	if garden.stage_of(id) == Garden.Stage.PAST:
		return bees + " It is past its best, and sells for less."
	return "%s Still at its best for about %s." % [bees, _days(_nights_to_age(garden, id, today, garden.species_of(id).keeps_days + 1))]


## How many nights a ripe plant takes to reach this age, if the weather stays like today's.
static func _nights_to_age(garden: Garden, id: int, today: DayWeather, age: int) -> int:
	return ceili((age - garden.plants[id]["ripe_nights"]) / (2.0 if garden.ages_fast(id, today) else 1.0))


## Who is standing too close, and what would help.
static func room_tip(garden: Garden, id: int) -> String:
	var species := garden.species_of(id)
	var neighbor := garden.closest_neighbor(garden.plants[id]["spot"], species, id)
	if not neighbor:
		return "Its roots have filled this small bed. A bigger one would suit it."
	var other := garden.species_of(neighbor)
	var who := "another %s" % other.title if other == species else "the %s" % other.title
	if garden.room_of(id) >= Garden.CRAMPED:
		return "Close to %s. It will be crowded when they grow, unless one moves." % who
	return "Crowded by %s, so growing slowly. Dig one up to give the other room." % who


## Plants from hot countries suffer on nights well above freezing.
static func _threat(today: DayWeather) -> String:
	return "Frost is coming" if today.has_frost() else "A cold night is coming"


static func _resting_tip(garden: Garden, id: int) -> String:
	var species := garden.species_of(id)
	if not garden.plants[id]["asleep"]:
		return "Resting underground until %s. Nothing needed." % species.wakes
	if garden.wants_pruning(id):
		return "Asleep for winter: the time to prune it with the shears."
	return "Asleep for winter. It will wake in spring."


## Why a plant that has grown enough is not flowering yet, or "".
static func _waiting_text(garden: Garden, id: int, day: int) -> String:
	var species := garden.species_of(id)
	var plant := garden.plants[id]
	if plant["growth"] < species.waiting_growth() - 0.001 or plant["growth"] > species.waiting_growth() + 0.001:
		return ""
	if plant["chill"] < species.chill_nights:
		var cover := garden.cover_of(id)
		if cover and cover.is_heated():
			return "It needs a cold winter first, and it is always warm in here."
		return "Content, and needs %d more cold nights before it blooms." % (species.chill_nights - plant["chill"])
	if species.is_yearly and plant["cropped"] >= GardenCalendar.year_of(day):
		return "Its crop is done for this year. More will come next year."
	if not species.crops.is_empty() and not GardenCalendar.season_name(day) in species.crops:
		return "Content. Its season is %s." % " and ".join(species.crops)
	return ""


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


## How the flowers of a crop are doing, and what would help, or "" when there is nothing to say.
static func pollen_text(garden: Garden, id: int, today: DayWeather, hour := 12.0) -> String:
	const POLLEN := Garden.Pollination
	if garden.stage_of(id) != Garden.Stage.FLOWERING or garden.is_resting(id, today.day):
		return ""
	var species := garden.species_of(id)
	var level := POLLEN.level_of(garden.plants[id])
	if level == POLLEN.Level.FULL:
		return "Well pollinated. Its fruit may grow bigger." if species.pollination in POLLEN.SIZE_ONLY \
			else "Fully pollinated. Expect one extra, and maybe a giant."
	var open := POLLEN.blooms(garden, today.day)
	var has_bees := POLLEN.has_bees(garden)
	var is_better := POLLEN.level_for(garden, id, open, has_bees and Garden.insects_fly(today)) > level
	var is_well := level == POLLEN.Level.WELL
	var can_brush := garden.can_brush(id, hour)
	match species.pollination:
		"block":
			if is_better:
				return "Standing in a good block. The wind does the rest tonight."
			return "Its pollen fell well. Three rows of five do even better." if is_well \
				else "Wind carries its pollen. In a block, it fills more ears."
		"wind":
			return "Another %s is close by. The wind does the rest tonight." % species.title if is_better \
				else "Another %s in bloom close by could mean bigger fruit." % species.title
		"bees", "partner", "helped":
			if is_better:
				return "Bees are out today, and will do even better." if is_well else "Bees are out, and will find it today."
			var cover := garden.cover_of(id)
			if not is_well:
				if cover:
					return "Bees can't reach it under the %s.%s" % [cover.title, " Brush its flowers." if can_brush else ""]
				if has_bees:
					return "Waiting for bees on a dry, calm day%s." % (", or brush it now" if can_brush else "")
				return "No bees yet. Brush its flowers, or build a bee hotel." if can_brush else "A bee hotel or beehive would bring it visitors."
			if species.pollination == "partner":
				return _partner_text(garden, id, open, can_brush)
			if cover:
				return WELL_POLLINATED
			if not has_bees:
				return "Well pollinated. Fruit can grow bigger with a bee hotel and two kinds of flower close by."
			match POLLEN.flowers_near(garden, id, open):
				0:
					return "Well pollinated. Two kinds of flower close by would help more."
				1:
					return "Well pollinated. One more kind of flower close by would help more."
			return "Well pollinated. Bees may do even better on a fine day."
		"hand", "night", "midge":
			if is_well:
				return _partner_text(garden, id, open, can_brush) if species.pollination == "night" else WELL_POLLINATED
			if not POLLEN.shows_flowers(garden, id):
				return "Its flowers are over. Expect the usual harvest."
			if species.pollination == "midge":
				return "Brush its flowers, and its fruit may grow bigger."
			if species.pollination == "hand":
				return "Open until noon today. Brush its flowers." if can_brush else "Closed for now. Its flowers open in the morning, until noon."
			if not can_brush:
				return "Opens at dusk. Brush its flowers after 7 PM."
			return "Open until 8 AM. Brush its flowers." if hour < POLLEN.FADED else "Open tonight. Brush its flowers."
	return ""


## For a well pollinated plant that does even better with another of its kind.
static func _partner_text(garden: Garden, id: int, open: Dictionary[int, bool], can_brush: bool) -> String:
	if can_brush:
		return "Well pollinated. Brush it again, and fruit may grow bigger."
	if Garden.Pollination.has_partner(garden, id, open, true):
		return WELL_POLLINATED
	return "Well pollinated. Fruit can grow bigger with another %s in bloom close by." % garden.species_of(id).title


## How much room a plant has, now and once everything has grown.
static func room_word(garden: Garden, id: int) -> String:
	var room := garden.room_of(id)
	if room >= Garden.CRAMPED:
		return "Tight soon" if garden.is_crowded(id) else "Plenty"
	return "Tight" if room >= 0.6 else "Crowded"


## Who is too close to a plant, for when its tip is about something else, or "".
static func crowd_text(garden: Garden, id: int) -> String:
	if not garden.is_crowded(id):
		return ""
	var neighbor := garden.closest_neighbor(garden.plants[id]["spot"], garden.species_of(id), id)
	return "Close to %s." % ("another %s" if garden.species_of(neighbor) == garden.species_of(id) else "the %s") % garden.species_of(neighbor).title if neighbor else "Short of room in this bed."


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
	# Where winters are mild, a cold night still comes for the tenderest soon after the first frost.
	var tender_end := Climate.here().first_frost + 8 if species.is_tender() and Climate.here().has_frost() else NEVER
	for day in range(Climate.here().last_frost + 1, GardenCalendar.DAYS_PER_YEAR + 1):
		if Climate.here().night_low(day) - Climate.COLD_SPELL < species.hardy_to - Garden.HARD_FROST_MARGIN:
			return mini(day, tender_end)
	return tender_end


## Whether something planted today would usually be ready before the cold ends it.
static func is_too_late(species: Species, day: int) -> bool:
	var day_of_year := (day - 1) % GardenCalendar.DAYS_PER_YEAR + 1
	var nights := _nights_until(species, Garden.NEW_PLANT, 1.0, 1.0, day, PieceKind.find("basic_bed"), null)
	# Plants that sleep through winter carry on in spring.
	return day_of_year > Climate.here().last_hard_frost and not species.winters and (nights < 0 or day_of_year + nights > usual_end(species))


static func is_too_early(species: Species, day: int) -> bool:
	return species.is_tender() and (day - 1) % GardenCalendar.DAYS_PER_YEAR + 1 < Climate.here().last_frost


static func ready_text(garden: Garden, id: int, today: DayWeather) -> String:
	var species := garden.species_of(id)
	var stage := garden.stage_of(id)
	var title := _stage_name(garden, id)
	if stage >= Garden.Stage.RIPE:
		return title
	if garden.is_resting(id, today.day):
		title = "Resting"
	var nights := _nights_left(garden, id, today)
	if nights < 0:
		return "%s, waiting for its season" % title
	var day_of_year := (today.day - 1) % GardenCalendar.DAYS_PER_YEAR + 1
	var cover := garden.cover_of(id)
	var is_heated := cover != null and cover.is_heated()
	if day_of_year > Climate.here().last_frost and not species.winters and day_of_year + nights > usual_end(species) and not is_heated:
		return "%s, but frost may come before it is ready" % title
	return "%s · About %s" % [title, _days(nights)]


static func _stage_name(garden: Garden, id: int) -> String:
	var stage := garden.stage_of(id)
	if garden.plants[id]["ended"]:
		return "Finished by frost"
	if garden.has_bolted(id):
		return Garden.STAGE_NAMES[Garden.Stage.FLOWERING]
	if stage == Garden.Stage.FLOWERING and not Garden.Pollination.shows_flowers(garden, id):
		return "Setting fruit" if garden.species_of(id).harvest_tool == Garden.Tool.BASKET or garden.species_of(id).pollination != "" else "In bud"
	return Garden.STAGE_NAMES[stage]


## Looks ahead through the usual temperatures, assuming the plant is kept watered. Returns
## -1 if it will not be ready within the forecast.
static func _nights_left(garden: Garden, id: int, today: DayWeather) -> int:
	var scores := garden.needs(id, today)
	return _nights_until(garden.species_of(id), garden.plants[id], scores["nutrients"], scores["room"], today.day, garden.bed_of(id), garden.cover_of(id))


static func _nights_until(species: Species, plant: Dictionary, food: float, room: float, day: int, bed: PieceKind, cover: PieceKind) -> int:
	# Cards ask for the same plant every frame, and years are long to count.
	var key := [Place.here.id, species.id, plant["growth"], plant["chill"], plant["cropped"], snappedf(food, 0.05), snappedf(room, 0.05), day, bed.id, cover.id if cover else ""]
	if _forecasts.has(key):
		return _forecasts[key]
	if _forecasts.size() > 500:
		_forecasts.clear()
	_forecasts[key] = _count_nights(species, plant.duplicate(), food, room, day, bed, cover)
	return _forecasts[key]


static func _count_nights(species: Species, plant: Dictionary, food: float, room: float, day: int, bed: PieceKind, cover: PieceKind) -> int:
	for night in range(day, day + FORECAST_NIGHTS):
		var high := bed.felt_high(Climate.here().daytime_high(night) - Climate.here().cooling)
		var light := Climate.here().light(night)
		var low := Climate.here().night_low(night)
		if cover:
			high = cover.felt_high(high)
			light *= cover.light
			low = cover.felt_low(low)
		plant["asleep"] = Garden.sleeps_on(species, night, high)
		if low < Species.CHILL_BELOW:
			plant["chill"] += 1
		Garden.advance(species, plant, minf(food, minf(species.light_score(light), species.warmth_score(high))) * room * Climate.here().clearness, night)
		if plant["growth"] > species.days - 0.001:
			return night - day + 1
	return -1


static func score_word(score: float) -> String:
	if score >= 0.75:
		return "Good"
	return "Fair" if score >= Garden.BAD_NIGHT else "Low"


static func seed_note(species: Species, day: int) -> String:
	var fit := planting_fit(species, day)
	fit += " Plant %s apart." % species.spacing_text()
	if Climate.here().needs_glass(species):
		return "Likes %d to %d°F.\n%s" % [species.best_low, species.best_high, fit]
	return "%s. Likes %d to %d°F.\n%s" % [planting_time(species), species.best_low, species.best_high, fit]


## The seasons it can be planted in here.
static func planting_time(species: Species) -> String:
	var here: Array = seasons_here(species)
	if Climate.here().has_frost() or here.is_empty():
		here = species.seasons
	return "Plant it any time here" if here.size() == GardenCalendar.SEASONS_PER_YEAR else "Plant in %s" % list_of(here)


## "spring", "spring and autumn" or "spring, autumn and winter".
static func list_of(names: Array) -> String:
	if names.size() < 2:
		return "".join(names)
	return "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]]


static func seasons_here(species: Species) -> Array[String]:
	var found: Array[String] = []
	for season in GardenCalendar.SEASONS_PER_YEAR:
		var middle := season * GardenCalendar.DAYS_PER_SEASON + GardenCalendar.DAYS_PER_SEASON / 2
		if fits_season(species, middle):
			found.append(GardenCalendar.season_name(middle))
	return found


## How a plant likes to live, for the journal.
static func facts(species: Species) -> String:
	const WATER := {"low": "a little water", "medium": "steady water", "high": "plenty of water", "pond": "a pond to live in"}
	const SUN := {"full": "full sun", "part": "part shade or sun", "shade": "shade"}
	var lines: Array[String] = []
	var when := "Grow it under heated glass" if Climate.here().needs_glass(species) else planting_time(species)
	lines.append("%s. Takes about %s%s." % [when, _long_time(roundi(species.days)), ", then %s every year" % ("blooms" if species.picture == "flower" else "crops") if species.is_yearly else ""])
	lines.append("Likes %d to %d°F, %s and %s." % [species.best_low, species.best_high, SUN[species.sun], WATER[species.water_level]])
	lines.append("Plant %s apart. Closer than that, it grows slowly and stays small." % species.spacing_text())
	var wants: Array[String] = []
	if not species.supports.is_empty():
		wants.append(PieceKind.find(species.supports[0]).with_article())
	if species.chill_nights > 0:
		wants.append("a cold winter")
	if not wants.is_empty():
		lines.append("Needs %s." % " and ".join(wants))
	if POLLEN_FACTS.has(species.pollination):
		lines.append(POLLEN_FACTS[species.pollination])
	if species.bolts():
		lines.append("Left unpicked, it flowers about %s after it is ready, and bees love that." % _days(species.bolts_after))
	if crossing_fact(species) != "":
		lines.append(crossing_fact(species))
	if species.wants_glass:
		var outdoors: Array[String] = []
		for place in Place.all():
			if not place.climate.needs_glass(species):
				outdoors.append(place.title)
		if not outdoors.is_empty():
			lines.append("Lives outdoors at %s." % " and ".join(outdoors))
	lines.append(species.note)
	return "\n".join(lines)


## What has to happen before the seed seller stocks a plant.
static func unlock_text(market: Market, species: Species) -> String:
	var needed := market.needed_for(species)
	var what: String = {"common": "crop", "rare": "kind", "exotic": "rare kind"}[species.tier]
	return "Pip will stock it after you %s %d more %s%s." % ["pick" if species.tier == "common" else "grow", needed, what, "" if needed == 1 else "s"]


## Whether to put it with the seeds for now: in season, and with time to ripen.
static func is_worth_planting(species: Species, day: int) -> bool:
	return fits_season(species, day) and not lacks_chill(species) and not is_too_tender(species) and not is_too_late(species, day) \
		and (best_warmth(species) >= 0.75 or species.is_bulb())


## Where there is never frost, anything can also be planted whenever it is warm enough for it.
static func fits_season(species: Species, day: int) -> bool:
	return GardenCalendar.season_name(day) in species.seasons or (not Climate.here().has_frost() and not species.is_bulb()
		and species.warmth_score(Climate.here().daytime_high(day)) >= 0.75)


## A plant that stays for years has to bear the last nights of autumn, before it sleeps.
static func is_too_tender(species: Species) -> bool:
	var last_of_autumn := 3 * GardenCalendar.DAYS_PER_SEASON
	return species.winters and Climate.here().night_low(last_of_autumn) - Climate.COLD_SPELL < species.hardy_to - Garden.HARD_FROST_MARGIN


## Whether no season here has the warmth it likes.
static func is_never_comfortable(species: Species) -> bool:
	return best_warmth(species) < 0.35


## How well the best season here suits it.
static func best_warmth(species: Species) -> float:
	var best := 0.0
	for season in GardenCalendar.SEASONS_PER_YEAR:
		best = maxf(best, species.warmth_score(Climate.here().daytime_high(season * GardenCalendar.DAYS_PER_SEASON + GardenCalendar.DAYS_PER_SEASON / 2)))
	return best


## Bulbs and some others only bloom or crop after a cold winter.
static func lacks_chill(species: Species) -> bool:
	return species.chill_nights > 0 and not Climate.here().has_chill()


static func is_good_to_plant(species: Species, day: int) -> bool:
	return planting_fit(species, day) == GOOD_NOW


## The short label on a packet and the full growing note should agree. A risk
## takes a packet out of Plant now, but never stops the gardener from using it.
class PlantingAdvice:
	var note: String
	var tag: String
	var ready: bool

	func _init(words: String, label := "", suitable := true) -> void:
		note = words
		tag = label
		ready = suitable


static func planting_fit(species: Species, day: int) -> String:
	return planting_advice(species, day).note


static func planting_advice(species: Species, day: int) -> PlantingAdvice:
	if Climate.here().needs_glass(species):
		var glass := "Grow it in a pond in a heated glasshouse." if species.is_pond_plant() else "Grow it in a heated glasshouse, any time."
		return PlantingAdvice.new(glass, "Glasshouse", false)
	if lacks_chill(species):
		return PlantingAdvice.new("Needs a cold winter, so it will not do well in this garden.", "Needs winter", false)
	if is_too_tender(species):
		return PlantingAdvice.new("Winters here are too cold for it.", "Too cold", false)
	if is_never_comfortable(species):
		var why := "hot" if Climate.here().daytime_high(day) > species.best_high else "cool"
		return PlantingAdvice.new("It is too %s here for it all year." % why, "Too " + why, false)
	var season := next_season(species, day)
	var in_season := season == GardenCalendar.season_name(day)
	if species.is_pond_plant():
		var pond := "Grow it in a pond%s." % ("" if in_season else ", from %s" % season)
		return PlantingAdvice.new(pond, "Pond" if in_season else "Wait for " + season, in_season)
	if not in_season:
		return PlantingAdvice.new("Best kept for %s." % season, "Wait for " + season, false)
	var high := Climate.here().daytime_high(day)
	if is_too_late(species, day):
		return PlantingAdvice.new("Too late to be ready before the cold.", "Too late", false)
	if is_too_early(species, day):
		return PlantingAdvice.new("Safest after Spring %d, when frosts end." % Climate.here().last_frost, "Frost risk", false)
	if species.is_bulb() or species.chill_nights > 0 or species.warmth_score(high) >= 0.75:
		return PlantingAdvice.new(GOOD_NOW)
	if best_warmth(species) < 0.75:
		return PlantingAdvice.new("Always a little %s for it here, so it stays slow." % ("hot" if high > species.best_high else "cool"), "Slow growth", false)
	if high > species.best_high:
		return PlantingAdvice.new("Fine to plant. It grows slowly in this heat, then picks up.")
	if species.warmth_score(high) < 0.35:
		return PlantingAdvice.new("Too cool to grow yet.", "Too cool", false)
	return PlantingAdvice.new("Fine to plant. A little slow until it warms up.")


## The season it can be planted in, now or soonest.
static func next_season(species: Species, day: int) -> String:
	for ahead in 4:
		var later := day + ahead * GardenCalendar.DAYS_PER_SEASON
		if fits_season(species, later):
			return GardenCalendar.season_name(later)
	return species.seasons[0]


## How the news of a flower that nobody has seen before begins.
const NEW_BLOOM := "A new %s has opened"


## The morning news of a special plant.
static func find_note(variety: Variety) -> String:
	return "A surprise in the %s! Pick %s to save its %s." % [variety.species.title, variety.title, variety.species.starts_noun(2)]


## The morning news of a mystery plant that has shown what it is.
static func reveal_note(variety: Variety) -> String:
	if variety.is_own:
		return "%s: %s Look at it to name it." % [NEW_BLOOM % variety.species.title, variety.marks]
	return "The mystery %s is %s! Pick it to save its %s." % [variety.species.title, variety.title, variety.species.starts_noun(2)]


## The morning news of a cross made by wind or bees.
static func cross_note(cross: Cross) -> String:
	if cross.by_wind:
		return "Blue pollen blew into the %s! Pick %s to save its %s." % [cross.species.title, Variety.find(cross.gives.keys()[0]).title, cross.species.starts_noun(2)]
	return "Bees crossed %s! The next harvest will hold mystery seeds." % cross.title


## What a crop can be crossed with, for the journal, or "".
static func crossing_fact(species: Species) -> String:
	var others: Array[String] = []
	for cross in Cross.of(species.id):
		var other := cross.other_parent(species.id)
		others.append("a special " + species.title if Variety.in_packet(other) else Cross.parent_title(other))
	if OwnBloom.can_cross(species):
		return "Cross any two %s to breed one of your own." % species.plural
	if others:
		return "Can be crossed with %s." % " or ".join(others)
	if Cross.all().any(func(cross: Cross) -> bool: return cross.species == species):
		return "Two special ones can be crossed."
	return ""


static func packet_name(packet: String) -> String:
	var variety := Variety.in_packet(packet)
	if variety:
		return variety.title
	return ("mystery " if Cross.in_packet(packet) else "") + Species.packet(packet).title


static func packet_unit(packet: String, count: int) -> String:
	var cross := Cross.in_packet(packet)
	if cross:
		return cross.starts_noun(count)
	var variety := Variety.in_packet(packet)
	return variety.starts_noun(count) if variety else Species.packet(packet).starts_noun(count)


## What a packet is called, such as "radish seeds", "Plum Pearl seeds" or "mystery snapdragon seeds".
static func packet_title(packet: String, count := 2) -> String:
	return "%s %s" % [packet_name(packet), packet_unit(packet, count)]


## What there is to say about crossing a plant, or "".
static func cross_text(garden: Garden, id: int) -> String:
	var plant := garden.plants[id]
	if plant["mystery"] != "":
		return "From %s. It shows what it is when it %s." % [Cross.in_packet(plant["mystery"]).title, "is ready" if garden.species_of(id).bolts() else "flowers"]
	var variety := Variety.find(plant["variety"])
	var unnamed := "One of a kind. Name it here or in the journal, under Yours. " if variety and variety.is_own and not variety.is_known(garden.market) else ""
	if plant["crossed"] != "":
		return unnamed + "Crossed with %s. Its next harvest holds %d mystery seeds." % [Cross.parent_title(Cross.in_packet(plant["crossed"]).other_parent(Cross.parent_of(plant))), Cross.SEEDS]
	var partners := Cross.partners(garden, id)
	if partners:
		return unnamed + "It can be crossed with the %s close by." % Cross.parent_title(Cross.parent_of(garden.plants[partners[0]]))
	for other in garden.plants:
		var cross := Cross.possible(garden, id, other)
		if cross and cross.by_wind and cross.is_wanted(garden):
			return "The wind may cross it with the %s close by." % Cross.parent_title(Cross.parent_of(garden.plants[other]))
	return unnamed.strip_edges()


## Whether this is the first visit, which lasts until the group leaves.
static func is_new(place: Place, garden: Garden) -> bool:
	return place.welcome != "" and not garden.market.left_on.has(place.id)


## What to know on coming to a garden.
static func arrival_notes(place: Place, garden: Garden, today: DayWeather) -> Array[String]:
	var notes: Array[String] = []
	if is_new(place, garden):
		var gift := Species.find(place.welcome)
		var is_asleep := garden.plants.values().any(func(plant: Dictionary) -> bool: return plant["asleep"])
		notes.append("The moles have dug you a bed and planted %s young %s plants%s. Your seeds, coins and tools came along." % [
			"three" if Garden.welcome_count(gift) == 3 else "two", gift.title, ", asleep until spring" if is_asleep else ""])
		if Market.GROUNDS.has(place):
			notes.append(place.land["arrival"])
	else:
		notes.append("Nothing has wilted or spoiled while you were away.")
		var ready := {}
		for id in garden.plants:
			if garden.is_ready(id):
				ready[garden.species_of(id).id] = ready.get(garden.species_of(id).id, 0) + 1
		for id in garden.growing_varieties():
			if Variety.find(id).is_own:
				if not Variety.find(id).is_known(garden.market):
					notes.push_front("A %s without a name is growing here. Name it to keep it." % Variety.find(id).species.title)
			elif not Variety.find(id).is_known(garden.market):
				notes.push_front("%s is growing here now! Pick it to save its %s." % [Variety.find(id).title, Variety.find(id).species.starts_noun(2)])
		if not ready.is_empty():
			notes.append("Ready to pick: %s." % _list(ready))
		if today.has_frost():
			notes.append("Expect frost tonight.")
	return notes


## Where a basket would be welcome, from Session.visits.
static func news_from_elsewhere(visits: Dictionary) -> Array[String]:
	var waiting := PackedStringArray()
	for place in Place.all():
		var ready: int = visits.get(place.id, {}).get("ready", 0)
		if ready:
			waiting.append("%d at %s" % [ready, place.title])
	var news: Array[String] = []
	if not waiting.is_empty():
		news.append("Ready to pick elsewhere: %s. They will wait for you." % ", ".join(waiting))
	return news


## A few lines for the morning, good news first.
static func morning_notes(report: Dictionary, garden: Garden, today: DayWeather, snow := 0.0) -> Array[String]:
	var notes: Array[String] = []
	if report.get("honey", 0) > 0:
		notes.append("Honey is ready! Look for a jar under the brass tap.")
	for id: String in report.get("varieties", {}):
		notes.append(find_note(Variety.find(id)))
	for id: String in report.get("revealed", {}):
		notes.append(reveal_note(Variety.find(id)))
	for species_id: String in report.get("forgotten", []):
		notes.append("Hazel forgot where she buried a seed: %s is coming up in a bed!" % Species.find(species_id).named())
	for species_id: String in report.get("dug_up", []):
		notes.append("Hazel found no room for a seed, so she put %s in your seed box." % Species.find(species_id).starts_text(1))
	for species_id: String in report.get("too_cold", []):
		notes.append("Hazel dug her seed up before the cold came, and put %s in your seed box." % Species.find(species_id).starts_text(1))
	for packet: String in report.get("crossed", {}):
		notes.append(cross_note(Cross.in_packet(packet)))
	for habitat: String in report.get("visitors", []):
		var who := "A %s found the %s" % [Market.VISITOR_NAMES[habitat].to_lower(), PieceKind.find(habitat).title]
		var gift := Species.find(Market.VISITOR_GIFTS[habitat])
		notes.append("%s! Pip sent %s." % [who, gift.starts_text(gift.packet_seeds)])
	var pollen: Array[String] = []
	if not report.get("pollinated", {}).is_empty():
		pollen.append("Well pollinated, so expect one extra: %s." % _list(report["pollinated"]))
	if not report.get("well_set", {}).is_empty():
		pollen.append("%s: %s." % ["Some may grow big" if pollen else "Well pollinated, so some may grow big", _list(report["well_set"])])
	if not pollen.is_empty():
		notes.append(" ".join(pollen))
	if not report["sprouted"].is_empty():
		if today.day == 2 and Place.here.id != Place.HOME and not garden.market.visits.has("bee_hotel"):
			notes.append("Try a bee hotel from Wildlife in the build menu. Pip has seeds for your first visitor.")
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
	var new_stock: Array[String] = []
	for species_id: String in report["in_stock"]:
		new_stock.append(Species.find(species_id).starts_name())
	if not new_stock.is_empty():
		notes.append("%s now has %s." % [Neighbor.with_trade(Neighbor.Trade.SEEDS).title, shorten(new_stock)])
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
		notes.append("%s tonight. It may harm: %s." % [_threat(today), _list(at_risk)])
		if is_cloth_enough:
			notes.append("Frost cloth over a bed would keep them safe. Pick anything that is ready.")
	elif today.kind == DayWeather.Kind.HEAT and not garden.plants.is_empty():
		notes.append("A very hot day. Soil will dry fast.")
	elif in_hail:
		notes.append("Hail is due this afternoon. Netting would shelter a bed, and leaves mend by themselves.")
	if not in_wind.is_empty():
		notes.append("Windy today. Would like a support: %s." % _list(in_wind))
	if GardenCalendar.festival_open(today.day) and garden.festival_stops != GardenCalendar.ALL_STOPS:
		notes.append("%s! Find the red flags near the %s." % [GardenCalendar.FESTIVALS[GardenCalendar.season_of(today.day)], garden.festival_clues()])
	var evening := FestivalEvening.invitation(garden.market.folk, today.day)
	if evening != "":
		notes.append(evening)
	notes.append_array(_fireside_notes(garden, today))
	if report.has("mail"):
		notes.append("A letter from %s is waiting by the cottage." % report.mail)
	return notes


## What a winter day has for you indoors.
static func _fireside_notes(garden: Garden, today: DayWeather) -> Array[String]:
	var notes: Array[String] = []
	var folk := garden.market.folk
	var has_hearth := garden.layout.pieces.values().any(func(piece: Dictionary) -> bool: return piece["kind"] == WinterEvening.HEARTH)
	if WinterEvening.is_winter(today.day):
		if today.kind == DayWeather.Kind.SNOW and has_hearth:
			notes.append("Snow all day. Hang the kettle on the hearth after 2 PM, and somebody may see your smoke.")
		elif not has_hearth and GardenCalendar.day_of_season(today.day) == 3:
			notes.append("Cold evenings ahead. Burdock says 12 stones and 4 pieces of wood make a fine hearth. Look in Craft.")
		if GardenCalendar.day_of_season(today.day) == 1:
			notes.append("The round window across from your bed gets the winter sun. Its ledge has room for three pots.")
	for i in folk.sill.size():
		if WinterEvening.is_ready(folk.sill[i]) and folk.sill[i]["grown"] == WinterEvening.NIGHTS[folk.sill[i]["what"]]:
			notes.append("The hyacinth on your windowsill has opened!" if i == 2 else "The %s on your windowsill %s ready to snip." % [folk.sill[i]["what"], "are" if folk.sill[i]["what"] == "chives" else "is"])
	if folk.sill.any(func(pot: Dictionary) -> bool: return not pot.is_empty() and not WinterEvening.is_ready(pot)):
		notes.append("The pots on your windowsill would like a drink.")
	return notes


## What the weather-watcher sees coming in the week ahead.
static func outlook(weather: Weather, day: int) -> String:
	var is_freezing := weather.on(day).has_frost()
	var stays_cold := false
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
		if coming.has_frost():
			if not is_freezing:
				return "Frost comes back %s. Frost cloth would see most things through." % when
			stays_cold = true
	if stays_cold:
		return "More frost this week, and nothing worse. Leave the frost cloth where it is."
	if is_freezing:
		return "That was the last frost for a week, I'd say. Ordinary sky after this."
	return "Nothing but ordinary sky for a week. Enjoy it."


static func quality_word(quality: float) -> String:
	if quality >= 0.85:
		return "beautifully grown"
	if quality >= 0.55:
		return "well grown"
	return "plain but sound"


## How big the picking was, such as "Biggest tomato: 1.24 lb  ·  Silver  ·  New record, up from 1.1 lb!".
static func size_text(species: Species, measured: Dictionary, count: int) -> String:
	var parts: Array[String] = ["%s: %s" % ["Size" if count == 1 and species.size_of == species.item else "Biggest " + species.size_of,
		CropSize.text(species, measured["size"])]]
	if measured["tier"] != CropSize.Tier.NONE:
		parts.append(CropSize.TIER_NAMES[measured["tier"]])
	# A new medal gets a card of its own.
	if measured["is_record"] and not measured["is_new_tier"]:
		parts.append("New record, up from %s!" % CropSize.text(species, measured["before"]) if measured["before"] > 0.0 else "First in the journal")
	return "  ·  ".join(parts)


static func _list(tally: Dictionary) -> String:
	var names: Array[String] = []
	for species_id: String in tally:
		names.append(Species.find(species_id).title)
	return shorten(names)


## Keeps a long list to one line.
static func shorten(names: Array[String], most := 5) -> String:
	if names.size() <= most + 1:
		return ", ".join(names)
	return "%s and %d more" % [", ".join(names.slice(0, most)), names.size() - most]


static func _long_time(days: int) -> String:
	if days <= GardenCalendar.DAYS_PER_YEAR:
		return _days(days)
	var halves := roundi(2.0 * days / GardenCalendar.DAYS_PER_YEAR)
	return ["a year", "a year and a half"][halves - 2] if halves < 4 else "%s%s years" % [halves / 2, " and a half" if halves % 2 else ""]


static func _days(count: int) -> String:
	return "1 day" if count == 1 else "%d days" % count


static func moisture_word(moisture: float) -> String:
	if moisture >= 0.5:
		return "Moist"
	return "Drying" if moisture >= 0.2 else "Dry"


static func soil_tip(square: Dictionary, bed: PieceKind, has_hole := false) -> String:
	if bed.is_pond:
		return "Ready for plants that live in water."
	if square["rainy_days"] >= Garden.SOGGY_DAYS:
		return "Soggy after days of rain. It will drain when it stops."
	if square["nutrients"] < Garden.FULL_NUTRIENTS:
		return TIRED_SOIL
	if square["moisture"] < 0.2:
		return "Seeds will want water here."
	return "Ready for a seed." if has_hole else "Dig a hole anywhere you like."


static func stores_text(garden: Garden) -> String:
	var crops := 0
	var jars := 0
	for id in garden.stores:
		crops += garden.market.count_of(id)
	for id in garden.market.jars:
		jars += garden.market.jars[id]
	if not crops and not jars:
		return "Empty for now. Ripe crops and honey land here."
	var parts: Array[String] = []
	if crops:
		parts.append("%d %s" % [crops, "crop" if crops == 1 else "crops"])
	if jars:
		parts.append("%d %s of honey" % [jars, "jar" if jars == 1 else "jars"])
	return " · ".join(parts)


## One gentle pointer at a time, until the first harvest.
static func next_step(garden: Garden, today: DayWeather) -> String:
	if garden.layout.beds().is_empty():
		return "Press {build} to build a garden bed."
	var is_first_bed_alone := garden.layout.pieces.size() == 1
	const BUILD_TIP := "Want more room? Press {build} to build beds and paths."
	var market := garden.market
	if not market.harvested.is_empty():
		if market.earned == 0 and Place.here.id == Place.HOME:
			return "Take your basket to the market, along the path beyond the far gate." if not garden.stores.is_empty() \
				else "The market has opened, along the path beyond the far gate."
		if garden.plants.is_empty() and not market.has_seeds():
			return "Out of seeds? %s sells them at the market." % Neighbor.with_trade(Neighbor.Trade.SEEDS).title
		if is_first_bed_alone and market.coins >= BUILD_TIP_COINS:
			return BUILD_TIP
		return "Wood, stone and clay turn up around the garden every morning. Gather some, then press {inventory} to craft." if market.materials.is_empty() else ""
	if garden.plants.is_empty():
		if not garden.holes.is_empty():
			return "Plant a few seeds with the trowel."
		return "Your garden bed is through the gate. Try digging a few holes."
	for id in garden.plants:
		if garden.is_ready(id):
			return "Something is ready to pick."
	for id in garden.plants:
		if garden.is_resting(id, today.day):
			continue
		var is_growing: bool = garden.stage_of(id) != Garden.Stage.SPENT and garden.needs(id, today)["warmth"] >= Garden.RESTING_WARMTH
		if is_growing and garden.soil_under(id, "moisture") + garden.rain_to_come(today) < DRYING_MOISTURE:
			return "Give your plants a drink with the watering can."
	if today.day == 1 and Place.here.id == Place.HOME and garden.first_days.enabled:
		return "Your seeds grow overnight. There’s time to explore." if garden.first_days.pulled else "While your seeds grow, follow the market path through the far gate."
	if today.day >= 2 and market.coins == Market.START_COINS:
		return "While these grow, %s sells seeds at the market, along the path beyond the far gate." % Neighbor.with_trade(Neighbor.Trade.SEEDS).title
	return "Plants grow overnight. Sleep by your cottage bed with {interact}. Find more tips in Today → Garden guide."
