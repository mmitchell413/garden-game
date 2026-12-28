extends "res://src/garden/grounds/ground_work.gd"
## The rock pools of the Seaside Terrace, which lie open while the tide is out, and one small job
## a day on the lavender hill and on the olive terraces. The tide follows from the nights that
## have passed.

const GARDEN := "seaside"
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

const SPOTS := {
	"pool/0": ["pools", Vector2(41.0, 38.5), REACH], "pool/1": ["pools", Vector2(46.5, 32.5), REACH],
	"pool/2": ["pools", Vector2(37.0, 46.0), REACH], "pool/3": ["pools", Vector2(29.5, 48.5), REACH],
	"pool/4": ["pools", Vector2(43.5, 45.0), REACH], "pool/5": ["pools", Vector2(33.5, 54.0), REACH],
	"lavender": ["lavender", Vector2(-23.6, -50.6), REACH],
	"olives": ["olives", Vector2(-46.0, 41.2), REACH],
}
const RECORDS: Array[String] = []
const POOLS := 6
const OPENED := {
	"lavender": "There is a seat at the top, and a row to tend each day.",
	"olives": "There is a little work among the trees each day.",
}
## What may be living in a pool on any day.
const LIFE: Array[String] = ["anemone", "hermit_crab", "starfish", "limpet", "shore_crab", "blenny", "prawn", "urchin", "dog_whelk", "chiton"]
## These live lower on the shore, and only show when the sea falls farther than usual.
const DEEP: Array[String] = ["brittle_star", "sea_slug", "cushion_star", "snakelocks"]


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
			parts.append("from %s" % Market.GROUNDS.hour_text(from))
		elif span.x <= MORNING:
			parts.append("until %s" % Market.GROUNDS.hour_text(to))
		else:
			parts.append("from %s to %s" % [Market.GROUNDS.hour_text(from), Market.GROUNDS.hour_text(to)])
	return " and ".join(parts)


## The next time the pools open, as people say it.
static func next_opening(nights: int, hour: float) -> String:
	for span in openings(nights):
		if span.x > hour:
			return "at %s" % Market.GROUNDS.hour_text(ceili(span.x - 0.1))
	for span in openings(nights + 1):
		return "at %s tomorrow" % Market.GROUNDS.hour_text(ceili(span.x - 0.1))
	return "tomorrow"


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
	var living := shuffled(LIFE, rng)
	# The night can turn between two low waters, so go by the day the water is low on.
	if is_extra_low(floori((FIRST_LOW + low * BETWEEN_TIDES) / 24.0)):
		var deep := shuffled(DEEP, rng)
		var first := rng.randi() % 3
		living[first] = deep[0]
		living[first + 3] = deep[1]
	return living[pool]


## Hours of this day at which an animal is in a pool that lies open, as [from, to, pool].
static func pool_hours(id: String, nights: int) -> Array:
	var spans := []
	for span in openings(nights):
		for pool in POOLS:
			if life(nights, (span.x + span.y) * 0.5, pool) == id:
				spans.append([span.x, span.y, pool])
	return spans


static func guests(_day: int, market: Market) -> Array[String]:
	var ids: Array[String] = []
	for span in openings(market.nights):
		for pool in POOLS:
			var id := life(market.nights, (span.x + span.y) * 0.5, pool)
			if not id in ids:
				ids.append(id)
	return ids


## The tide leaves one scoop of loose weed, in whichever pool somebody looks first.
static func _is_gathered(hour: float, market: Market) -> bool:
	return range(POOLS).any(func(pool: int) -> bool: return mark(GARDEN, "pool/%d" % pool, market) == low_water(market.nights, hour))


static func opened(ground: String, hour: float, market: Market) -> String:
	if ground != "pools":
		return OPENED[ground]
	return "The tide is out now. Go and look into the pools!" if pools_open(market.nights, hour) else "The tide is in now. The pools open %s." % next_opening(market.nights, hour)


static func is_offered(what: String, day: int, hour: float, market: Market) -> bool:
	return pools_open(market.nights, hour) and not _is_gathered(hour, market) if what.begins_with("pool/") else not is_done(what, day, hour, market)


static func is_done(what: String, _day: int, hour: float, market: Market) -> bool:
	return _is_gathered(hour, market) if what.begins_with("pool/") else mark(GARDEN, what, market) == market.nights


static func prompt(what: String, day: int, _hour: float, _market: Market) -> String:
	if what.begins_with("pool/"):
		return "Gather loose seaweed"
	if what == "lavender":
		return "Cut a bunch of lavender" if in_flower(day) else "Clip a row of lavender"
	return "Pick some olives" if in_fruit(day) else "Gather the prunings"


static func hint(what: String, _day: int, hour: float, market: Market) -> String:
	return "The tide is in. The pools open %s." % next_opening(market.nights, hour) if what.begins_with("pool/") and not pools_open(market.nights, hour) else ""


static func in_flower(day: int) -> bool:
	return GardenCalendar.season_of(day) == GardenCalendar.Season.SUMMER


## Olives ripen from autumn into winter.
static func in_fruit(day: int) -> bool:
	return GardenCalendar.season_of(day) in [GardenCalendar.Season.AUTUMN, GardenCalendar.Season.WINTER]


static func act(what: String, day: int, hour: float, market: Market) -> Dictionary:
	if what.begins_with("pool/"):
		if not is_offered(what, day, hour, market):
			return {}
		put_mark(GARDEN, what, market, low_water(market.nights, hour))
		market.compost += SEAWEED
		return worked(market, "Loose seaweed for the compost: %d scoop.\nGardeners by the sea have fed their beds with it for hundreds of years." % SEAWEED)
	put_mark(GARDEN, what, market, market.nights)
	if what == "lavender" and in_flower(day):
		market.add_produce("lavender", BUNCHES, 1.0)
		return worked(market, "%d bunches of lavender for your basket.\nCut as the lowest flowers open, lavender keeps its scent for years." % BUNCHES)
	if what == "lavender":
		market.compost += CLIPPINGS
		return worked(market, "One row clipped, and %d scoops for the compost.\nClipping keeps lavender low and stops it from going woody." % CLIPPINGS)
	if in_fruit(day):
		market.add_produce("olive", OLIVES, 1.0)
		return worked(market, "A handful of olives for your basket.\nGreen and black olives are the same fruit, picked early or late.")
	add_material(market, "wood", PRUNINGS)
	return worked(market, "Prunings, good for %d wood.\nOlive growers open up the middle of each tree, to let in the light." % PRUNINGS)


static func news(open: Array, day: int, market: Market, weather: Weather) -> PackedStringArray:
	var lines := PackedStringArray()
	if "pools" in open:
		lines.append("The rock pools are open %s." % openings_text(market.nights))
		if is_extra_low(market.nights):
			lines.append("The sea falls extra low today, so look for animals from deeper down.")
	if drift(weather, day) > DRIFT:
		lines.append("Rough seas left driftwood on the beach.")
	return with_clue(GARDEN, lines, day, market, weather)


## Pieces of driftwood on the beach this morning. Winter storms bring the most.
static func drift(weather: Weather, day: int) -> int:
	var last := weather.on(maxi(day - 1, 1)).kind
	var is_rough := last == DayWeather.Kind.STORM or (last == DayWeather.Kind.WIND or last == DayWeather.Kind.RAIN) and GardenCalendar.season_of(day) == GardenCalendar.Season.WINTER
	return STORM_DRIFT if is_rough and day > 1 else DRIFT
