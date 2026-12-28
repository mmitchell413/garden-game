extends Node
## What every garden offers each morning: its own animals, one local find, plants that grow
## gently while everyone is away, and the news on the Mole Road.

const FINDS := Market.LOCAL
const HOMES := Market.WINGS.HOMES
const AWAY := preload("res://src/garden/away_growth.gd")
const YEAR := GardenCalendar.DAYS_PER_YEAR
const SAVE_PATH := "user://daily_test.garden"

var _checks := 0
var _failures := 0


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAILED: ", what)


func _equal(got: Variant, wanted: Variant, what: String) -> void:
	_check(is_same(got, wanted) or got == wanted, "%s: got %s, wanted %s" % [what, got, wanted])


func _ready() -> void:
	_test_homes()
	_test_finds()
	_test_spots()
	_test_look()
	_test_nodes()
	_test_tides()
	_test_grounds()
	_test_prairie()
	_test_mossy()
	_test_alpine()
	_test_lagoon()
	_test_hollow()
	_test_records()
	_test_away_growth()
	_test_crowded_while_away()
	_test_mornings()
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)


func _test_homes() -> void:
	var guide := HOMES.GUIDE
	for title: String in guide.BIRD_NAMES + guide.BUG_NAMES + guide.FISH_NAMES:
		_check(HOMES.homes_of(title) != "", "%s lives somewhere" % title)
	for place in Place.all():
		for title: String in HOMES.BIRDS[place.id]:
			_check(title in guide.BIRD_NAMES, "%s is in the guide" % title)
		for title: String in HOMES.BUGS[place.id]:
			_check(title in guide.BUG_NAMES, "%s is in the guide" % title)
		for title: String in HOMES.FISH[place.id]:
			_check(title in guide.FISH_NAMES, "%s is in the guide" % title)
		for season in 4:
			_check(HOMES.birds(place.id, season).size() >= 4, "%s has birds enough in season %d" % [place.id, season])
			var day := season * GardenCalendar.DAYS_PER_SEASON + 1
			_check(range(guide.FISH_NAMES.size()).any(func(i: int) -> bool: return Market.FISH.available(i, day, place.id)), "%s has a fish in season %d" % [place.id, season])
		for day in range(1, YEAR + 1):
			for kind: Callable in [Market.WINGS.bird, Market.WINGS.species]:
				var guests := {}
				for path in 3:
					guests[kind.call(path, day, place.id)] = true
				_equal(guests.size(), 3, "three different guests in %s on day %d" % [place.id, day])


func _test_finds() -> void:
	_equal(FINDS.on(Place.HOME, 1, 1), "", "Cottage Hollow has its own outings")
	for place in Place.all():
		if place.id == Place.HOME:
			continue
		var seen := {}
		var before := ""
		for night in YEAR:
			var id := FINDS.on(place.id, night + 1, night)
			_check(id != "", "%s has something on day %d" % [place.id, night + 1])
			_check(id != before or night % GardenCalendar.DAYS_PER_SEASON == 0, "%s: %s does not repeat" % [place.id, id])
			before = id
			seen[id] = true
		_equal(seen.size(), FINDS.of(place.id).size(), "a year shows everything in " + place.id)
	for id: String in FINDS.FINDS:
		var find: Dictionary = FINDS.FINDS[id]
		_check(find["fact"].ends_with(".") and not find["clue"].ends_with("."), "%s reads as a sentence" % id)
		var model: Node3D = preload("res://src/world/find_model.gd").build(id)
		_check(model.get_child_count() > 0, "%s has a model" % id)
		model.free()


func _test_spots() -> void:
	for place in Place.all():
		if place.id == Place.HOME:
			continue
		var map := place.map()
		var spots := FINDS._spots_in(place)
		for id: String in FINDS.of(place.id):
			var choices: Array = spots[FINDS.FINDS[id]["where"]]
			_check(choices.size() >= 3, "%s has places to lie in %s" % [id, place.id])
			for at: Vector2 in choices:
				_check(map.height_at(at.x, at.y) > map.sea + 0.2 and map.pond_distance(at) > 1.0 and at.length() < map.reach_towards(at.angle()) - 1.0, "%s can be reached in %s at %s" % [id, place.id, at])


## Wood and stone to gather keep clear of the finds.
func _test_nodes() -> void:
	for place in Place.all():
		if place.id == Place.HOME:
			continue
		for day in 8:
			var wilds := WildNodes.new()
			wilds.scatter(place.map(), day + 1, 77)
			_check(wilds.standing.size() >= 8, "%s still has enough to gather" % place.id)
			for node: Dictionary in wilds.standing.values():
				_check(Array(FINDS.spots_of(place)).all(func(at: Vector2) -> bool: return at.distance_to(node["at"]) >= WildNodes.FROM_LANDMARKS), "gathering keeps clear of the finds in " + place.id)


func _test_look() -> void:
	var place := Place.find("seaside")
	var market := Market.new()
	market.nights = 9
	var id := FINDS.on(place.id, 5, 9)
	var at := FINDS.spot(place, id, 9)
	var token := FINDS.token(id, 9)
	_check(FINDS.clue(place, 5, market).begins_with(FINDS.FINDS[id]["clue"]), "the clue says what to look for")
	_check(FINDS.look(token, place, 5, market, at + Vector2(9, 0)).is_empty(), "not from far away")
	_check(FINDS.look(FINDS.token(id, 8), place, 5, market, at).is_empty(), "not with yesterday's request")
	_check(FINDS.look("local/nonsense/9", place, 5, market, at).is_empty(), "nor for something else")
	var seeds: int = market.seeds.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0)
	var patch := FINDS.look(token, place, 5, market, at)
	_check(patch.get("local_find") == id and patch.has("market"), "a find is shared with everyone")
	_equal(market.seeds.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0), seeds + 1, "with one seed")
	_check(FINDS.look(token, place, 5, market, at).is_empty(), "once a day")
	_check(FINDS.clue(place, 5, market).begins_with("Found today"), "and the board says so")
	market.nights += 1
	_check(not FINDS.is_found(market, place.id), "the next morning brings another")
	_check(not FINDS.is_found(Market.new(), "alpine"), "nothing is found in a new game")


