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
## Twice a month, near the new and the full moon, the sea falls farther than usual.
const SPRING_TIDE := 0.08
const MOON := 14.77
const NEAR_MOON := 0.8
const REACH := 2.6
const GATE_REACH := 3.2
const PRUNINGS := 2
const OLIVES := 1
const BUNCHES := 2
const CLIPPINGS := 2
const SEAWEED := 1
## Driftwood that lies on the beach on any morning, and after a stormy winter day.
const DRIFT := 2
const STORM_DRIFT := 7
const MORNING := 6.0
const NIGHT := 23.0

const POOLS: Array[Vector2] = [
	Vector2(41.0, 38.5), Vector2(46.5, 32.5), Vector2(37.0, 46.0), Vector2(29.5, 48.5), Vector2(43.5, 45.0), Vector2(33.5, 54.0)]
## What may be living in a pool on any day. The first three also turn up on the beach.
const LIFE: Array[String] = ["anemone", "hermit_crab", "starfish", "shore_crab", "blenny", "prawn", "urchin", "dog_whelk", "chiton"]
## These live lower on the shore, and only show when the sea falls farther than usual.
const DEEP: Array[String] = ["brittle_star", "sea_slug", "cushion_star", "snakelocks"]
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


## When the pools lie open today while gnomes are up and about, as [from, to].
static func openings(nights: int) -> Array[Vector2]:
	var spans: Array[Vector2] = []
	var first := low_water(nights, MORNING) - 1
	for i in range(first, first + 5):
		var low := FIRST_LOW + i * BETWEEN_TIDES - nights * 24.0
		var span := Vector2(maxf(low - POOLS_OPEN, MORNING), minf(low + POOLS_OPEN, NIGHT))
		if span.y - span.x > 0.9:
			spans.append(span)
	return spans


## "from 7 to 10 AM and from 7 PM", rounded so that nobody comes too early.
static func openings_text(nights: int) -> String:
	var parts := PackedStringArray()
	for span in openings(nights):
		var from := ceili(span.x - 0.1)
		var to := floori(span.y + 0.1)
		if span.y >= NIGHT:
			parts.append("from %s" % hour_text(from))
		elif span.x <= MORNING:
			parts.append("until %s" % hour_text(to))
		else:
			parts.append("from %s to %s" % [hour_text(from), hour_text(to)])
	return " and ".join(parts)


## The next time the pools open, as people say it.
static func next_opening(nights: int, hour: float) -> String:
	for span in openings(nights):
		if span.x > hour:
			return "at %s" % hour_text(ceili(span.x - 0.1))
	for span in openings(nights + 1):
		return "at %s tomorrow" % hour_text(ceili(span.x - 0.1))
	return "tomorrow"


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


## How far the sea stands above its middle.
static func rise(nights: int, hour: float) -> float:
	return tide(nights, hour) * (TIDE + SPRING_TIDE * _moon(nights))


static func _moon(nights: int) -> float:
	return cos(TAU * (nights - 5.0) / MOON)


## Whether the sea falls far enough today to uncover the deeper pools.
static func is_extra_low(nights: int) -> bool:
	return _moon(nights) > NEAR_MOON


## What lives in a pool this low water. All six differ, and two of them come from deeper down
## when the sea falls extra low.
static func life(nights: int, hour: float, pool: int) -> String:
	var low := low_water(nights, hour)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("pools %d" % low)
	var living := _shuffled(LIFE, rng)
	# The night can turn between two low waters, so go by the day the water is low on.
	if is_extra_low(floori((FIRST_LOW + low * BETWEEN_TIDES) / 24.0)):
		var deep := _shuffled(DEEP, rng)
		var first := rng.randi() % 3
		living[first] = deep[0]
		living[first + 3] = deep[1]
	return living[pool]


static func _shuffled(names: Array[String], rng: RandomNumberGenerator) -> Array[String]:
	var left := names.duplicate()
	var mixed: Array[String] = []
	while not left.is_empty():
		mixed.append(left.pop_at(rng.randi() % left.size()))
	return mixed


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


static func prompt(place: Place, action: String, day: int, hour: float, market: Market) -> String:
	if action.begins_with("land/open/"):
		var ground: Dictionary = place.land["grounds"][action.get_slice("/", 2)]
		return "Open %s   ·   %s coins" % [ground["name"], _thousands(ground["cost"])]
	if action.begins_with("land/pool/"):
		return "Look again" if is_done(place, action.trim_prefix("land/"), market, hour) else "Look into the pool"
	if action == "land/do/lavender":
		return "Cut a bunch of lavender" if _in_flower(day) else "Clip a row of lavender"
	return "Pick some olives" if _in_fruit(day) else "Gather the prunings"


