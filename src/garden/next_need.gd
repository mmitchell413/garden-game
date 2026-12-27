class_name NextNeed
## Which plant will need a gardener soonest, for water or for picking. Pebble rests beside that one.

enum Kind { WATER, PICK }

## Farther ahead than this, nothing is pressing.
const NIGHTS_AHEAD := 9


## Looks at the plants that "suits" lets through. Returns the plant's id, what it needs and in how many
## nights, or nothing. What is needed today comes first, and the nearest of those.
static func soonest(garden: Garden, today: DayWeather, from: Vector2, suits: Callable) -> Dictionary:
	var best := {}
	var least := INF
	for id: int in garden.plants:
		if garden.stage_of(id) == Garden.Stage.SPENT or not suits.call(id):
			continue
		var need := of(garden, id, today)
		if need.is_empty():
			continue
		var place := MapData.spot_position(garden.plants[id]["spot"])
		# Distance only decides between plants that need somebody on the same day.
		var score: float = need.nights * 1000.0 + from.distance_to(Vector2(place.x, place.z))
		if score < least:
			least = score
			best = need
	return best


static func of(garden: Garden, id: int, today: DayWeather) -> Dictionary:
	if garden.is_ready(id):
		# Kept for its flowers, or left on purpose.
		return {} if garden.has_bolted(id) else {"id": id, "kind": Kind.PICK, "nights": 0}
	var dry := _nights_until_dry(garden, id, today)
	var ripe := GardenWords._nights_left(garden, id, today)
	if dry < 0 and (ripe < 0 or ripe > NIGHTS_AHEAD):
		return {}
	if dry >= 0 and (ripe < 0 or dry <= ripe):
		return {"id": id, "kind": Kind.WATER, "nights": dry}
	return {"id": id, "kind": Kind.PICK, "nights": ripe}


## If the weather stays like today's. -1 when it is a long way off.
static func _nights_until_dry(garden: Garden, id: int, today: DayWeather) -> int:
	if garden.wants_water(id, today):
		return 0
	var species := garden.species_of(id)
	if garden.is_resting(id, today.day) or species.warmth_score(garden.high_for(id, today)) < Garden.RESTING_WARMTH:
		return -1
	var moisture := garden.soil_under(id, "moisture") + garden.rain_to_come(today)
	var loss := Garden._drying(today) * garden.bed_of(id).drying
	for night in range(1, NIGHTS_AHEAD + 1):
		if species.water_score(maxf(moisture - night * loss, 0.0)) < Garden.THIRSTY:
			return night
	return -1


## "wants water now", "will want water tomorrow", "will be ready in 3 days".
static func words(need: Dictionary) -> String:
	var when := "tomorrow" if need.nights == 1 else "in about %d days" % need.nights
	if need.kind == Kind.WATER:
		return "It's thirsty now." if need.nights == 0 else "It will want water %s." % when
	return "It's ready to pick." if need.nights == 0 else "It will be ready to pick %s." % when