func _test_tides() -> void:
	var grounds := Market.GROUNDS.SEASIDE
	var before := {}
	var seen := {}
	var repeats := 0
	var extra := 0
	for night in 112:
		var spans: Array[Vector2] = grounds.openings(night)
		_check(spans.size() in [1, 2], "the pools open once or twice on day %d" % night)
		for span in spans:
			_check(grounds.pools_open(night, (span.x + span.y) / 2.0), "and lie open for all of it")
			_check(span.x < 7.0 or not grounds.pools_open(night, span.x - 0.1), "but not before")
		_check(grounds.openings_text(night).begins_with("from ") or grounds.openings_text(night).begins_with("until "), "said in words")
		_check(not grounds.next_opening(night, 12.0).is_empty(), "with the next time known")
		extra += int(grounds.is_extra_low(night))
		var today := {}
		for span in spans:
			var living := {}
			for pool in grounds.POOLS:
				living[grounds.life(night, (span.x + span.y) / 2.0, pool)] = true
			_equal(living.size(), grounds.POOLS, "every pool holds something different")
			var deep := living.keys().filter(func(id: String) -> bool: return id in grounds.DEEP).size()
			if span.y - span.x > 4.0:
				_equal(deep, 2 if grounds.is_extra_low(night) else 0, "deeper animals show at extra low water, day %d" % night)
			seen.merge(living)
			today = living
		repeats += today.keys().filter(func(id: String) -> bool: return before.has(id)).size()
		before = today
	_check(repeats < 112 * 4.6, "the pools change from day to day, %d the same" % repeats)
	_check(extra > 18 and extra < 28, "extra low tides come twice a month, %d days a year" % extra)
	_equal(seen.size(), grounds.LIFE.size() + grounds.DEEP.size(), "a year shows everything")
	_equal(grounds.openings_text(0), "from 7 AM to 10 AM and from 7 PM", "the first day in words")
	for i in 40:
		_check(absf(grounds.rise(i / 4, 6.0 * (i % 4))) <= grounds.TIDE + grounds.SPRING_TIDE, "the sea keeps its bounds")
	_check(not grounds.pools_open(0, 14.7), "high water covers them")
	_equal(Market.GROUNDS.hour_text(14.1), "2 PM", "hours read as people say them")
	_equal(Market.GROUNDS.hour_text(11.8), "12 PM", "noon too")
	for id: String in grounds.LIFE + grounds.DEEP:
		_check(Fauna.KINDS.has(id) and not FINDS.FINDS.has(id), "%s wanders in its pool" % id)


func _test_grounds() -> void:
	var grounds := Market.GROUNDS
	var seaside := grounds.SEASIDE
	var at := func(what: String) -> Vector2: return seaside.SPOTS[what][1]
	var place := Place.find("seaside")
	var market := Market.new()
	var gate := grounds.gate(place, "pools")
	market.coins = 1499
	_check(grounds.act("land/open/pools", place, 1, 8.5, market, gate, true).is_empty(), "a gate waits for the coins")
	market.coins = 5000
	_check(grounds.act("land/open/pools", place, 1, 8.5, market, gate * 0.5, true).is_empty(), "not from far away")
	_check(grounds.act("land/open/pools", place, 1, 8.5, market, gate, false).is_empty(), "nor by a guest who may not spend")
	_check(grounds.act("land/open/beach", place, 1, 8.5, market, gate, true).is_empty(), "the beach is free")
	_check(grounds.act("land/open/moon", place, 1, 8.5, market, gate, true).is_empty(), "nonsense opens nothing")
	_check(grounds.act("land/do/pool/0", place, 1, 8.5, market, at.call("pool/0"), true).is_empty(), "nobody looks past a closed gate")
	_check(not grounds.act("land/open/pools", place, 1, 8.5, market, gate, true).is_empty(), "then it opens")
	_equal(market.coins, 3500, "for its price")
	_check(grounds.act("land/open/pools", place, 1, 8.5, market, gate, true).is_empty(), "and only once")
	_check(grounds.act("land/do/pool/0", place, 1, 14.7, market, at.call("pool/0"), true).is_empty(), "the sea covers the pools")
	var compost := market.compost
	_check(not grounds.act("land/do/pool/3", place, 1, 8.5, market, at.call("pool/3"), true).is_empty(), "loose weed in a pool")
	for i in 6:
		_check(grounds.act("land/do/pool/%d" % i, place, 1, 8.5, market, at.call("pool/%d" % i), true).is_empty(), "but no more in pool %d on this tide" % i)
	_equal(market.compost, compost + 1, "seaweed once for each tide")
	_check(market.finds.is_empty(), "the animals are for the camera")
	_check(seaside.guests(1, market).size() >= 6, "each pool has somebody at home")
	_check(not grounds.act("land/do/pool/0", place, 1, 20.9, market, at.call("pool/0"), true).is_empty(), "the next low tide brings more")
	market.grounds["seaside/lavender"] = true
	market.grounds["seaside/olives"] = true
	_check(not grounds.act("land/do/lavender", place, 40, 10.0, market, at.call("lavender"), true).is_empty(), "lavender in summer")
	_equal(market.count_of("lavender"), seaside.BUNCHES, "goes in the basket")
	_check(not market.harvested.has("lavender"), "but is no harvest of your own")
	_check(grounds.act("land/do/lavender", place, 40, 10.0, market, at.call("lavender"), true).is_empty(), "one bunch a day")
	_check(not grounds.act("land/do/olives", place, 40, 10.0, market, at.call("olives"), true).is_empty(), "prunings in summer")
	_equal(market.materials.get("wood", 0), seaside.PRUNINGS, "give wood")
	market.nights += 1
	_check(not grounds.act("land/do/olives", place, 70, 10.0, market, at.call("olives"), true).is_empty(), "olives in autumn")
	var raw := market.to_dictionary()
	_equal(Market.from_dictionary(raw).grounds, market.grounds, "open gates are saved")
	_equal(Market.from_dictionary(raw).jobs, market.jobs, "with what was done")
	raw.grounds = {"seaside/pools": true, "seaside/moon": true, "alpine/pools": true, "seaside/olives": 3}
	raw.jobs = {"seaside/olives": "yes", "seaside/pool/9": 1, "seaside/pool/2": 4}
	_equal(Market.from_dictionary(raw).grounds, {"seaside/pools": true}, "what does not add up is left out")
	_equal(Market.from_dictionary(raw).jobs, {"seaside/pool/2": 4}, "of both")
	raw.erase("grounds")
	raw.erase("jobs")
	_check(Market.from_dictionary(raw).grounds.is_empty(), "older saves have closed gates")
	# Driftwood lies on the open beach, and never reaches another garden.
	var map := place.map()
	for drift: int in [seaside.DRIFT, seaside.STORM_DRIFT]:
		for day in 6:
			var wilds := WildNodes.new()
			wilds.scatter(map, day + 1, 77, drift)
			var washed := wilds.standing.values().filter(func(node: Dictionary) -> bool: return node.has("drift"))
			_equal(washed.size(), drift, "driftwood on the beach")
			for node: Dictionary in wilds.standing.values():
				_check(map.is_free(node["at"]), "nothing to gather lies behind a gate")
				_check(map.height_at(node["at"].x, node["at"].y) > map.sea + seaside.TIDE, "or under the sea")
	_equal(grounds.drift(Place.find("alpine"), Weather.new(3), 100), 0, "no driftwood in the mountains")