## What to say near a pool that the tide has covered, or "".
static func hint(place: Place, nights: int, hour: float, market: Market, feet: Vector2) -> String:
	if not has(place) or not is_open(place, "pools", market) or pools_open(nights, hour):
		return ""
	if not POOLS.any(func(pool: Vector2) -> bool: return pool.distance_to(feet) < REACH):
		return ""
	return "The tide is in. The pools open %s." % next_opening(nights, hour)


## The price of what is still closed, for the Places page. "" for a garden without gates.
static func summary(place: Place, market: Market) -> String:
	if not has(place):
		return ""
	var open := PackedStringArray()
	var closed := PackedStringArray()
	for ground: String in place.land["grounds"]:
		var about: Dictionary = place.land["grounds"][ground]
		var title: String = about["name"].trim_prefix("the ")
		if is_open(place, ground, market):
			open.append(title)
		else:
			closed.append("%s %s" % [title, _thousands(about["cost"])])
	return "Open: %s." % ", ".join(open) + ("" if closed.is_empty() else "  Behind gates: %s." % ", ".join(closed))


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
		return _open(place, what.get_slice("/", 1), hour, market) if may_spend else {}
	if what.begins_with("pool/"):
		return _look(place, what, hour, market)
	return _work(place, what.get_slice("/", 1), day, market)


static func _open(place: Place, ground: String, hour: float, market: Market) -> Dictionary:
	var about: Dictionary = place.land["grounds"][ground]
	if market.coins < about["cost"]:
		return {}
	market.coins -= about["cost"]
	market.grounds[key(place, ground)] = true
	var words := {
		"pools": "The tide is out now. Go and look into the pools!" if pools_open(market.nights, hour) else "The tide is in now. The pools open %s." % next_opening(market.nights, hour),
		"lavender": "There is a seat at the top, and a row to tend each day.",
		"olives": "There is a little work among the trees each day.",
	}
	return {"market": market.to_dictionary(), "find": "ground", "ground": ground,
		"discovery": "%s open!\n%s" % [about["name"].replace("the ", "The ") + (" is" if ground == "lavender" else " are"), words[ground]]}


static func _look(place: Place, what: String, hour: float, market: Market) -> Dictionary:
	var id := life(market.nights, hour, int(what.get_slice("/", 1)))
	if is_done(place, what, market, hour):
		# A friend may have looked first. Anyone can still look, and reads the other fact.
		return {"say": "%s!\n%s" % [Market.LOCAL.FINDS[id]["name"], Market.LOCAL.FINDS[id]["fact"] if market.finds.get(id, 1) % 2 == 0 else Market.LOCAL.MORE[id]]}
	var low := low_water(market.nights, hour)
	var is_first := range(POOLS.size()).all(func(i: int) -> bool: return not is_done(place, "pool/%d" % i, market, hour))
	market.jobs[key(place, what)] = low
	var is_new := not market.finds.has(id)
	market.finds[id] = market.finds.get(id, 0) + 1
	var find: Dictionary = Market.LOCAL.FINDS[id]
	var after := "New in your journal." if is_new else "Seen %d times now." % market.finds[id]
	if is_first:
		market.compost += SEAWEED
		after += " Seaweed for the compost: 1 scoop."
	return {"market": market.to_dictionary(), "find": "pool", "pool": id,
		"discovery": "%s!\n%s\n%s" % [find["name"], Market.LOCAL.MORE[id] if market.finds[id] % 2 == 0 else find["fact"], after]}


static func _work(place: Place, job: String, day: int, market: Market) -> Dictionary:
	market.jobs[key(place, job)] = market.nights
	var words := ""
	if job == "lavender" and _in_flower(day):
		market.add_produce("lavender", BUNCHES, 1.0)
		words = "%d bunches of lavender for your basket.\nCut as the lowest flowers open, lavender keeps its scent for years." % BUNCHES
	elif job == "lavender":
		market.compost += CLIPPINGS
		words = "One row clipped, and %d scoops for the compost.\nClipping keeps lavender low and stops it from going woody." % CLIPPINGS
	elif _in_fruit(day):
		market.add_produce("olive", OLIVES, 1.0)
		words = "A handful of olives for your basket.\nGreen and black olives are the same fruit, picked early or late."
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
		lines.append("The rock pools are open %s." % openings_text(market.nights))
		if is_extra_low(market.nights):
			lines.append("The sea falls extra low today, so look for animals from deeper down.")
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
