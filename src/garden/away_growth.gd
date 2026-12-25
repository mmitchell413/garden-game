extends RefCounted
## What a night does to a garden nobody is in. Plants get by on their own and grow a little
## slower than they would with care. In a garden somebody looked after earlier that day they grow
## as well as their care allows. Nothing dries out, freezes, bends or spoils, and what is ripe
## waits to be picked. Bees and wind pollinate as usual, but plants only cross while somebody visits.

## The share of a good night's growth and care that a plant manages by itself.
const PACE := 0.7


static func grow(garden: Garden, today: DayWeather, tomorrow: DayWeather, was_visited := false) -> void:
	# Whoever was there earlier counted on the rest of the day's rain.
	if was_visited:
		garden.soak(garden.rain_to_come(today))
	garden.rained = 0.0
	if not GardenCalendar.festival_open(tomorrow.day) or GardenCalendar.day_of_season(tomorrow.day) == GardenCalendar.FESTIVAL_START:
		garden.festival_stops = 0
	garden.current_day = tomorrow.day
	garden._fill_hives(today.day)
	var bees := Garden.insects_fly(today) and Garden.Pollination.has_bees(garden)
	var pollen := Garden.Pollination.survey(garden, today.day, bees)
	for id in garden.plants:
		var species := garden.species_of(id)
		var plant := garden.plants[id]
		for mark: String in ["frosted", "bruised", "bent"]:
			plant[mark] = maxi(plant[mark] - 1, 0)
		if garden.is_ready(id):
			plant["waited"] += 1
			continue
		if garden.stage_of(id) == Garden.Stage.SPENT:
			continue
		var was_small: bool = plant["growth"] < Garden.JUST_PLANTED
		var high := garden.high_for(id, today)
		var score := minf(species.warmth_score(high), species.light_score(garden.light_for(id, today))) * garden.room_of(id) * PACE
		if was_visited:
			score = maxf(score, Garden.lowest(garden.needs(id, today)))
		var is_paused := high < species.best_low and species.warmth_score(high) < Garden.RESTING_WARMTH
		if not garden.is_resting(id, today.day) and not is_paused:
			plant["care"] += score
			plant["nights"] += 1
		if garden.low_for(id, today) < Species.CHILL_BELOW:
			plant["chill"] = mini(plant["chill"] + 1, 999)
		if pollen.has(id):
			Garden.Pollination.raise(plant, pollen[id])
		Garden.advance(species, plant, score, today.day)
		if garden.is_ready(id):
			garden.reveal(id)
			continue
		garden._turn_season(id, tomorrow)
		garden.reveal(id)
		if was_small and plant["growth"] >= Garden.JUST_PLANTED and plant["variety"] == "" and plant["mystery"] == "" and Garden.is_first_crop(plant):
			plant["variety"] = garden.market.try_variety(species.id, id, Garden.square_of(plant["spot"]), garden.growing_varieties())