## The tallgrass patches, the creek and the hill of Prairie Rise.
func _test_mossy() -> void:
	var grounds := Market.GROUNDS
	var mossy: Script = grounds.WORK["mossy"]
	var place := Place.find("mossy")
	var market := Market.new()
	market.nights = 3
	market.coins = 5000
	var at := func(what: String) -> Vector2: return mossy.SPOTS[what][1]
	var act := func(what: String, day: int) -> Dictionary: return grounds.act("land/do/" + what, place, day, 9.0, market, at.call(what), true)
	_check(act.call("log/0", 40).is_empty(), "nothing to pick before the glade is open")
	_check(not grounds.act("land/open/glade", place, 40, 9.0, market, grounds.gate(place, "glade"), true).is_empty(), "the glade opens")
	_equal(mossy.log_state(0, 40, market), mossy.Log.RIPE, "one log is ready at once")
	_equal(mossy.log_state(1, 40, market), mossy.Log.GROWING, "and another is on its way")
	_equal(mossy.log_state(2, 40, market), mossy.Log.NONE, "with room for more")
	var coins := market.coins
	_equal(act.call("log/0", 40)["seen"], "oyster_mushroom", "picking fills the journal")
	_equal(market.coins, coins + mossy.PRICE, "and the purse")
	_check(act.call("log/0", 40).is_empty(), "a log rests after picking")
	_check(act.call("log/2", 40).is_empty(), "a new log takes wood")
	market.materials["wood"] = 5
	_check(not act.call("log/2", 40).is_empty(), "with wood it can be started")
	_equal(market.materials["wood"], 5 - mossy.LOG_WOOD, "which uses the wood")
	_check(act.call("log/3", 40).is_empty(), "one new log a day")
	market.nights += mossy.SPAWN_RUN - 1
	_equal(mossy.log_state(2, 60, market), mossy.Log.GROWING, "the spawn takes its time")
	market.nights += 1
	_equal(mossy.log_state(2, 60, market), mossy.Log.RIPE, "and then the log bears")
	_equal(mossy.log_state(2, 100, market), mossy.Log.WAITING, "but not in winter")
	for flush in mossy.FLUSHES - 1:
		_check(not act.call("log/0", 60).is_empty(), "flush %d" % (flush + 2))
		market.nights += mossy.REST
	_equal(mossy.log_state(0, 60, market), mossy.Log.SPENT, "in the end the wood is used up")
	var compost := market.compost
	act.call("log/0", 60)
	_equal(market.compost, compost + mossy.CRUMBS, "and good for compost")
	_equal(mossy.log_state(0, 60, market), mossy.Log.NONE, "which makes room again")
	var copy := Market.new()
	copy.nights = market.nights
	copy.jobs.assign(grounds.known_jobs(market.jobs))
	for log in mossy.LOGS:
		_equal(mossy.log_state(log, 60, copy), mossy.log_state(log, 60, market), "a saved log is the same log")
	# A year shows everyone, and nobody is in two places at once.
	var seen := {}
	for night in YEAR:
		market.nights = night
		for group: Array in [["gully", mossy.GULLY], ["wild", mossy.WILD], ["giant", mossy.NOOKS]]:
			var today: Array = range(group[1]).map(func(i: int) -> String: return mossy.visitor("%s/%d" % [group[0], i], night + 1, market)).filter(func(id: String) -> bool: return id != "")
			_check(not today.is_empty() or group[0] == "giant", "something is in the %s on night %d" % [group[0], night])
			for id: String in today:
				_equal(today.count(id), 1, "%s is in one place" % id)
				seen[id] = true
	_equal(seen.size(), mossy.IN_GULLY.size() + mossy.WILD_ONES.size() + mossy.IN_GIANT.size(), "a year in Mossy Wood shows everyone")


