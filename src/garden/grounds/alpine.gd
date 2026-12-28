extends "res://src/garden/grounds/ground_work.gd"
## The high meadow, the scree slope and the mountain lake of Alpine Ledge. The snow in the meadow
## melts from the bottom to the top, and the same flowers open behind it in turn, so spring can be
## followed uphill for weeks. In winter the fresh snow shows who has been about.

const GARDEN := "alpine"
const REACH := 2.8
const SPOTS := {
	"melt/0": ["meadow", Vector2(-47.4, 9.6), REACH], "melt/1": ["meadow", Vector2(-53.6, -4.8), REACH],
	"melt/2": ["meadow", Vector2(-53.8, 19.4), REACH], "melt/3": ["meadow", Vector2(-60.2, 1.4), REACH],
	"melt/4": ["meadow", Vector2(-66.4, 14.2), REACH],
	"cones": ["meadow", Vector2(-47.0, -13.4), 3.2],
	"scree/0": ["scree", Vector2(-25.6, -56.0), REACH], "scree/1": ["scree", Vector2(1.4, -57.8), REACH],
	"scree/2": ["scree", Vector2(15.4, -60.6), REACH], "cleft": ["scree", Vector2(-10.6, -57.2), REACH],
	"stones": ["scree", Vector2(24.6, -53.2), REACH], "cairn": ["scree", Vector2(-6.6, -67.2), 3.2],
	"lake/0": ["lake", Vector2(62.9, 11.6), REACH], "lake/1": ["lake", Vector2(54.4, 11.2), REACH],
	"lake/2": ["lake", Vector2(66.4, 0.2), REACH], "skip": ["lake", Vector2(54.0, -2.9), REACH],
}
## "stacked" is how many stones the cairns have, "throws" how many were skipped across the lake, and
## "best" the most hops of one stone.
const RECORDS: Array[String] = ["stacked", "throws", "best"]
enum Melt { SNOW, EARLY, CROCUS, BLOOM, SEED }
## The day of the year on which the snow begins to draw back, and the day when the last is gone.
const THAW := 8
const LAST_SNOW := 46
## The snow comes back down from the top between these days.
const FIRST_SNOW := 66
const DEEP_SNOW := 84
## The snow lies from here up to here, as distances from the middle of the garden.
const SNOW_FOOT := 44.0
const SNOW_TOP := 72.0
## Days since the snow left a place, and what flowers there.
const CROCUS_AFTER := 7
const BLOOM_AFTER := 16
const SEED_AFTER := 34
const FLOWERS: Array[String] = ["", "soldanella", "snow_crocus", "mountain_avens", "avens_seed"]
const STATIONS := 5
## The way that tracks take through the meadow. They end at the last of these.
const TRAIL: Array[int] = [1, 0, 2, 4]
## Who leaves which tracks in the snow.
const WALKERS := {"ermine": "ermine_tracks", "mountain_hare": "hare_tracks", "ptarmigan_bird": "ptarmigan_tracks"}
const ON_SCREE: Array[String] = ["houseleek", "purple_saxifrage", "alpine_toadflax"]
const AT_LAKE: Array[String] = ["cotton_grass"]
const CHAR_DAYS := 0.7
const ON_ICE: Array[String] = ["ice_bubbles", "frost_flowers"]
const PLACES := {"scree": 3, "lake": 3}
## Never none at all, and never more than this.
const AT_HOME := {"scree": 2, "lake": 2}
const CONES := 2
const STONES := 2
## Nights until the frost has opened the cleft again.
const FROST := 5
const QUARTZ_PRICE := 40
const CAIRN := 12
const CAIRNS := 3
const THANKS := 60
const ADVICE: Array[String] = ["Big flat stones go at the bottom, and each lies across a gap below.", "Lay each stone so that it leans a little inward. Then the cairn holds itself.",
	"In fog a walker goes from cairn to cairn, and never leaves one before the next is in sight.", "Small stones wedge the big ones, so that nothing rocks in the wind."]
## The lake is under ice from the first of these days until the second of the next year.
const ICE_FROM := 88
const ICE_UNTIL := 10


static func opened(ground: String, _hour: float, _market: Market) -> String:
	return "Loose stones, warm corners and small voices between them. A cairn needs building here." if ground == "scree" else "The water comes from snow, so it is cold and very clear. Flat stones lie about on the shore."


static func _number(what: String) -> int:
	return int(what.get_slice("/", 1))


# --- The snow -------------------------------------------------------------------------------------

static func today_of(day: int) -> int:
	return (day - 1) % (4 * GardenCalendar.DAYS_PER_SEASON) + 1


## How far out the snow of the meadow begins on this day. Less than SNOW_FOOT is all of it.
static func snow_line(day: int) -> float:
	var today := today_of(day)
	if today >= FIRST_SNOW:
		return lerpf(SNOW_TOP, SNOW_FOOT, clampf(float(today - FIRST_SNOW) / (DEEP_SNOW - FIRST_SNOW), 0.0, 1.0))
	return lerpf(SNOW_FOOT, SNOW_TOP, clampf(float(today - THAW) / (LAST_SNOW - THAW), 0.0, 1.0))


