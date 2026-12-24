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


func _test_records() -> void:
	var market := Market.new()
	market.finds = {"limpet": 3}
	market.finds_seen = {"seaside": 12}
	var raw := market.to_dictionary()
	_equal(Market.from_dictionary(raw).finds, market.finds, "finds are saved")
	_equal(Market.from_dictionary(raw).finds_seen, market.finds_seen, "with the night")
	raw.finds = {"limpet": -1, "unicorn": 2, "thrift": 1}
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
	Session.start_solo(GnomeProfile.create("Moss", 0, 0))
	Session.keep_garden_at(SAVE_PATH)
	Session.garden.market.coins = 30000
	for id: String in ["seaside", "mossy"]:
		Session.trade("garden", id)
	Session.clock.day = 3
	Session.garden.current_day = 3
	_go("seaside")
	Session.skip_hours(20.0)
	_equal(Session.visits["hollow"]["day"], 3, "the first week at home waits")
	_go(Place.HOME)
	Session.clock.day = 12
	Session.garden.current_day = 12
	_go("seaside")
	var seaside_day := Session.clock.day
	_go("mossy")
	var nights := Session.garden.market.nights
	Session.skip_hours(20.0)
	_equal(Session.garden.market.nights, nights + 1, "one night")
	_equal(Session.visits["hollow"]["day"], 13, "one sleep moves Cottage Hollow on")
	_equal(Session.visits["seaside"]["day"], seaside_day + 1, "and the seaside")
	for id: String in ["hollow", "seaside"]:
		_check(TravelCard.find_text(Place.find(id)) != "", "the Mole Road has news of " + id)
	_check(Session.outing_clue() != "" and not Session.is_outing_done(), "and there is something here")
	# Look, travel and come back the same day.
	var market := Session.garden.market
	var id := FINDS.on("mossy", Session.clock.day, market.nights)
	Session.discover(FINDS.token(id, market.nights), FINDS.spot(Place.here, id, market.nights))
	_check(Session.is_outing_done() and market.finds.get(id) == 1, "found")
	_go("seaside")
	_equal(Session.clock.hour, DayClock.DAY_START_HOUR, "every garden starts its morning")
	_check(Session.visits["mossy"]["find"].begins_with("Found today"), "the wood remembers")
	_check(not Session.is_outing_done(), "the seaside still has its own")
	Session.leave()
	Session.start_solo(GnomeProfile.create("Moss", 0, 0))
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