func _test_prairie() -> void:
	var grounds := Market.GROUNDS
	var prairie: Script = grounds.WORK["prairie"]
	var place := Place.find("prairie")
	var market := Market.new()
	market.nights = 100
	var at := func(what: String) -> Vector2: return prairie.SPOTS[what][1]
	var stages := {}
	for i in prairie.PATCHES:
		stages[prairie.stage(i, 40, market)] = true
	_equal(stages.size(), 3, "a first walk shows patches of every age")
	var compost := market.compost
	# Whoever lives there comes first, and then the mowing.
	for step in 2:
		if prairie.prompt("patch/0", 40, 9.0, market) != "Mow this patch":
			_check(not grounds.act("land/do/patch/0", place, 40, 9.0, market, at.call("patch/0"), true).is_empty(), "somebody lives in the tall grass")
	_equal(prairie.prompt("patch/0", 40, 9.0, market), "Mow this patch", "then it can be mown")
	compost = market.compost
	_check(not grounds.act("land/do/patch/0", place, 40, 9.0, market, at.call("patch/0"), true).is_empty(), "and is")
	_equal(market.compost, compost + prairie.HAY, "for hay")
	_equal(prairie.stage(0, 40, market), prairie.Stage.SHORT, "it comes up short")
	_check(range(prairie.PATCHES).all(func(i: int) -> bool: return not prairie.can_tend(i, 40, market)), "one patch a day is enough")
	market.nights += prairie.TO_FLOWERS
	_equal(prairie.stage(0, 40, market), prairie.Stage.FLOWERS, "flowers follow")
	market.nights += prairie.TO_TALL - prairie.TO_FLOWERS
	_equal(prairie.stage(0, 40, market), prairie.Stage.TALL, "and then tall grass again")
	# Patches that nobody has touched grow up too, once somebody has come.
	var fresh := Market.new()
	_check(range(prairie.PATCHES).any(func(i: int) -> bool: return prairie.stage(i, 40, fresh) == prairie.Stage.SHORT), "one patch starts out short")
	prairie.act("creek/0", 40, 9.0, fresh)
	fresh.nights += prairie.TO_TALL
	_check(range(prairie.PATCHES).all(func(i: int) -> bool: return prairie.stage(i, 60, fresh) == prairie.Stage.TALL), "and all of them grow tall in time")
	# Seed sown in winter waits for spring.
	fresh.jobs["prairie/mown/1"] = fresh.nights - 6
	_equal(prairie.stage(1, 90, fresh), prairie.Stage.SHORT, "a mown patch in winter")
	while prairie.prompt("patch/1", 90, 9.0, fresh) != "Sow wildflowers":
		prairie.act("patch/1", 90, 9.0, fresh)
	prairie.act("patch/1", 90, 9.0, fresh)
	_check(prairie.is_sown(1, fresh), "is sown")
	fresh.nights += 10
	_equal(prairie.stage(1, 100, fresh), prairie.Stage.SHORT, "shows seedlings all winter")
	fresh.nights += 13
	_equal(prairie.stage(1, 113, fresh), prairie.Stage.FLOWERS, "and flowers in spring")
	var home: String = prairie.visitor(0, 100, fresh)
	fresh.jobs["prairie/mown/0"] = fresh.nights
	_equal(prairie.visitor(0, 100, fresh), home, "nobody moves out before morning")
	# A year shows everyone, and never the same animal in two patches.
	var seen := {}
	for day in range(1, 113):
		market.nights = 200 + day
		if day % 4 == 0:
			market.jobs["prairie/mown/%d" % (day / 4 % 5)] = market.nights
		var today := []
		for i in prairie.PATCHES:
			var id: String = prairie.visitor(i, day, market)
			if id != "":
				today.append(id)
				_check(FINDS.FINDS[id].seasons.is_empty() or GardenCalendar.season_of(day) in FINDS.FINDS[id].seasons, "%s keeps to its season" % id)
		for i in prairie.CREEK:
			today.append(prairie.by_water(i, day, market))
		for id: String in today:
			_equal(today.count(id), 1, "one %s at a time" % id)
			seen[id] = true
	_equal(seen.size(), 6, "a year shows everything")
	var raw := market.to_dictionary()
	_equal(Market.from_dictionary(raw).jobs, market.jobs, "the mowing is saved")
	market.grounds["prairie/windmill"] = true
	market.nights += 1
	_check(not grounds.act("land/do/windmill", place, 40, 9.0, market, at.call("windmill"), true).is_empty(), "a sunflower in summer")
	_equal(market.count_of("sunflower"), 1, "for the basket")
	_check(grounds.act("land/do/windmill", place, 40, 9.0, market, at.call("windmill"), true).is_empty(), "one a day")


func _test_alpine() -> void:
	var grounds := Market.GROUNDS
	var alpine: Script = grounds.WORK["alpine"]
	var place := Place.find("alpine")
	var market := Market.new()
	market.nights = 3
	market.coins = 9000
	var at := func(what: String) -> Vector2: return alpine.SPOTS[what][1]
	var act := func(what: String, day: int) -> Dictionary: return grounds.act("land/do/" + what, place, day, 9.0, market, at.call(what), true)
	_check(act.call("cairn", 40).is_empty(), "no cairn before the slope is open")
	_check(act.call("skip", 40).is_empty(), "and no lake")
	for ground: String in ["scree", "lake"]:
		_check(not grounds.act("land/open/" + ground, place, 40, 9.0, market, grounds.gate(place, ground), true).is_empty(), ground + " opens")
	# The snow goes from the bottom to the top, and every place flowers in the same order.
	for station: int in alpine.STATIONS:
		var before: int = alpine.Melt.SNOW
		for day in range(1, alpine.FIRST_SNOW + 1):
			var state: int = alpine.melt_state(station, day)
			_check(state == before or state == before + 1, "station %d goes on step by step on day %d" % [station, day])
			before = state
		_check(before >= alpine.Melt.BLOOM, "station %d flowers before the snow comes back" % station)
		_equal(alpine.melt_state(station, alpine.DEEP_SNOW), alpine.Melt.SNOW, "station %d is snowed in" % station)
	_check(alpine.melts_on(4) > alpine.melts_on(0) + 14, "the top flowers weeks after the bottom")
	_check(alpine.snow_line(YEAR + 20) == alpine.snow_line(20), "every year is alike")
	# Ice is for the frozen lake alone.
	for day in range(1, YEAR + 1):
		market.nights = day
		for spot in 3:
			var guest: String = alpine.visitor("lake/%d" % spot, day, market)
			_check(guest == "" or (guest in alpine.ON_ICE) == alpine.is_frozen(day), "%s fits the water on day %d" % [guest, day])
	# Tracks lead to whoever made them.
	_check(alpine.is_deep(100) and not alpine.is_deep(40), "deep snow is for winter")
	for night in 12:
		market.nights = night
		var walker: String = alpine.walker(market)
		_check(walker in alpine.guests(100, market), "the walker itself is about")
		_equal(alpine.visitor("melt/4", 100, market), "", "and nobody stands still for it")
		for station in 3:
			_equal(alpine.visitor("melt/%d" % station, 100, market), alpine.WALKERS[walker], "and the tracks fit")
	# One stone a day, three cairns, and a thank-you for each.
	market.nights = 20
	var coins := market.coins
	_check(not act.call("cairn", 40).is_empty(), "the first stone")
	_check(act.call("cairn", 40).is_empty(), "one stone a day")
	for stone in alpine.CAIRN * alpine.CAIRNS - 1:
		market.nights += 1
		_check(not act.call("cairn", 40).is_empty(), "stone %d" % (stone + 2))
	_equal(market.coins, coins + alpine.THANKS * alpine.CAIRNS, "every cairn is thanked for once")
	market.nights += 1
	_check(act.call("cairn", 40).is_empty(), "three cairns are enough")
	# The frost opens the cleft again after some nights.
	coins = market.coins
	_check(not act.call("cleft", 40).is_empty(), "a crystal at once")
	_equal(market.coins, coins + alpine.QUARTZ_PRICE, "and its price")
	market.nights += alpine.FROST - 1
	_check(act.call("cleft", 40).is_empty(), "the frost takes its time")
	market.nights += 1
	_check(not act.call("cleft", 40).is_empty(), "and opens the rock again")
	# Stones skip as often as anyone likes, and only the best is kept.
	var best := 0
	for throw in 20:
		_check(not act.call("skip", 40).is_empty(), "throw %d" % (throw + 1))
		best = maxi(best, alpine.hops_of(throw + 1))
		_equal(market.jobs["alpine/best"], best, "the best throw is kept")
	_check(act.call("skip", 100)["say"].contains("ice"), "in winter the ice sings")
	_equal(market.jobs["alpine/best"], best, "which is no record")
	var copy := Market.new()
	copy.nights = market.nights
	copy.jobs.assign(grounds.known_jobs(market.jobs))
	_equal(copy.jobs, market.jobs, "a saved mountain is the same mountain")
	# A year shows everything, and nothing is in two places at once.
	var seen := {}
	for night in YEAR:
		market.nights = night
		for group: String in alpine.PLACES:
			var today: Array = range(alpine.PLACES[group]).map(func(i: int) -> String: return alpine.visitor("%s/%d" % [group, i], night + 1, market)).filter(func(id: String) -> bool: return id != "")
			for id: String in today:
				_equal(today.count(id), 1, "%s is in one place" % id)
				seen[id] = true
		for station: int in alpine.STATIONS:
			seen[alpine.visitor("melt/%d" % station, night + 1, market)] = true
	seen.erase("")
	_equal(seen.size(), alpine.ON_SCREE.size() + alpine.AT_LAKE.size() + alpine.ON_ICE.size() + alpine.WALKERS.size() + alpine.FLOWERS.size() - 1, "a year on Alpine Ledge shows everything")
	# The fish are under open water, and never under the ice.
	for day in range(1, YEAR + 1):
		_check(not ("arctic_char" in alpine.guests(day, market) and alpine.is_frozen(day)), "no fish to see under the ice on day %d" % day)


