extends "res://src/garden/grounds/ground_work.gd"
## The tallgrass field, the creek bottom and the windmill hill of Prairie Rise. The tallgrass
## grows in five patches. A mown patch comes up short and green, then fills with flowers, then
## stands tall, and each of these is home to other animals, so it pays to mow them in turn.

const GARDEN := "prairie"
const REACH := 2.8
const SPOTS := {
	"patch/0": ["tallgrass", Vector2(51.0, -17.0), 5.4], "patch/1": ["tallgrass", Vector2(61.0, 3.0), 5.4],
	"patch/2": ["tallgrass", Vector2(51.0, 19.0), 5.4], "patch/3": ["tallgrass", Vector2(41.0, 36.0), 5.4],
	"patch/4": ["tallgrass", Vector2(25.0, 52.0), 5.4],
	"creek/0": ["creek", Vector2(-22.6, 55.2), REACH], "creek/1": ["creek", Vector2(-37.0, 42.6), REACH],
	"creek/2": ["creek", Vector2(-51.6, 25.0), REACH],
	"windmill": ["windmill", Vector2(-7.5, -56.5), 3.8], "hill": ["windmill", Vector2(-17.5, -55.0), REACH],
}
const PATCHES := 5
const CREEK := 3
## The night a patch was last mown or sown, the last night anyone did either, and the night on
## which somebody first did anything here.
const RECORDS: Array[String] = ["mown/0", "mown/1", "mown/2", "mown/3", "mown/4", "sown/0", "sown/1", "sown/2", "sown/3", "sown/4", "tended", "began"]
enum Stage { SHORT, FLOWERS, TALL }
## Nights after mowing until a patch flowers, and until it stands tall.
const TO_FLOWERS := 8
const TO_TALL := 20
## Seed that is sown in winter waits for spring, and the flowers stay longer.
const SOWN_TO_FLOWERS := 4
const SOWN_TO_TALL := 48
## How old the patches are when somebody first comes, so that a first walk shows every stage.
const UNTOUCHED: Array[int] = [30, 12, 30, 3, 30]
const HAY := 2
const TUMBLEWEED := 2
## Patches with somebody at home on any day.
const AT_HOME := 3
const LIVES_IN := {
	Stage.SHORT: ["killdeer_nest", "ground_squirrel"],
	Stage.FLOWERS: ["monarch", "blazing_star", "coneflower_seeds"],
	Stage.TALL: ["harvest_mouse", "garter_snake"],
}
const LIVES_BY_WATER: Array[String] = ["leopard_frog", "painted_turtle", "crayfish", "caddis_case", "river_mussel", "raccoon_tracks"]
const LIVES_ON_HILL: Array[String] = ["meadowlark", "dung_beetle", "snowy_owl"]


static func opened(ground: String, _hour: float, _market: Market) -> String:
	return "Someone different is home in the shallows each day." if ground == "creek" else "You can see the whole prairie from up here, and the wind always brings something."


## Nights since a patch was mown.
static func age(patch: int, market: Market) -> int:
	return market.nights - mark(GARDEN, "mown/%d" % patch, market) if market.jobs.has("%s/mown/%d" % [GARDEN, patch]) else UNTOUCHED[patch] + (market.nights - mark(GARDEN, "began", market) if market.jobs.has(GARDEN + "/began") else 0)


static func is_sown(patch: int, market: Market) -> bool:
	return market.jobs.has("%s/sown/%d" % [GARDEN, patch])


static func stage(patch: int, day: int, market: Market) -> Stage:
	if is_sown(patch, market):
		var since := market.nights - mark(GARDEN, "sown/%d" % patch, market)
		if since < SOWN_TO_FLOWERS or (is_winter(day) and since < GardenCalendar.DAYS_PER_SEASON):
			return Stage.SHORT
		return Stage.FLOWERS if since < SOWN_TO_TALL else Stage.TALL
	var nights := age(patch, market)
	if nights >= TO_TALL:
		return Stage.TALL
	return Stage.FLOWERS if nights >= TO_FLOWERS else Stage.SHORT


## Who is at home in a patch today, or "". Neighbors with the same kind of patch differ, and
## nobody moves out before the morning after the mowing.
static func visitor(patch: int, day: int, market: Market) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("patches %d" % market.nights)
	var order: Array = range(PATCHES).map(func(i: int) -> String: return str(i))
	var met := {}
	var homes := 0
	for name in shuffled(order, rng):
		var was: Stage = Stage.TALL if mark(GARDEN, "mown/" + name, market) == market.nights else stage(int(name), day, market)
		var pool := in_season(LIVES_IN[was], day).filter(func(id: String) -> bool: return not met.has(id))
		if pool.is_empty() or homes == AT_HOME:
			continue
		var id: String = pool[rng.randi() % pool.size()]
		met[id] = true
		homes += 1
		if int(name) == patch:
			return id
	return ""


static func on_hill(day: int, market: Market) -> String:
	var about := in_season(LIVES_ON_HILL, day)
	return about[posmod(hash("hill %d" % market.nights), about.size())]


static func by_water(spot: int, day: int, market: Market) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("creek %d" % market.nights)
	return shuffled(in_season(LIVES_BY_WATER, day), rng)[spot]


static func is_winter(day: int) -> bool:
	return GardenCalendar.season_of(day) == GardenCalendar.Season.WINTER


