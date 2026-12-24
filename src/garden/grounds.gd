extends RefCounted
## What there is to do in the grounds beyond the old wall of a bigger garden: gates that open
## for coins and stay open, rock pools to look into while the tide is out, and one small job a
## day on the hill and on the terraces. The tide follows from the nights that have passed, so
## every player's computer agrees. Nothing is lost by staying away.

## Low water comes round twice in 24 hours and 50 minutes, so a little later every day.
const BETWEEN_TIDES := 12.42
const FIRST_LOW := 8.5
## Hours before and after low water when the pools lie open.
const POOLS_OPEN := 2.2
## How far the sea rises and falls on each side of its middle.
const TIDE := 0.25
const REACH := 2.6
const GATE_REACH := 3.2
const PRUNINGS := 2
const OLIVE_COINS := 18
const LAVENDER_COINS := 12
const CLIPPINGS := 2
const SEAWEED := 1
## Driftwood that lies on the beach on any morning, and after a stormy winter day.
const DRIFT := 2
const STORM_DRIFT := 7
const MORNING := 6.0
const EVENING := 21.0

const POOLS: Array[Vector2] = [
	Vector2(41.0, 38.5), Vector2(46.5, 32.5), Vector2(37.0, 46.0), Vector2(29.5, 48.5), Vector2(43.5, 45.0), Vector2(33.5, 54.0)]
## What may be living in a pool. The first three also turn up on the shore by themselves.
const LIFE: Array[String] = [
	"anemone", "hermit_crab", "starfish", "shore_crab", "blenny", "prawn", "urchin", "brittle_star", "sea_slug",
	"cushion_star", "chiton", "snakelocks", "dog_whelk"]
const JOBS := {
	"lavender": Vector2(-23.6, -50.6),
	"olives": Vector2(-46.0, 41.2),
}


## Hours since the first morning of all, which is what the tide goes by.
static func _time(nights: int, hour: float) -> float:
	return nights * 24.0 + hour


## The number of the low water nearest to this hour.
static func low_water(nights: int, hour: float) -> int:
	return roundi((_time(nights, hour) - FIRST_LOW) / BETWEEN_TIDES)


## From -1 at low water to 1 at high water.
static func tide(nights: int, hour: float) -> float:
	return -cos(TAU * (_time(nights, hour) - FIRST_LOW) / BETWEEN_TIDES)


static func pools_open(nights: int, hour: float) -> bool:
	return absf(FIRST_LOW + low_water(nights, hour) * BETWEEN_TIDES - _time(nights, hour)) <= POOLS_OPEN


## The hours of low water today while gnomes are up and about.
static func low_hours(nights: int) -> Array[float]:
	var hours: Array[float] = []
	var first := low_water(nights, MORNING)
	for i in range(first, first + 3):
		var hour := FIRST_LOW + i * BETWEEN_TIDES - nights * 24.0
		if hour >= MORNING and hour <= EVENING:
			hours.append(hour)
	return hours


static func hour_text(hour: float) -> String:
	var whole := roundi(hour)
	return "%d %s" % [(whole + 11) % 12 + 1, "AM" if whole % 24 < 12 else "PM"]


static func key(place: Place, ground: String) -> String:
	return "%s/%s" % [place.id, ground]


static func has(place: Place) -> bool:
	return place.land.has("grounds")


static func is_open(place: Place, ground: String, market: Market) -> bool:
	return ground == "" or place.land["grounds"][ground]["cost"] == 0 or market.grounds.has(key(place, ground))


static func gate(place: Place, ground: String) -> Vector2:
	return Vector2.from_angle(deg_to_rad(place.land["grounds"][ground]["gate"])) * MapData.EDGE_RADIUS


## What lives in a pool this low water. All six differ.
static func life(nights: int, hour: float, pool: int) -> String:
	var low := low_water(nights, hour)
	# Step through the list by a number that shares no factor with its length.
	return LIFE[posmod(low * 6 + pool, LIFE.size())]