func _test_hollow() -> void:
	var grounds := Market.GROUNDS
	var hollow: Script = grounds.WORK["hollow"]
	var place := Place.find("hollow")
	var market := Market.new()
	market.nights = 3
	market.coins = 9000
	var act := func(what: String, day: int) -> Dictionary:
		return grounds.act("land/do/" + what, place, day, 9.0, market, hollow.SPOTS[what][1], true)
	_check(not act.call("windfall", 70).is_empty(), "the orchard is free")
	_check(act.call("windfall", 70).is_empty(), "once a day")
	_check(act.call("sticks", 70).is_empty(), "no hazel wood before its gate opens")
	_check(act.call("clay", 70).is_empty(), "and no meadow")
	for ground: String in ["wood", "meadow"]:
		_check(not grounds.act("land/open/" + ground, place, 40, 9.0, market, grounds.gate(place, ground), true).is_empty(), ground + " opens")
	# Every fruit tree bears once a year and is pruned at its own time, never both at once.
	for tree: int in hollow.TREES:
		var bears := 0
		var pruned := 0
		for day in range(1, 113):
			bears += int(hollow.has_fruit(tree, day, market))
			pruned += int(hollow.wants_pruning(tree, day, market))
			_check(not (hollow.has_fruit(tree, day, market) and hollow.wants_pruning(tree, day, market)), "fruit or shears, tree %d on day %d" % [tree, day])
			_check(grounds.act("land/do/tree/%d" % tree, place, day, 9.0, Market.new(), hollow.SPOTS["tree/%d" % tree][1], true).is_empty() != (hollow.has_fruit(tree, day, market) or hollow.wants_pruning(tree, day, market)), "tree %d answers on day %d" % [tree, day])
		_check(bears >= 12 and pruned >= 8, "tree %d has time enough for both" % tree)
	for kind: String in ["cherry", "plum"]:
		_check(hollow.PRUNED[kind].y < 85, kind + " is never cut in winter")
	var coins := market.coins
	_check(not act.call("tree/0", 70).is_empty(), "apples")
	_check(act.call("tree/0", 70).is_empty(), "then a rest")
	_equal(market.coins - coins, hollow.PRICES["apple"], "from a wild tree")
	_check(hollow.hint("tree/0", 70, 9.0, market).contains("4 nights"), "it says when to come back")
	_check(hollow.hint("tree/0", 84, 9.0, market).contains("last"), "but promises no fruit after the season")
	market.nights += 20
	var wood: int = market.materials.get("wood", 0)
	_check(not act.call("tree/0", 90).is_empty(), "pruned in winter")
	_equal(market.materials["wood"], wood + 1, "with wood to keep")
	_check(act.call("tree/0", 91).is_empty(), "once a winter")
	market.nights += 86
	coins = market.coins
	_check(not act.call("tree/0", 64).is_empty(), "apples again")
	_equal(market.coins - coins, hollow.PRICES["apple"] + hollow.WELL_KEPT, "and better ones")
	# Hazel: some stools are ready for the first winter, and each needs more than a year to grow back.
	market = Market.new()
	market.nights = 3
	market.coins = 9000
	act = func(what: String, day: int) -> Dictionary:
		return grounds.act("land/do/" + what, place, day, 9.0, market, hollow.SPOTS[what][1], true)
	for ground: String in ["wood", "meadow"]:
		grounds.act("land/open/" + ground, place, 40, 9.0, market, grounds.gate(place, ground), true)
	var cut := []
	for winter in 4:
		market.nights += 112 if winter else 50
		cut.append(0)
		for stool: int in hollow.STOOLS:
			_check(act.call("stool/%d" % stool, 40).is_empty(), "nobody cuts hazel in leaf")
			if not act.call("stool/%d" % stool, 95).is_empty():
				cut[winter] += 1
				_equal(hollow.stool_age(stool, market), 0, "cut to the stump")
				_check(act.call("stool/%d" % stool, 95).is_empty(), "once")
	market.nights = market.jobs["hollow/coppiced/0"] + 95
	_check(hollow.hint("stool/0", 95, 9.0, market).contains("next winter"), "hazel is only ever ready in winter")
	market.nights = market.jobs["hollow/coppiced/0"] + 160
	_check(hollow.hint("stool/0", 90, 9.0, market).contains("10 nights"), "and says how long within one")
	market.nights = 3 + 50 + 3 * 112
	_check(cut.all(func(count: int) -> bool: return count > 0 and count < 6), "some hazel to cut every winter: %s" % str(cut))
	market.nights += hollow.TALL
	coins = market.coins
	var nuts := 0
	for stool: int in hollow.STOOLS:
		nuts += int(not act.call("stool/%d" % stool, 60).is_empty())
	_check(nuts > 0, "nuts in autumn")
	_equal(market.coins, coins + nuts * hollow.NUT_PRICE, "sold")
	# Hay: mown, dried, brought in and grown again, and thicker after a winter under water.
	_check(act.call("hay/0", 20).is_empty(), "too early to mow")
	_check(not act.call("hay/0", 50).is_empty(), "mown")
	_check(act.call("hay/0", 50).is_empty(), "still wet")
	_check(grounds.hint(place, 50, 9.0, market, hollow.SPOTS["hay/0"][1]).contains("2 nights"), "it says how long")
	market.nights += hollow.DRYING
	coins = market.coins
	_check(not act.call("hay/0", 90).is_empty(), "dry hay waits, even into winter")
	_equal(market.coins, coins + hollow.HAY_PRICE, "plain hay")
	_check(act.call("hay/0", 70).is_empty(), "short grass")
	_check(act.call("sluice", 50).is_empty(), "no water over the hay in summer")
	for night in 7:
		_check(not act.call("sluice", 90 + night).is_empty(), "water over the grass")
		_check(act.call("sluice", 90 + night).is_empty(), "once a day")
		_check(hollow.is_under_water(90 + night, market), "it shows")
		market.nights += 1
	_equal(hollow.soaks(market), hollow.MOST_SOAKS, "enough is enough")
	market.nights += 70
	_check(not act.call("hay/0", 48).is_empty(), "the next year's grass")
	market.nights += hollow.DRYING
	coins = market.coins
	act.call("hay/0", 50)
	_equal(market.coins, coins + hollow.HAY_PRICE + hollow.SOAK_PRICE * hollow.MOST_SOAKS, "thick hay")
	market.nights += 42
	_check(not act.call("sluice", 90).is_empty(), "another winter")
	_equal(hollow.soaks(market), 1, "counts from the start")
	_check(not act.call("willow/0", 95).is_empty(), "rods in winter")
	_check(act.call("willow/0", 96).is_empty(), "once")
	_equal(market.materials["willow"], hollow.WITHIES, "willow to weave")
	_check(act.call("willow/1", 50).is_empty(), "not in leaf")
	# Every plant has its day. The animals come and go by themselves, see fauna_tests.gd.
	var met := {}
	for day in range(1, 113):
		market.nights = 400 + day
		for ground: String in ["orchard", "wood", "meadow"]:
			var here := []
			for spot: int in hollow.PLACES:
				var id: String = hollow.visitor("%s/%d" % [ground, spot], day, market)
				if id != "":
					_check(id not in here, "nobody is in two places")
					here.append(id)
					met[id] = true
		_check(not hollow.news(["orchard", "wood", "meadow"], day, market, null).is_empty(), "news on day %d" % day)
	_equal(met.size(), hollow.IN_ORCHARD.size() + hollow.IN_WOOD.size() + hollow.IN_MEADOW.size(), "all of them come by")