## Whether a patch could be mown or sown today. One a day is enough.
static func can_tend(patch: int, day: int, market: Market) -> bool:
	if mark(GARDEN, "tended", market) == market.nights:
		return false
	return stage(patch, day, market) == Stage.TALL or (is_winter(day) and stage(patch, day, market) == Stage.SHORT and not is_sown(patch, market))


static func _is_seen(what: String, market: Market) -> bool:
	return mark(GARDEN, what, market) == market.nights


static func is_offered(what: String, day: int, _hour: float, market: Market) -> bool:
	if what.begins_with("patch/"):
		var patch := int(what.get_slice("/", 1))
		return visitor(patch, day, market) != "" or can_tend(patch, day, market)
	return what.begins_with("creek/") or what == "hill" or not _is_seen(what, market)


static func is_done(what: String, day: int, _hour: float, market: Market) -> bool:
	if what.begins_with("patch/"):
		var patch := int(what.get_slice("/", 1))
		return (_is_seen(what, market) or visitor(patch, day, market) == "") and not can_tend(patch, day, market)
	return _is_seen(what, market)


static func prompt(what: String, day: int, _hour: float, market: Market) -> String:
	if what.begins_with("creek/") or what == "hill":
		return "Look again" if _is_seen(what, market) else "See who is here"
	if what == "windmill":
		return "Pick a sunflower" if has_sunflowers(day) else "Catch the tumbleweed"
	var patch := int(what.get_slice("/", 1))
	if visitor(patch, day, market) != "" and not _is_seen(what, market):
		return "See who lives here"
	if can_tend(patch, day, market):
		return "Mow this patch" if stage(patch, day, market) == Stage.TALL else "Sow wildflowers"
	return "Look again"


static func hint(what: String, day: int, _hour: float, market: Market) -> String:
	if not what.begins_with("patch/"):
		return ""
	var patch := int(what.get_slice("/", 1))
	match stage(patch, day, market):
		Stage.SHORT:
			return "%s Flowers come next." % ("Sown." if is_sown(patch, market) else "Mown not long ago.")
		Stage.FLOWERS:
			return "%s Later the grass grows tall here." % ("In flower." if GardenCalendar.season_of(day) < GardenCalendar.Season.AUTUMN else "Seed heads for the birds.")
	return "Tall grass. One patch a day is enough mowing."


static func has_sunflowers(day: int) -> bool:
	return GardenCalendar.season_of(day) == GardenCalendar.Season.SUMMER


static func act(what: String, day: int, _hour: float, market: Market) -> Dictionary:
	if not market.jobs.has(GARDEN + "/began"):
		put_mark(GARDEN, "began", market, market.nights)
	if what == "windmill":
		return _on_the_hill(day, market)
	var number := int(what.get_slice("/", 1))
	var id := on_hill(day, market) if what == "hill" else by_water(number, day, market) if what.begins_with("creek/") else visitor(number, day, market)
	if id != "" and not _is_seen(what, market):
		put_mark(GARDEN, what, market, market.nights)
		return meet(id, market)
	if what.begins_with("patch/") and can_tend(number, day, market):
		return _tend(number, day, market)
	return meet_again(id, market) if id != "" else {}


static func _tend(patch: int, day: int, market: Market) -> Dictionary:
	put_mark(GARDEN, "tended", market, market.nights)
	if stage(patch, day, market) == Stage.TALL:
		put_mark(GARDEN, "mown/%d" % patch, market, market.nights)
		market.jobs.erase("%s/sown/%d" % [GARDEN, patch])
		market.compost += HAY
		return worked(market, "%s, with %d scoops of hay for the compost.\nPatches of different ages make homes for more kinds of animals." % ["Mown" if visitor(patch, day, market) == "" else "Mown around whoever lives here", HAY])
	put_mark(GARDEN, "sown/%d" % patch, market, market.nights)
	return worked(market, "Wildflowers sown.\nMany prairie seeds need a cold, damp spell before they will sprout.")


static func _on_the_hill(day: int, market: Market) -> Dictionary:
	put_mark(GARDEN, "windmill", market, market.nights)
	if has_sunflowers(day):
		market.add_produce("sunflower", 1, 1.0)
		return worked(market, "A sunflower for your basket.\nOne flower head is really hundreds of tiny flowers, packed in spirals.")
	market.compost += TUMBLEWEED
	return worked(market, "A tumbleweed, good for %d scoops of compost.\nIt lets go of its root and rolls, and drops its seeds along the way." % TUMBLEWEED)


static func news(open: Array, day: int, market: Market, _weather: Weather) -> PackedStringArray:
	const COUNT := ["No", "One", "Two", "Three", "Four", "Five"]
	var lines := PackedStringArray()
	var homes := range(PATCHES).filter(func(i: int) -> bool: return visitor(i, day, market) != "").size()
	if homes > 0:
		lines.append("%s tallgrass %s someone at home." % [COUNT[homes], "patch has" if homes == 1 else "patches have"])
	var ready := range(PATCHES).filter(func(i: int) -> bool: return can_tend(i, day, market))
	var tall := ready.filter(func(i: int) -> bool: return stage(i, day, market) == Stage.TALL).size()
	if ready.size() > tall:
		lines.append("A mown patch is ready for wildflower seed.")
	elif tall > 0:
		lines.append("%s tall enough to mow." % ("One is" if tall == 1 else COUNT[tall] + " are"))
	if "windmill" in open:
		lines.append("Sunflowers are out on the hill." if has_sunflowers(day) else "The wind left a tumbleweed on the hill.")
	return lines