## The day of the year on which a station comes out of the snow.
static func melts_on(station: int) -> int:
	var away: float = SPOTS["melt/%d" % station][1].length()
	return THAW + ceili((away - SNOW_FOOT) / (SNOW_TOP - SNOW_FOOT) * (LAST_SNOW - THAW))


static func melt_state(station: int, day: int) -> Melt:
	var today := today_of(day)
	var since := today - melts_on(station)
	if since < 0 or snow_line(day) <= SPOTS["melt/%d" % station][1].length():
		return Melt.SNOW
	if since < CROCUS_AFTER:
		return Melt.EARLY
	if since < BLOOM_AFTER:
		return Melt.CROCUS
	return Melt.BLOOM if since < SEED_AFTER else Melt.SEED


## Whether the whole meadow lies under snow, so that tracks cross it.
static func is_deep(day: int) -> bool:
	return range(STATIONS).all(func(station: int) -> bool: return melt_state(station, day) == Melt.SNOW)


## Who walked through the meadow last night.
static func walker(market: Market) -> String:
	return WALKERS.keys()[posmod(hash("walker %d" % market.nights), WALKERS.size())]


## Where the last prints lead.
static func trail_end() -> Vector2:
	return SPOTS["melt/%d" % TRAIL[-1]][1]


static func is_frozen(day: int) -> bool:
	var today := today_of(day)
	return today >= ICE_FROM or today < ICE_UNTIL


# --- What is where --------------------------------------------------------------------------------

## Whoever left the tracks is about in the meadow, and fish swim in the lake while it is open.
static func guests(day: int, market: Market) -> Array[String]:
	var ids: Array[String] = []
	if is_deep(day):
		ids.append(walker(market))
	if not is_frozen(day) and Fauna.luck("arctic_char", GARDEN, day) < CHAR_DAYS:
		ids.append("arctic_char")
	return ids


## What is at a spot today, or "".
static func visitor(what: String, day: int, market: Market) -> String:
	var group := what.get_slice("/", 0)
	var number := _number(what)
	if group == "melt":
		if is_deep(day):
			return WALKERS[walker(market)] if number in TRAIL.slice(0, -1) else ""
		return FLOWERS[melt_state(number, day)]
	var pool: Array[String] = {"scree": ON_SCREE, "lake": AT_LAKE}[group]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %d" % [group, market.nights])
	var about := shuffled(ON_ICE if group == "lake" and is_frozen(day) else in_season(pool, mini(today_of(day), ICE_FROM - 4) if group == "lake" else day), rng)
	about.resize(mini(about.size(), rng.randi_range(1, AT_HOME[group])))
	while about.size() < PLACES[group]:
		about.insert(rng.randi() % (about.size() + 1), "")
	return about[number]


static func _is_seen(what: String, market: Market) -> bool:
	return mark(GARDEN, what, market) == market.nights


static func _frost_left(market: Market) -> int:
	return FROST - (market.nights - mark(GARDEN, "cleft", market)) if market.jobs.has(GARDEN + "/cleft") else 0


static func stacked(market: Market) -> int:
	return maxi(mark(GARDEN, "stacked", market), 0)


static func is_offered(what: String, day: int, _hour: float, market: Market) -> bool:
	match what:
		"skip":
			return true
		"cleft":
			return _frost_left(market) <= 0
		"cairn":
			return stacked(market) < CAIRN * CAIRNS and not _is_seen(what, market)
	if "/" in what:
		return visitor(what, day, market) != ""
	return not _is_seen(what, market)


static func is_done(what: String, _day: int, _hour: float, market: Market) -> bool:
	return _is_seen(what, market)


static func prompt(what: String, day: int, _hour: float, market: Market) -> String:
	match what:
		"skip":
			return "Slide a stone over the ice" if is_frozen(day) else "Skip a stone"
		"cleft":
			return "Look into the cleft"
		"cairn":
			return "Add a stone to the cairn"
		"stones":
			return "Gather loose stones"
		"cones":
			return "Gather pinecones"
	if visitor(what, day, market).ends_with("_tracks"):
		return "Look again" if _is_seen(what, market) else "Read the tracks"
	return "Look again" if _is_seen(what, market) else "Take a look"


static func hint(what: String, day: int, _hour: float, market: Market) -> String:
	if what.begins_with("melt/"):
		if is_deep(day):
			if _number(what) == TRAIL[-1]:
				return "The tracks end here. Whoever left them is close by. Look around slowly."
			return "No prints here. They cross the meadow lower down."
		var left := melts_on(_number(what)) - today_of(day)
		return "Still under the snow. It should melt here in %s." % _days(left) if left > 0 else "Under the first snow. The flowers sleep below it."
	match what:
		"cleft":
			return "The rock needs %s more to let go of another." % _nights(_frost_left(market))
		"cairn":
			return "Three fine cairns. Nobody will lose the way now." if stacked(market) >= CAIRN * CAIRNS else "One stone a day. That is how cairns grow."
	match what.get_slice("/", 0):
		"scree":
			return "A few dry stems lie here. A pika is saving hay."
		"lake":
			return "Smooth ice, without a mark." if is_frozen(day) else "Only the rushes stir here today."
	return ""