static func is_done(place: Place, what: String, market: Market, hour := 0.0) -> bool:
	var mark: int = market.jobs.get(key(place, what), -1)
	return mark == (low_water(market.nights, hour) if what.begins_with("pool/") else market.nights)


## Everything there is to do within reach, nearest first, as [action, spot].
static func _choices(place: Place, hour: float, market: Market) -> Array:
	var found := []
	if not has(place):
		return found
	for ground: String in place.land["grounds"]:
		if not is_open(place, ground, market):
			found.append(["land/open/" + ground, gate(place, ground), GATE_REACH])
	if is_open(place, "pools", market) and pools_open(market.nights, hour):
		for i in POOLS.size():
			if not is_done(place, "pool/%d" % i, market, hour):
				found.append(["land/pool/%d" % i, POOLS[i], REACH])
	for job: String in JOBS:
		if is_open(place, job, market) and not is_done(place, job, market):
			found.append(["land/do/" + job, JOBS[job], REACH])
	return found


## The action and the spot of the nearest thing to do, or an empty array.
static func nearby(place: Place, hour: float, market: Market, feet: Vector2) -> Array:
	var best := []
	for choice: Array in _choices(place, hour, market):
		var gap := feet.distance_to(choice[1])
		if gap <= choice[2] and (best.is_empty() or gap < feet.distance_to(best[1])):
			best = choice
	return best


static func prompt(place: Place, action: String, day: int, market: Market) -> String:
	if action.begins_with("land/open/"):
		var ground: Dictionary = place.land["grounds"][action.get_slice("/", 2)]
		var words := "Open %s   ·   %s coins" % [ground["name"], _thousands(ground["cost"])]
		return words if market.coins >= ground["cost"] else words + ", and you have %s" % _thousands(market.coins)
	if action.begins_with("land/pool/"):
		return "Look into the pool"
	if action == "land/do/lavender":
		return "Cut a bunch of lavender" if _in_flower(day) else "Clip a row of lavender"
	return "Pick some olives" if _in_fruit(day) else "Gather the prunings"


static func _thousands(coins: int) -> String:
	return "%d,%03d" % [coins / 1000, coins % 1000] if coins >= 1000 else str(coins)


static func _in_flower(day: int) -> bool:
	return GardenCalendar.season_of(day) == GardenCalendar.Season.SUMMER


## Olives ripen from autumn into winter.
static func _in_fruit(day: int) -> bool:
	return GardenCalendar.season_of(day) in [GardenCalendar.Season.AUTUMN, GardenCalendar.Season.WINTER]


## Checks a request and returns what changed, or an empty dictionary.
static func act(action: String, place: Place, day: int, hour: float, market: Market, feet: Vector2, may_spend: bool) -> Dictionary:
	var choice := []
	for each: Array in _choices(place, hour, market):
		if each[0] == action and feet.distance_to(each[1]) <= each[2] + 0.4:
			choice = each
	if choice.is_empty():
		return {}
	var what := action.trim_prefix("land/")
	if what.begins_with("open/"):
		return _open(place, what.get_slice("/", 1), market) if may_spend else {}
	if what.begins_with("pool/"):
		return _look(place, what, hour, market)
	return _work(place, what.get_slice("/", 1), day, market)


static func _open(place: Place, ground: String, market: Market) -> Dictionary:
	var about: Dictionary = place.land["grounds"][ground]
	if market.coins < about["cost"]:
		return {}
	market.coins -= about["cost"]
	market.grounds[key(place, ground)] = true
	var words := {
		"pools": "Come when the tide is out, and look into the pools.",
		"lavender": "There is a seat at the top, and a row to tend each day.",
		"olives": "There is a little work among the trees each day.",
	}
	return {"market": market.to_dictionary(), "find": "ground", "ground": ground,
		"discovery": "%s open!\n%s" % [about["name"].replace("the ", "The ") + (" is" if ground == "lavender" else " are"), words[ground]]}