func _test_lagoon() -> void:
	var grounds := Market.GROUNDS
	var lagoon: Script = grounds.WORK["lagoon"]
	var place := Place.find("lagoon")
	var market := Market.new()
	market.nights = 3
	market.coins = 9000
	var act := func(what: String, day: int, hour: float) -> Dictionary:
		return grounds.act("land/do/" + what, place, day, hour, market, lagoon.SPOTS[what][1], true)
	_check(not act.call("frame", 40, 9.0).is_empty(), "the reef is free")
	_check(act.call("bank", 40, 9.0).is_empty(), "no mangroves before the boardwalk is open")
	_check(act.call("vine/1", 40, 9.0).is_empty(), "and no vanilla")
	for ground: String in ["mangroves", "vanilla"]:
		_check(not grounds.act("land/open/" + ground, place, 40, 9.0, market, grounds.gate(place, ground), true).is_empty(), ground + " opens")
	# Corals hang on the frame first, two at a time, and then go out onto the bare patches.
	_check(act.call("frame", 40, 9.0).is_empty(), "the frame is full")
	_check(grounds.hint(place, 40, 9.0, market, lagoon.SPOTS["bed/0"][1]).contains("bare patch"), "a patch speaks for itself beside the frame")
	market.nights += lagoon.HANGING - 1
	_check(act.call("bed/0", 40, 9.0).is_empty(), "they hang a while")
	market.nights += 1
	var coins := market.coins
	for bed: int in lagoon.BEDS:
		if not lagoon.is_hanging(market):
			_check(not act.call("frame", 40, 9.0).is_empty(), "the frame is hung again for patch %d" % bed)
			market.nights += lagoon.HANGING
		_equal(lagoon.coral(bed, market), lagoon.Coral.BARE, "patch %d is bare" % bed)
		_check(not act.call("bed/%d" % bed, 40, 9.0).is_empty(), "patch %d gets its coral" % bed)
		_check(act.call("bed/%d" % bed, 40, 9.0).is_empty(), "only once")
		_equal(lagoon.coral(bed, market), lagoon.Coral.YOUNG, "a young one")
	_equal(market.coins, coins + lagoon.REEF_THANKS, "a whole reef is thanked for once")
	_check(act.call("frame", 40, 9.0).is_empty(), "and the frame can rest")
	market.nights += lagoon.SETTLING
	for bed: int in lagoon.BEDS:
		_equal(lagoon.coral(bed, market), lagoon.Coral.GROWN, "patch %d is grown" % bed)
	# The drift line has something every day, by turns.
	for day in 2:
		coins = market.coins
		var wood: int = market.materials.get("wood", 0)
		_check(not act.call("drift", 40, 9.0).is_empty(), "the tide brings something")
		_check(act.call("drift", 40, 9.0).is_empty(), "once a day")
		_equal([market.coins - coins, market.materials.get("wood", 0) - wood],
			[lagoon.DRIFT_COINS, 0] if market.nights % 2 == 0 else [0, lagoon.DRIFT_WOOD], "glass or wood")
		market.nights += 1
	# One mangrove seedling a day, ten in all, and they grow into trees.
	coins = market.coins
	for seedling: int in lagoon.SEEDLINGS:
		_equal(lagoon.mangrove(seedling, market), 0, "no seedling %d yet" % seedling)
		_check(not act.call("bank", 40, 9.0).is_empty(), "seedling %d" % seedling)
		_check(act.call("bank", 40, 9.0).is_empty(), "one a day")
		_equal(lagoon.mangrove(seedling, market), 1, "it stands")
		market.nights += 1
	_equal(market.coins, coins + lagoon.BANK_THANKS, "a full bank is thanked for once")
	_check(act.call("bank", 40, 9.0).is_empty(), "ten are enough")
	market.nights += lagoon.YOUNG_TREE
	_equal(lagoon.mangrove(0, market), 3, "the first is a tree")
	# The water glows after dark, as often as anyone likes.
	_check(act.call("glow", 40, 12.0).is_empty(), "no glow by day")
	_check(not act.call("glow", 40, 21.0).is_empty(), "the water glows")
	_check(act.call("glow", 40, 21.0).has("say"), "and again, for whoever stirs it")
	_equal(market.finds.get("sea_sparkle", 0), 1, "it counts once a night")
	# Vanilla: the pods of the start are ripe by now, and a year of mornings follows.
	coins = market.coins
	_check(lagoon.is_ripe(1, market), "the pods of the start are ripe")
	_check(not act.call("vine/1", 80, 15.0).is_empty(), "they can be picked at any hour")
	_equal(market.coins, coins + 3 * lagoon.POD_PRICE, "three pods, three prices")
	_equal(lagoon.pods(1, market), 0, "the vine is empty")
	market = Market.new()
	market.coins = 9000
	act = func(what: String, day: int, hour: float) -> Dictionary:
		return grounds.act("land/do/" + what, place, day, hour, market, lagoon.SPOTS[what][1], true)
	grounds.act("land/open/vanilla", place, 1, 9.0, market, grounds.gate(place, "vanilla"), true)
	var picked := 0
	for day in range(1, 3 * YEAR + 1):
		market.nights = day - 1
		for vine: int in lagoon.VINES:
			var what := "vine/%d" % vine
			var before: int = lagoon.pods(vine, market)
			var ripe: bool = lagoon.is_ripe(vine, market)
			if not ripe:
				_check(act.call(what, day, 12.5).is_empty(), "no flower after noon on day %d" % day)
			if not act.call(what, day, 8.0).is_empty():
				if ripe:
					picked += 1
					_equal(lagoon.pods(vine, market), 0, "picked on day %d" % day)
				else:
					_check(lagoon.in_flower(day), "day %d is in the flowering season" % day)
					_equal(lagoon.pods(vine, market), before + 1, "one pod for one flower")
					_check(act.call(what, day, 8.0).is_empty(), "one flower a day")
			_check(lagoon.pods(vine, market) <= lagoon.MOST_PODS, "never too many pods")
	_check(picked >= 3 * lagoon.VINES, "every vine bears each year (%d harvests)" % picked)
	var copy := Market.new()
	copy.nights = market.nights
	copy.jobs.assign(grounds.known_jobs(market.jobs))
	_equal(copy.jobs, market.jobs, "a saved lagoon is the same lagoon")
	# A few animals come to the bare reef, and every coral that grows brings more.
	var seen := {}
	var manatees := 0
	market = Market.new()
	for night in YEAR:
		market.nights = night
		var guests: Array[String] = lagoon.guests(night + 1, market)
		manatees += int("manatee" in guests)
		_equal(guests.size() - int("manatee" in guests), lagoon.FIRST_GUESTS, "some life on the reef on night %d" % night)
		for id in guests:
			seen[id] = true
	_equal(seen.size(), lagoon.ON_REEF.size() + 1, "a year on Lagoon Isle shows everyone")
	_check(manatees > YEAR / 5 and manatees < YEAR / 2, "the manatee comes on some days, %d a year" % manatees)
	for bed: int in lagoon.BEDS:
		market.jobs["lagoon/bed/%d" % bed] = 0
	_check(lagoon.guests(YEAR, market).size() >= lagoon.ON_REEF.size(), "a full reef has them all")