static func _days(count: int) -> String:
	return "%d day%s" % [count, "" if count == 1 else "s"]


static func _nights(count: int) -> String:
	return "%d night%s" % [count, "" if count == 1 else "s"]


static func act(what: String, day: int, _hour: float, market: Market) -> Dictionary:
	if what == "skip":
		return _skip(day, market)
	if "/" in what:
		var id := visitor(what, day, market)
		if id == "":
			return {}
		if _is_seen(what, market):
			return meet_again(id, market)
		put_mark(GARDEN, what, market, market.nights)
		return meet(id, market, "The tracks lead on across the snow." if id.ends_with("_tracks") else "")
	if not is_offered(what, day, 0.0, market):
		return {}
	put_mark(GARDEN, what, market, market.nights)
	match what:
		"cones":
			add_material(market, "pinecone", CONES)
			return worked(market, "%d cones for crafting.\nThis pine keeps its cones shut. It leaves the opening to a bird, the nutcracker." % CONES)
		"stones":
			add_material(market, "stone", STONES)
			return worked(market, "%d stones.\nWater freezes in the cracks above and pushes new pieces loose every year." % STONES)
		"cleft":
			market.coins += QUARTZ_PRICE
			return worked(market, "A clear crystal lies loose in a crack that the frost has opened. It sells for %d coins.\nIt took longer to grow than there have been gnomes." % QUARTZ_PRICE)
	return _stack(market)


static func _stack(market: Market) -> Dictionary:
	var count := stacked(market) + 1
	put_mark(GARDEN, "stacked", market, count)
	if count % CAIRN == 0:
		market.coins += THANKS
		return worked(market, "The last stone sits, and the cairn is done.\nA walker in the fog found the way by it, and left %d coins." % THANKS)
	return worked(market, "Stone %d of %d.\n%s" % [count % CAIRN, CAIRN, ADVICE[count % ADVICE.size()]])


## How far a stone gets is luck. The best of all throws is kept.
static func _skip(day: int, market: Market) -> Dictionary:
	var throws := maxi(mark(GARDEN, "throws", market), 0) + 1
	put_mark(GARDEN, "throws", market, throws)
	put_mark(GARDEN, "skip", market, market.nights)
	if is_frozen(day):
		return {"market": market.to_dictionary(), "say": ["The ice sings: pew, pew, pew! High notes run through ice faster than low ones, so they reach you first.",
			"A long, falling chirp runs across the lake. The thinner the ice, the higher it sings."][throws % 2]}
	var hops := hops_of(throws)
	var best := maxi(mark(GARDEN, "best", market), 0)
	put_mark(GARDEN, "best", market, maxi(hops, best))
	var words := "Plop. Even the flattest stone does that now and then." if hops == 0 else "%d hop%s!" % [hops, "" if hops == 1 else "s"]
	# Everyone hears about a new best. Any other throw is between the lake and whoever threw.
	if hops > best:
		return {"market": market.to_dictionary(), "find": "job", "discovery": words + "\nThe best so far!"}
	return {"market": market.to_dictionary(), "say": "%s The best so far is %d." % [words, best]}


## How often the stone of this throw hops.
static func hops_of(throw: int) -> int:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash("skip %d" % throw)
	return roundi(14.0 * pow(luck.randf(), 1.7))


static func news(open: Array, day: int, market: Market, weather: Weather) -> PackedStringArray:
	var lines := PackedStringArray()
	if is_deep(day):
		var tracks: String = WALKERS[walker(market)]
		lines.append("Tracks in the high meadow: %s." % ("two long feet ahead of two small ones" if tracks == "hare_tracks" else _lower(Market.LOCAL.FINDS[tracks]["clue"])))
	else:
		var out := range(STATIONS).filter(func(station: int) -> bool: return visitor("melt/%d" % station, day, market) != "")
		if not out.is_empty():
			var station: int = out[market.nights % out.size()]
			lines.append("%s in the high meadow: %s." % ["Low down" if station == 0 else "At the top" if station == STATIONS - 1 else "Halfway up", _lower(Market.LOCAL.FINDS[visitor("melt/%d" % station, day, market)]["clue"])])
	if "scree" in open:
		for spot: int in PLACES["scree"]:
			var id := visitor("scree/%d" % spot, day, market)
			if id != "":
				lines.append("On the scree slope: %s." % _lower(Market.LOCAL.FINDS[id]["clue"]))
				break
	return with_clue(GARDEN, lines, day, market, weather)


static func _lower(words: String) -> String:
	return words[0].to_lower() + words.substr(1)