static func _look(place: Place, what: String, hour: float, market: Market) -> Dictionary:
	var id := life(market.nights, hour, int(what.get_slice("/", 1)))
	var low := low_water(market.nights, hour)
	var is_first := range(POOLS.size()).all(func(i: int) -> bool: return not is_done(place, "pool/%d" % i, market, hour))
	market.jobs[key(place, what)] = low
	var is_new := not market.finds.has(id)
	market.finds[id] = market.finds.get(id, 0) + 1
	var find: Dictionary = Market.LOCAL.FINDS[id]
	var after := "New in your journal." if is_new else "Seen %d times now." % market.finds[id]
	if is_first:
		market.compost += SEAWEED
		after += "\nYou bring back a scoop of seaweed too, which makes good compost."
	return {"market": market.to_dictionary(), "find": "pool", "pool": id,
		"discovery": "%s!\n%s\n%s" % [find["name"], Market.LOCAL.MORE[id] if market.finds[id] % 2 == 0 else find["fact"], after]}


static func _work(place: Place, job: String, day: int, market: Market) -> Dictionary:
	market.jobs[key(place, job)] = market.nights
	var words := ""
	if job == "lavender" and _in_flower(day):
		market.coins += LAVENDER_COINS
		words = "A bunch of lavender. Bramble pays %d coins for it.\nCut as the lowest flowers open, it keeps its scent for years." % LAVENDER_COINS
	elif job == "lavender":
		market.compost += CLIPPINGS
		words = "One row clipped, and %d scoops for the compost.\nClipping keeps lavender low and stops it from going woody." % CLIPPINGS
	elif _in_fruit(day):
		market.coins += OLIVE_COINS
		words = "A basket of olives. Bramble pays %d coins for it.\nGreen and black olives are the same fruit, picked early or late." % OLIVE_COINS
	else:
		market.materials["wood"] = market.materials.get("wood", 0) + PRUNINGS
		words = "Prunings, good for %d wood.\nOlive growers open up the middle of each tree, to let in the light." % PRUNINGS
	return {"market": market.to_dictionary(), "find": "job", "job": job, "discovery": words}


## The morning news from the grounds, or "".
static func news(place: Place, market: Market, day: int, weather: Weather) -> String:
	if not has(place):
		return ""
	var lines := PackedStringArray()
	if is_open(place, "pools", market):
		var hours := low_hours(market.nights).map(hour_text)
		if not hours.is_empty():
			lines.append("Low tide at %s." % " and ".join(PackedStringArray(hours)))
	if drift(place, weather, day) > DRIFT:
		lines.append("Rough seas left driftwood on the beach.")
	return " ".join(lines)


## Pieces of driftwood on the beach this morning. Winter storms bring the most.
static func drift(place: Place, weather: Weather, day: int) -> int:
	if not has(place):
		return 0
	var last := weather.on(maxi(day - 1, 1)).kind
	var is_rough := last == DayWeather.Kind.STORM or (last == DayWeather.Kind.WIND or last == DayWeather.Kind.RAIN) and GardenCalendar.season_of(day) == GardenCalendar.Season.WINTER
	return STORM_DRIFT if is_rough and day > 1 else DRIFT


## Marks from another computer or a saved game, without the ones that do not add up.
static func known_grounds(raw: Dictionary) -> Dictionary:
	var found := {}
	for place in Place.all():
		if has(place):
			for ground: String in place.land["grounds"]:
				if is_same(raw.get(key(place, ground)), true):
					found[key(place, ground)] = true
	return found


static func known_jobs(raw: Dictionary) -> Dictionary:
	var found := {}
	for place in Place.all():
		if has(place):
			for what: String in JOBS.keys() + range(POOLS.size()).map(func(i: int) -> String: return "pool/%d" % i):
				if raw.get(key(place, what)) is int:
					found[key(place, what)] = raw[key(place, what)]
	return found