func _test_records() -> void:
	var market := Market.new()
	market.finds = {"mermaids_purse": 3}
	market.finds_seen = {"seaside": 12}
	var raw := market.to_dictionary()
	_equal(Market.from_dictionary(raw).finds, market.finds, "finds are saved")
	_equal(Market.from_dictionary(raw).finds_seen, market.finds_seen, "with the night")
	raw.finds = {"mermaids_purse": -1, "unicorn": 2, "thrift": 1}
	raw.finds_seen = {"moon": 4}
	_equal(Market.from_dictionary(raw).finds, {"thrift": 1}, "what does not add up is left out")
	_check(Market.from_dictionary(raw).finds_seen.is_empty(), "unknown gardens too")
	raw.erase("finds")
	raw.erase("finds_seen")
	_check(Market.from_dictionary(raw).finds.is_empty(), "older saves have an empty page")


func _planted(growth: float) -> Garden:
	var garden := Garden.new()
	garden.welcome(Species.find("tomato"))
	for id in garden.plants:
		garden.plants[id]["growth"] = growth
	return garden


func _test_away_growth() -> void:
	var weather := Weather.new(7)
	var garden := _planted(10.0)
	var id: int = garden.plants.keys()[0]
	var soil := garden.soil.duplicate(true)
	var nights := garden.market.nights
	for day in range(40, 50):
		AWAY.grow(garden, weather.on(day), weather.on(day + 1))
	var grown: float = garden.plants[id]["growth"] - 10.0
	_check(grown > 4.0 and grown < 8.0, "ten summer nights alone add %.1f days" % grown)
	_equal(garden.soil, soil, "the soil stays as it was left")
	_equal(garden.market.nights, nights, "and the market does not count the nights twice")
	# Right through autumn frosts and winter.
	for day in range(50, 112):
		AWAY.grow(garden, weather.on(day), weather.on(day + 1))
	_check(garden.stage_of(id) != Garden.Stage.SPENT and garden.plants[id]["frosted"] == 0, "nothing freezes while everyone is away")
	var ripe := _planted(float(Species.find("tomato").days))
	id = ripe.plants.keys()[0]
	var before := ripe.plants[id].duplicate()
	for day in range(40, 100):
		AWAY.grow(ripe, weather.on(day), weather.on(day + 1))
	_equal(ripe.plants[id]["waited"], 60, "the nights a ripe plant waits are counted")
	before["waited"] = 60
	_equal(ripe.plants[id], before, "ripe tomatoes wait to be picked")
	_test_visits(weather)
	_test_new_year(weather)
	# Every plant in the game can spend a year alone.
	for species in Species.all():
		var alone := Garden.new()
		alone.market.coins = 1 << 20
		alone.welcome(species)
		for day in range(1, YEAR + 1):
			AWAY.grow(alone, weather.on(day), weather.on(day + 1))
		_check(alone.plants.values().all(func(plant: Dictionary) -> bool: return not plant["ended"]), "%s survives a year alone" % species.id)
		_check(Garden.from_dictionary(alone.to_dictionary()) != null, "%s can be saved after it" % species.id)


## Looking after a garden earlier in the day is worth it.
func _test_visits(weather: Weather) -> void:
	var grown := {}
	for care: String in ["left", "visited", "watered"]:
		var garden := _planted(10.0)
		var id: int = garden.plants.keys()[0]
		for square in garden.soil:
			garden.soil[square]["moisture"] = 0.75 if care == "watered" else 0.0
			garden.soil[square]["nutrients"] = 1.0
		garden.plants[id].merge({"bruised": 3, "bent": 3, "frosted": 3}, true)
		for day in range(40, 44):
			AWAY.grow(garden, weather.on(day), weather.on(day + 1), care != "left")
		grown[care] = garden.plants[id]["growth"]
		_check(garden.plants[id]["bruised"] + garden.plants[id]["bent"] + garden.plants[id]["frosted"] == 0, "marks grow out while everyone is away")
	var soaked := {}
	for was_visited: bool in [false, true]:
		var garden := _planted(10.0)
		for square in garden.soil:
			garden.soil[square]["moisture"] = 0.1
		var rainy := DayWeather.usual(40)
		rainy.kind = DayWeather.Kind.RAIN
		AWAY.grow(garden, rainy, DayWeather.usual(41), was_visited)
		soaked[was_visited] = garden.soil[garden.soil.keys()[0]]["moisture"]
	_check(soaked[true] > 0.5 and is_equal_approx(soaked[false], 0.1), "rain still to come reaches a garden visited that day: %s" % soaked)
	_equal(grown["visited"], grown["left"], "a visit without care does no harm")
	_check(grown["watered"] > grown["left"], "care on a visit makes plants grow better")


## Plants set too close grow worse while everyone is away too.
func _test_crowded_while_away() -> void:
	var radish := Species.find("radish")
	var middle := Vector2(Layout.FIRST_BED.position) + Vector2(3.0, 1.5)
	var grown := {}
	for share: float in [1.0, 0.55]:
		var garden := Garden.new()
		garden.market.seeds["radish"] = 9
		for step in [0.0, 1.0, -1.0]:
			var spot := middle + Vector2(step * radish.spacing * share, 0.0)
			garden.use(Garden.Tool.SHOVEL, spot)
			garden.use(Garden.Tool.TROWEL, spot, "radish")
			garden.plants[garden.plant_at(spot)]["growth"] = 5.0
		AWAY.grow(garden, DayWeather.usual(30), DayWeather.usual(31))
		grown[share] = garden.plants[garden.plant_at(middle)]["growth"]
	_check(grown[0.55] < grown[1.0] and grown[0.55] > 5.0, "crowding counts while away: %s" % grown)


## A crop that waited over New Year still belongs to the old one, so the next is not lost.
func _test_new_year(weather: Weather) -> void:
	for title: String in ["strawberry", "lavender", "peony"]:
		var species := Species.find(title)
		var garden := Garden.new()
		garden.market.coins = 1 << 20
		garden.welcome(species)
		var id: int = garden.plants.keys()[0]
		garden.plants[id].merge({"growth": float(species.days), "waited": 60}, true)
		Garden.finish_year(species, garden.plants[id], YEAR + 5)
		_equal(garden.plants[id]["cropped"], 1, "%s ripened in the first year" % title)
		_equal(garden.plants[id]["waited"], 0, "%s starts afresh" % title)


func _go(to: String) -> void:
	Session.suggest_trip(to)
	Session._process(Session.TRIP_CURTAIN + 0.1)
	_equal(Place.here.id, to, "travel to " + to)


func _test_mornings() -> void:
	_forget()
	Session.start_solo(GnomeProfile.create("Moss", 0))
	Session.keep_garden_at(SAVE_PATH)
	Session.garden.market.coins = 30000
	for id: String in ["seaside", "mossy"]:
		Session.trade("garden", id)
	Session.clock.day = 3
	Session.garden.current_day = 3
	_go("seaside")
	Session.skip_hours(20.0)
	_go(Place.HOME)
	_equal(Session.clock.day, 4, "the first week moves on with everyone")
	Session.clock.day = 12
	Session.garden.current_day = 12
	_go("seaside")
	_go("mossy")
	var nights := Session.garden.market.nights
	Session.skip_hours(20.0)
	_equal(Session.garden.market.nights, nights + 1, "one night")
	_equal(Session.clock.day, 13, "and one date for every garden")
	for id: String in ["hollow", "seaside"]:
		_check(TravelCard.find_text(Place.find(id)) != "", "the Mole Road has news of " + id)
	_check(Session.outing_clue() != "" and not Session.is_outing_done(), "and there is something here")
	# Look, travel and come back the same day.
	var market := Session.garden.market
	var id := FINDS.on("mossy", Session.clock.day, market.nights)
	Session.discover(FINDS.token(id, market.nights), FINDS.spot(Place.here, id, market.nights))
	_check(Session.is_outing_done() and market.finds.get(id) == 1, "found")
	Session.skip_hours(2.0)
	var hour := Session.clock.hour
	_go("seaside")
	_check(absf(Session.clock.hour - hour) < 0.1, "the clock goes on, at %.2f" % Session.clock.hour)
	_check(Session.visits["mossy"]["find"].begins_with("Found today"), "the wood remembers")
	_check(not Session.is_outing_done(), "the seaside still has its own")
	Session.leave()
	Session.start_solo(GnomeProfile.create("Moss", 0))
	Session.keep_garden_at(SAVE_PATH)
	_equal(Place.here.id, "seaside", "opens where it was left")
	_equal(Session.garden.market.finds.get(id), 1, "with the find in the journal")
	_go("mossy")
	_check(Session.is_outing_done(), "and still found today")
	Session.leave()
	_forget()


func _forget() -> void:
	for path: String in [SAVE_PATH, SAVE_PATH + ".old"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
