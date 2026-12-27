extends Node
## Checks the six gardens: their land, climate, prices, and the journeys between them. Run
## with tests/run.sh. "walk hollow seaside" walks those maps instead, and "walk" walks them all.

const SAVE_PATH := "user://place_test.save"
const YEARS := 3
## Things on the map keep this far from where gnomes walk and stand.
const ELBOW_ROOM := 1.0

var _failures := 0
var _checks := 0


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	if "walk" in words:
		for place in Place.all():
			if words.size() > 1 and place.id not in words:
				continue
			await _test_walking(place)
	else:
		_test_minimaps()
		for place in Place.all():
			Place.here = place
			_test_land(place)
			_test_weather(place)
			_test_what_suits_it(place)
			_test_welcome(place)
			_test_nodes(place)
		Place.here = Place.find(Place.HOME)
		_test_seed_labels()
		_test_glass()
		_test_buying()
		_test_travel()
		_test_daily_fishing()
		_test_older_save()
		_test_separate_dates()
		_test_agreeing()
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAILED: ", what)


func _equal(actual: Variant, expected: Variant, what: String) -> void:
	_check(actual == expected, "%s: expected %s, got %s" % [what, expected, actual])


## Every garden has room for a full set of resource nodes, day after day.
func _test_nodes(place: Place) -> void:
	var map := place.map()
	var landmarks := WildNodes.landmarks_of(map)
	var full := RawMaterial.found_in("").size() * WildNodes.OF_EACH + WildNodes.EXTRA + (0 if place.id == Place.HOME else WildNodes.LOCAL)
	var wilds := WildNodes.new()
	var on_beach := 0
	for night in 40:
		wilds.scatter(map, night + 1, 99)
		_equal(wilds.standing.size(), full, "%s has all its nodes on night %d" % [place.title, night])
		for id in wilds.standing:
			var at: Vector2 = wilds.standing[id]["at"]
			var height := map.height_at(at.x, at.y) - map.sea
			if wilds.standing[id]["kind"] == "shells" and at.length() < map.reach_towards(at.angle()) - 1.0 and height >= WildNodes.STRAND_LOW and height <= MapData.BEACH + 0.1:
				# On the beach, above the highest tide.
				on_beach += 1
				continue
			if not WildNodes.is_open(map, landmarks, at) or at.length() > map.reach_towards(at.angle()) - WildNodes.FROM_EDGE + 0.6:
				_check(false, "%s keeps %s clear" % [place.title, at])
	if place.id == "seaside":
		_check(on_beach >= 100, "nearly all the shells lie on the beach, %d of 120" % on_beach)
	_check(not wilds.standing.has(0), "0 stands for no node")


func _test_seed_labels() -> void:
	var view := GardenView.new()
	for species in Species.all():
		var root := Node3D.new()
		view._add_seed_mound(root, species)
		var post := root.get_child(0) as MeshInstance3D
		_equal(post.mesh, GardenKit.mesh(GardenView.SEED_LABEL), "shared marker for " + species.id)
		var paint := post.material_override as ShaderMaterial
		var image: Texture2D = paint.get_shader_parameter("illustration")
		_check(image != null and image.get_width() > 0, "painted illustration for " + species.id)
		root.free()
	view.free()


func _test_minimaps() -> void:
	const Map := preload("res://src/ui/garden_map.gd")
	var page := preload("res://src/ui/map_page.gd").new()
	add_child(page)
	var chart := page.chart
	chart.size = Vector2(600, 504)
	_equal(chart.project(Vector2.ZERO), Vector2(300, 252), "the lawn is centered on a wide page")
	_equal(chart.project(Vector2(10, -10)), Vector2(330, 222), "north is up and east is right at the same scale")
	var here := Place.here
	var art := []
	for place in Place.all():
		var before := place._map
		page.show_garden(place)
		_equal(chart.preview, place, "preview " + place.title)
		_equal(Place.here, here, "browsing the map keeps everyone in their garden")
		_equal(place._map, before, "the preview does not build terrain for " + place.title)
		var paper: Texture2D = Map.PAPER[place.id]
		_check(paper.get_size() == Map.RIM.get_size() and not paper in art, place.title + " has its own map inside the rim")
		art.append(paper)
		var market := Market.new()
		for id: String in place.land.grounds:
			var ground: Dictionary = place.land.grounds[id]
			if not ground.has("gate"):
				continue
			var at := Market.GROUNDS.gate(place, id)
			_check(Map.locked_gates(place, market).has(at), "the map marks the gate to " + id)
			market.grounds[Market.GROUNDS.key(place, id)] = true
			_check(not Map.locked_gates(place, market).has(at), "opening " + id + " removes its lock")
		_check(Map.locked_gates(place, market).is_empty(), place.title + " has no locks left on side gates")
	page.free()


func _test_land(place: Place) -> void:
	var map := place.map()
	for id in map.stalls:
		var house := map.homes[id]
		var porch := map.porch(id)
		_check(house.distance_to(map.market) > 15.0, id + " lives beyond the market in " + place.id)
		_check(map.is_dry(porch) and map.path_distance(porch) < 0.1, id + " has a dry path home in " + place.id)
		for other in map.homes:
			if other != id:
				_check(house.distance_to(map.homes[other]) > 18.0, "each neighbor has a separate house")
	for corner: Vector2 in [Vector2.ZERO, MapData.GARDEN_HALF, -MapData.GARDEN_HALF]:
		_equal(map.height_at(corner.x, corner.y), 0.0, "%s has a flat lawn at %s" % [place.id, corner])
	_check(map.height_at(map.pond.x, map.pond.y) < MapData.WATER_LEVEL, "%s has water in its pond" % place.id)
	_check(map.path_distance(Vector2.ZERO) > 5.0, "%s has no path across the garden" % place.id)
	_equal(MapData.new(place.land).heights, map.heights, "%s is the same on every computer" % place.id)
	var spots := {"door": map.door, "tunnel": map.tunnel_stand, "start": map.spawn}
	for id in map.stalls:
		spots[id] = map.stalls[id]
	for spot: String in spots:
		var at: Vector2 = spots[spot]
		_check(map.is_dry(at), "%s: the %s is on dry land" % [place.id, spot])
		_check(map.path_distance(at) < 3.0, "%s: a path leads to the %s, %.1f away" % [place.id, spot, map.path_distance(at)])
	for tree: Array in place.land["trees"]:
		var at := MapData.point_of(tree)
		_check(map.path_distance(at) > ELBOW_ROOM and MapData.garden_distance(at) > ELBOW_ROOM and map.pond_distance(at) > 0.5
			and at.distance_to(map.cottage) > MapData.COTTAGE_RADIUS and at.distance_to(map.tunnel) > 3.5, "%s: the tree at %s is out of the way" % [place.id, at])


func _test_weather(place: Place) -> void:
	var climate := place.climate
	var kinds := {}
	for weather_seed: int in [3, 8, 21]:
		var weather := Weather.new(weather_seed, climate)
		for day in range(1, YEARS * GardenCalendar.DAYS_PER_YEAR + 1):
			var today := weather.on(day)
			var day_of_year := (day - 1) % GardenCalendar.DAYS_PER_YEAR + 1
			kinds[today.kind] = kinds.get(today.kind, 0) + 1
			if today.has_frost() and day_of_year > climate.last_frost and day_of_year < climate.first_frost:
				_check(false, "%s has no frost on day %d" % [place.id, day_of_year])
			if today.has_hard_frost() and day_of_year > climate.last_hard_frost and day_of_year < climate.first_frost:
				_check(false, "%s has no hard frost on day %d" % [place.id, day_of_year])
		_check(weather.on(1).kind == DayWeather.Kind.SUN, "%s begins gently" % place.id)
		_equal(weather.on(3).kind, DayWeather.Kind.RAIN, "%s soon shows what rain is for" % place.id)
	_check(kinds.has(DayWeather.Kind.SNOW) == (climate.has_frost()), "%s has snow only where it freezes" % place.id)
	_check(kinds.has(DayWeather.Kind.HAIL) == (not climate.hail.is_empty()), "%s has hail as planned" % place.id)


## The plants a garden is known for grow there outdoors, with only water and food.
func _test_what_suits_it(place: Place) -> void:
	for species_id in place.show:
		var species := Species.find(species_id)
		_check(not place.climate.needs_glass(species), "%s lives outdoors at %s" % [species_id, place.id])
		var day := 1
		while not GardenWords.is_good_to_plant(species, day) and day < 1 + GardenCalendar.DAYS_PER_YEAR:
			day += 1
		_check(GardenWords.is_good_to_plant(species, day), "%s has a good time to plant %s" % [place.id, species_id])
		var garden := Garden.new()
		garden.current_day = day
		garden.market.coins = 100000
		garden.market.seeds[species_id] = 9
		garden.build("raised_bed", Vector2i(0, 0), Vector2i(2, 2))
		for square: Vector2i in garden.soil:
			garden.soil[square]["nutrients"] = 1.0
		garden.use(Garden.Tool.SHOVEL, Vector2(0.25, 0.25))
		garden.use(Garden.Tool.TROWEL, Vector2(0.25, 0.25), species_id)
		if not species.supports.is_empty():
			garden.build(species.supports[0], Vector2i(0, 0), Vector2i(0, 0))
		var plant: int = garden.plants.keys()[0]
		var weather := Weather.new(5, place.climate)
		var last := day + 5 * GardenCalendar.DAYS_PER_YEAR
		while garden.plants.has(plant) and not garden.is_ready(plant) and garden.stage_of(plant) != Garden.Stage.SPENT and day < last:
			for square: Vector2i in garden.soil:
				garden.soil[square]["moisture"] = 0.95
				garden.soil[square]["nutrients"] = 1.0
			garden.pass_night(weather.on(day), weather.on(day + 1))
			day += 1
		_check(garden.plants.has(plant) and garden.is_ready(plant), "%s ripens outdoors at %s" % [species_id, place.id])


## The young plants a new garden starts with come through their first year with water.
func _test_welcome(place: Place) -> void:
	if place.welcome == "":
		return
	# The group can arrive at any time of the year.
	for arrival in range(8, 8 + GardenCalendar.DAYS_PER_YEAR, 7):
		_test_welcome_on(place, arrival)


func _test_welcome_on(place: Place, arrival: int) -> void:
	var garden := Garden.new()
	var weather := Weather.new(5, place.climate)
	garden.welcome(Species.find(place.welcome), weather.on(arrival))
	_equal(garden.plants.size(), Garden.welcome_count(Species.find(place.welcome)), "%s has a welcome waiting" % place.id)
	_check(garden.offer(Garden.Tool.SHOVEL, Vector2(Layout.FIRST_BED.position) + Vector2(0.25, 2.25), "radish")["can"], "with room to plant more")
	for day in range(arrival, arrival + GardenCalendar.DAYS_PER_YEAR):
		for square: Vector2i in garden.soil:
			garden.soil[square]["moisture"] = maxf(garden.soil[square]["moisture"], 0.7)
		garden.pass_night(weather.on(day), weather.on(day + 1))
	_equal(garden.plants.size(), Garden.welcome_count(Species.find(place.welcome)), "%s keeps its welcome plants for a year from day %d" % [place.id, arrival])
	_check(garden.plants.keys().all(func(id: int) -> bool: return garden.stage_of(id) != Garden.Stage.SPENT), "%s: and they are well, from day %d" % [place.id, arrival])


func _test_glass() -> void:
	var lagoon := Place.find("lagoon").climate
	for species in Species.all():
		if species.wants_glass:
			_check(Place.find(Place.HOME).climate.needs_glass(species), "%s needs glass at home" % species.id)
			_check(not lagoon.needs_glass(species), "%s lives outdoors on the island" % species.id)
			_check(GardenWords.facts(species).contains("Lagoon Isle"), "and the journal says so")
		_check(species.wants_glass or not lagoon.needs_glass(species), "%s never needs glass" % species.id)
	_check(not Place.find("seaside").climate.needs_glass(Species.find("meyer_lemon")), "lemons live outdoors by the sea")
	_check(Place.find("seaside").climate.needs_glass(Species.find("cacao")), "but cacao does not")


func _test_buying() -> void:
	var market := Market.new()
	var prairie := Place.find("prairie")
	market.coins = prairie.cost - 1
	_equal(market.trade("garden", "prairie", 1), "", "a garden has to be paid for")
	market.coins = prairie.cost + 5
	_check(market.trade("garden", "prairie", 1).contains("Prairie Rise"), "then the way is open")
	_equal(market.coins, 5, "for its price")
	market.coins = 100000
	_equal(market.trade("garden", "prairie", 1), "", "nobody pays twice")
	_equal(market.trade("garden", "moon", 1), "", "or for somewhere that is not there")
	market.nights = 40
	var copy := Market.from_dictionary(market.to_dictionary())
	_check(copy.gardens.has("prairie") and copy.gardens.has(Place.HOME), "opened gardens are saved")
	_equal(copy.nights, 40, "and so is the time neighbors count by")


func _test_travel() -> void:
	_remove_saves()
	Session.start_solo(GnomeProfile.create("Moss", 0))
	Session.keep_garden_at(SAVE_PATH)
	var bed := Session.garden.layout.beds()[0]
	var spot := Vector2(Session.garden.layout.area_of(bed).position) + Vector2.ONE * 0.25
	for tool: Garden.Tool in [Garden.Tool.SHOVEL, Garden.Tool.TROWEL]:
		Session.use_tool(tool, spot, "radish")
	_equal(Session.garden.plants.size(), 1, "a radish grows at home")
	Session.clock.day = 9
	Session.clock.hour = 13.0
	Session.suggest_trip("alpine")
	_check(Session.trip.is_empty(), "nobody travels to a garden that is not open")
	Session.garden.market.coins = 25000
	Session.trade("garden", "alpine")
	Session.trade("garden", "lagoon")
	Session.suggest_trip("alpine")
	Session._process(Session.TRIP_CURTAIN + 0.1)
	var left := Session.garden.market.coins
	_equal(Place.here.id, "alpine", "alone, one word is enough to travel")
	_check(Session.clock.day == 9 and absf(Session.clock.hour - 13.0) < 0.1, "a new garden shares the date and time")
	_check(GardenWords.arrival_notes(Place.here, Session.garden, Session.today())[0].begins_with("The moles"), "and introduces itself")
	_check(Session.garden.plants.size() == 3 and Session.garden.layout.beds().size() == 1, "with one bed, and three young plants in it")
	_equal(Session.weather.climate, Place.find("alpine").climate, "under its own sky")
	_equal(Session.visits["hollow"]["plants"], 1, "the radish at home is not forgotten")
	Session.garden.market.coins -= 100
	Session.skip_hours(20.0)
	Session.skip_hours(20.0)
	var alpine_day := Session.clock.day
	_equal(alpine_day, 11, "days pass here")
	Session.leave()
	_equal(Place.here.id, Place.HOME, "leaving forgets where everyone was")

	Session.start_solo(GnomeProfile.create("Moss", 0))
	Session.keep_garden_at(SAVE_PATH)
	_equal(Place.here.id, "alpine", "a saved game opens where it was left")
	_equal(Session.clock.day, alpine_day, "on the same day")
	Session.suggest_trip(Place.HOME)
	Session._process(Session.TRIP_CURTAIN + 0.1)
	_equal(Place.here.id, Place.HOME, "and everyone can go home again")
	_equal(Session.clock.day, 11, "where the same two nights have passed")
	_check(absf(Session.clock.hour - DayClock.DAY_START_HOUR) < 0.1, "and it is morning, at %.2f" % Session.clock.hour)
	_equal(Session.garden.plants.size(), 1, "and the radish is still there")
	_equal(Session.garden.market.coins, left - 100, "with one purse for every garden")
	_check(Session.garden.market.gardens.has("lagoon"), "and the way to the others open")
	Session.skip_hours(5.0)
	Session.suggest_trip("alpine")
	Session._process(Session.TRIP_CURTAIN + 0.1)
	_check(Session.clock.day == 11 and absf(Session.clock.hour - DayClock.DAY_START_HOUR - 5.0) < 0.1, "travel does not turn back the clock, at %.2f" % Session.clock.hour)
	_check(GardenWords.arrival_notes(Place.here, Session.garden, Session.today())[0].begins_with("Nothing has wilted"), "and a garden introduces itself once")
	Session.leave()
	_remove_saves()


## With seed 1 the first two mornings at home both have a spot.
func _test_daily_fishing() -> void:
	_remove_saves()
	var profile := GnomeProfile.create("Moss", 0)
	Session.start_solo(profile)
	Session.keep_garden_at(SAVE_PATH)
	Session.weather = Weather.new(1)
	var map := Place.here.map()
	var out := map.fish_point - map.fishing_bank
	var pose := {"position": map.on_ground(map.fishing_bank), "yaw": atan2(-out.x, -out.y), "tool": Garden.Tool.ROD}
	Session.send_pose(pose)
	Session.fish()
	Session._tick_fishing(4.1)
	Session.fish()
	_check(Session.garden.fished_on == 1 and not Session.has_fish_point(), "catch clears today's spot at home")
	Session.garden.market.gardens["alpine"] = true
	Session.suggest_trip("alpine")
	Session._process(Session.TRIP_CURTAIN + 0.1)
	Session.weather = Weather.new(1, Place.here.climate)
	_check(Session.has_fish_point(), "another pond can still have a spot that day")
	Session.leave()
	Session.start_solo(profile)
	Session.keep_garden_at(SAVE_PATH)
	_check(Session.has_fish_point(), "an unused spot survives loading")
	Session.suggest_trip(Place.HOME)
	Session._process(Session.TRIP_CURTAIN + 0.1)
	_check(not Session.has_fish_point(), "revisiting the first pond cannot renew the catch")
	Session.skip_hours(24.0)
	_check(Session.has_fish_point(), "the next morning gets a fresh roll")
	Session.send_pose(pose)
	Session.fish()
	_equal(Session.cork, Session.FloatState.WAITING, "the new spot accepts a cast")
	Session.skip_hours(24.0)
	_check(Session.cork == Session.FloatState.IDLE and Session.angler == 0, "a cast cannot run into the next day")
	Session.leave()
	_remove_saves()


## Gardens saved when each had a date of its own catch up with the furthest.
func _test_separate_dates() -> void:
	for inside: String in ["hollow", "alpine"]:
		_remove_saves()
		var gardens := {}
		for id: String in ["hollow", "alpine"]:
			var garden := Garden.new()
			garden.welcome(Species.find("radish"), DayWeather.usual(40 if id == "hollow" else 25))
			gardens[id] = {"garden": garden.to_dictionary(), "day": garden.current_day, "hour": 9.0 if id == inside else 20.0, "weather": 77}
		var away := "alpine" if inside == "hollow" else "hollow"
		gardens[away]["garden"].erase("market")
		gardens[inside]["garden"]["market"].erase("left_on")
		gardens[inside]["garden"]["market"]["gardens"] = {"hollow": true, "alpine": true}
		var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		file.store_var(gardens[inside].merged({"version": 3, "place": inside, "others": {away: gardens[away]}}))
		file.close()
		Session.start_solo(GnomeProfile.create("Moss", 0))
		_check(Session.keep_garden_at(SAVE_PATH), "a save with two dates opens")
		_equal(Place.here.id, inside, "where it was left")
		_check(Session.clock.day == 40 and is_equal_approx(Session.clock.hour, 9.0), "on the later date, at the hour of the garden it was left in")
		_check(inside == "hollow" or Session._others["hollow"]["garden"].outing.day == 40, "Cottage Hollow has something to find")
		var before := Session.garden
		Session.suggest_trip(away)
		Session._process(Session.TRIP_CURTAIN + 0.1)
		_equal(Session.clock.day, 40, "and the other garden has the same date")
		var alpine := Session.garden if inside == "hollow" else before
		var home := before if inside == "hollow" else Session.garden
		_check(alpine.plants.values().all(func(plant: Dictionary) -> bool: return plant["growth"] >= Species.find("radish").days), "radishes ripen in the nights that are caught up")
		_check(home.plants.values().all(func(plant: Dictionary) -> bool: return plant["growth"] == Species.find("radish").days * 0.5), "and the furthest garden is as it was")
		_check(GardenWords.arrival_notes(Place.here, Session.garden, Session.today())[0].begins_with("Nothing has wilted"), "a garden from before does not introduce itself again")
		Session.save_garden()
		var again := GardenStore.open(SAVE_PATH)
		_check(again["day"] == 40 and not again["caught_up"] and again["others"].has(inside), "and it saves again")
		Session.leave()
	_remove_saves()


## Gardens saved before there were others open at Cottage Hollow.
func _test_older_save() -> void:
	var garden := Garden.new()
	garden.current_day = 30
	var raw := garden.to_dictionary()
	raw["market"].erase("gardens")
	raw["market"].erase("nights")
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_var({"version": 1, "day": 30, "hour": 9.0, "weather": 77, "garden": raw})
	file.close()
	var saved := GardenStore.open(SAVE_PATH)
	_equal(saved.get("day"), 30, "an older save opens")
	_equal(saved["place"].id, Place.HOME, "at Cottage Hollow")
	_equal(saved["garden"].market.nights, 30, "and neighbors keep their sense of time")
	_remove_saves()


## With friends about, everyone has to say yes.
func _test_agreeing() -> void:
	Session.start_solo(GnomeProfile.create("Moss", 0))
	Session.roster[77] = GnomeProfile.create("Bram", 1)
	Session.garden.market.gardens["mossy"] = true
	# Bram is not really connected, so only look at what the host decides.
	Session.trip = {"to": "mossy", "by": 1, "agreed": {1: true}}
	_check(Session.is_asked_along(77) and not Session.is_asked_along(1), "a friend is asked along")
	Session.roster.erase(77)
	Session.answer_trip(false)
	_check(Session.trip.is_empty(), "anyone can call it off")
	Session._process(Session.TRIP_CURTAIN + 0.1)
	_equal(Place.here.id, Place.HOME, "and then nobody goes anywhere")
	Session.leave()


func _check_scenery(world: World, map: MapData) -> void:
	var creatures := world._scenery._visitors
	creatures.set_weather(0.0, 72.0, 0.0)
	_check(not creatures._snail.visible and not creatures._fliers[0].visible, "shelter bees wait for a home")
	creatures.set_weather(0.0, 60.0, 0.7)
	_check(not creatures._fliers[1].visible and creatures._snail.visible, "snail comes out in rain")
	_check(creatures._snail.position.distance_to(map.on_ground(map.door)) < 2.6 and creatures._snail.position.y > 0.05, "snail rests on a door stone")
	_equal(world._robin.perches.size(), Robin.PERCHES.size(), "all perches have a picket")
	for tip in world._robin.perches:
		_check(tip.is_finite() and tip.y > 0.75 and tip.y < 1.2, "perch on fence")
	var pond := world._sky.water_surfaces[0]
	_equal(pond.get_shader_parameter("radius"), map.pond_radius, "reflections follow the pond radius")
	var pads: PackedVector3Array = pond.get_shader_parameter("pads")
	_equal(pads.size(), 6, "all six lily pads cast contact shadows")
	var bank: Texture2D = pond.get_shader_parameter("bank_profile")
	_equal(bank.get_height(), 1, "pond reflections use a single strip of bank heights")
	_equal(world._sky.water_surfaces.size(), 1 + int(map.land.has("sea")) + int(map.has_brook) + map.streams.size(), "only local waters follow the sky")
	if map.has_brook:
		var crossing := MapData.CROSSING * map.cottage.sign()
		_check(map.on_ground(crossing).y < -0.115, "water below the bridge in " + map.approach_kind)
		_check(map.stream_distance(map.door) > 0.95, "clear threshold in " + map.approach_kind)
		_check(world._sky.water_surfaces.back().get_shader_parameter("field") != null, "brook follows the height field")
	if map.land.has("sea"):
		var sea := world._backdrop.sea_material
		_equal(world._sky.water_surfaces[1], sea, "coastal water receives sky updates")
		var heights: Texture2D = sea.get_shader_parameter("heights")
		_equal(heights.get_size(), Vector2.ONE * (map.size + 1), "shoreline follows the full terrain grid")
		_equal(sea.get_shader_parameter("is_island"), map.land["home"] == "hut", "reflection matches the coast")
		_check(sea.get_shader_parameter("landmark") != Vector2.ZERO, "reflection has a landmark position")
	var features := {
		"farmhouse": [Landmark.PUMPKIN], "stump": [Landmark.LOG],
		"villa": [Landmark.BENCH, Landmark.LAVENDER], "chalet": [Landmark.BENCH, Landmark.SPYGLASS],
		"hut": [Landmark.DECK, Landmark.PILE],
	}
	var near: Array[Mesh] = []
	for part: MeshInstance3D in world._scenery.find_children("*", "MeshInstance3D", true, false):
		near.append(part.mesh)
	for feature: PackedScene in features.get(map.land.home, []):
		_check(near.has(GardenKit.mesh(feature)), "local feature " + feature.resource_path)
	_check(near.has(GardenKit.mesh(ToolModel.BASKET)), "seed trug by the barrow")
	var landmarks: Array[Mesh] = []
	for item: MeshInstance3D in world._backdrop.find_children("*", "MeshInstance3D", true, false):
		landmarks.append(item.mesh)
	match map.land["home"]:
		"stone":
			_check(landmarks.has(GardenKit.mesh(Backdrop.HOLLOW)), "hill village beyond the cottage")
		"farmhouse":
			_check(landmarks.has(GardenKit.mesh(Backdrop.PRAIRIE)), "fields beyond the prairie")
			_equal(landmarks.count(GardenKit.mesh(Backdrop.HAY)), 5, "all five bales share the rolled straw mesh")
			_check(landmarks.has(GardenKit.mesh(Backdrop.PUMP)), "prairie pump tower")
			var rotor := world._backdrop._vanes[0] as MeshInstance3D
			_equal(rotor.mesh, GardenKit.mesh(Backdrop.ROTOR), "pump holds the painted rotor")
			var hub := rotor.global_position
			var facing := rotor.basis
			world._backdrop.turn_vanes(0.4, 0.1)
			_check(facing != rotor.basis and hub == rotor.global_position, "wind turns the blades around the fixed hub")
		"villa":
			_check(landmarks.has(GardenKit.mesh(Backdrop.LIGHTHOUSE)), "lighthouse across the bay")
		"hut":
			_check(landmarks.has(GardenKit.mesh(Backdrop.ISLAND)), "island beyond the lagoon")
	var meadow := world._meadow
	var grass := meadow._patches.front() as MultiMeshInstance3D
	# The grass mesh adds distant indices at runtime. Its near surface must
	# still match the imported tuft, including its wind and ribbon coordinates.
	var source := GardenKit.mesh(Meadow.TUFT).surface_get_arrays(0)
	var drawn := grass.multimesh.mesh.surface_get_arrays(0)
	for channel in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_INDEX, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		_check(drawn[channel] == source[channel], "lawn preserves tuft channel %d" % channel)
	_equal(grass.multimesh.mesh, Meadow._tuft_mesh(), "lawn patches share the tuft with distance detail")
	_equal(meadow._ground.get_shader_parameter("grass_roots").get_width(), map.size * Meadow.ROOTS_EACH, "tufts shade the terrain")
	_equal(grass.material_override, meadow._grass_material, "wind and build mask reach the patch")
	meadow.set_density(0.0)
	_equal(meadow._ground.get_shader_parameter("root_strength"), 0.0, "hiding grass removes its shade")
	_equal(grass.multimesh.visible_instance_count, 0, "density can hide grass")
	meadow.set_density(Settings.grass_density)
	_equal(grass.multimesh.visible_instance_count, roundi(grass.multimesh.instance_count * Settings.grass_density),
		"grass density restores the requested amount")
	var bouncy := 0
	var props: Array[Mesh] = []
	for node in world._scenery.get_children():
		if node.is_in_group(Gnome.BOUNCY):
			bouncy += 1
		if node is StaticBody3D:
			for part in node.get_children():
				if part is MultiMeshInstance3D:
					props.append(part.multimesh.mesh)
				if part is MeshInstance3D and part.visible:
					props.append(part.mesh)
					if part.mesh == GardenKit.mesh(Scenery.BARREL):
						var toward := map.spawn - MapData.point_of(map.land["barrel"])
						_check(Vector2(part.basis.z.x, part.basis.z.z).dot(toward) > 0.0,
							"the tap faces the clearing")
	for scene in [Scenery.BARREL, Scenery.RAINWATER, Scenery.WHEELBARROW, Scenery.SOIL]:
		_check(props.has(GardenKit.mesh(scene)), "garden corner includes " + scene.resource_path)
	_equal(props.count(GardenKit.mesh(Scenery.STEM)), bouncy, "each mushroom retains its bounce body")
	_equal(props.count(GardenKit.mesh(Foliage.GRANITE if map.land.get("rock", false) else Scenery.BOULDER)), map.land["boulders"].size(), "all rocks retain their bodies")


func _check_market_models(green: MarketGreen, map: MapData) -> void:
	_equal(green._ribbons.size(), 8, "the rack has a peg for every award")
	_check(not green._ribbons.first.visible, "the first ribbon waits for a harvest")
	_equal(green._lamps.size(), map.stalls.size(), "each merchant has a light")
	for id in map.stalls:
		var stand := green._neighbors[id].get_parent() as StaticBody3D
		var parts: Dictionary = MarketGreen.STALLS[id]
		var meshes: Array[Mesh] = []
		for child in stand.get_children():
			if child is MeshInstance3D:
				meshes.append(child.mesh)
				if child.mesh == GardenKit.mesh(parts.canvas):
					_equal((child.material_override as ShaderMaterial).shader, MarketGreen.CANVAS,
						id + " uses the painted canvas material")
					var arrays: Array = child.mesh.surface_get_arrays(0)
					var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
					_equal(uv.size(), arrays[Mesh.ARRAY_VERTEX].size(), id + " maps the awning hem")
		_check(meshes.has(GardenKit.mesh(parts.stand)), id + " has a dedicated stall")
		_check(meshes.has(GardenKit.mesh(parts.canvas)), id + " has a matching awning")
		_equal(green._flags[id].visible, Session.garden.market.requests.has(id), id + " marks requests")
		_check(stand.find_children("*", "CollisionShape3D", false, false).size() == 1, id + " keeps its counter collision")
	var arrows := 0
	for label: Label3D in green.find_children("*", "Label3D", true, false):
		if label.text != "Market":
			continue
		arrows += 1
		var post := label.get_parent() as Node3D
		for part in post.get_children():
			if part is MeshInstance3D and part.mesh == GardenKit.mesh(MarketGreen.ARROW):
				var toward := map.market - Vector2(post.position.x, post.position.z)
				_check(part.global_basis.x.x * toward.x > 0.0, "arrow points along the market path")
	_equal(arrows, 2, "market sign reads from both sides")


## Walks from the cottage to the round door, through both gates and on to the market, then
## out to the edge of the map.
func _check_seasonal_art(world: World) -> void:
	var view := world._weather
	var weather := Weather.new(624)
	var today := weather.on(16)
	weather.on(15).low = 48.0
	today.kind = DayWeather.Kind.RAIN
	today.starts = 11.0
	today.ends = 15.0
	view.snap()
	view.show_weather(weather, 16, 7.0, 0.0)
	_check(view._values["morning_dew"] > 0.9 and not view._rain.emitting, "dew before rain")
	view.snap()
	view.show_weather(weather, 16, 13.0, 0.0)
	_check(view._values["morning_dew"] == 0.0 and view._rain.emitting, "rain replaces dew")
	view.snap()
	view.show_weather(weather, 16, 16.0, 0.0)
	_check(view.rainfall == 0.0 and view._values["wet_ground"] > 0.9, "wet stone after rain")
	_check(view._leaves.mesh is ArrayMesh and view._leaves.mesh.get_aabb().size.z > 0.04, "curled leaf")
	view.snap()


func _visit_houses(gnome: Gnome, map: MapData) -> void:
	var mode := Controls.mouse_mode
	Controls.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	for id in map.homes:
		var toward := map.home_facing(id)
		var lane := map.lanes[id]
		gnome.stand_at(map.on_ground(lane[-1]) + Vector3.UP * 0.05)
		for i in range(lane.size() - 2, 0, -1):
			await _walk_to(gnome, lane[i])
			_check(_feet(gnome).distance_to(lane[i]) < 0.3, "walk the lane to " + id)
		await _walk_to(gnome, map.porch(id))
		_check(_feet(gnome).distance_to(map.porch(id)) < 0.3, "walk to the porch of " + id)
		gnome.face(atan2(toward.x, toward.y))
		gnome.belt._look()
		_equal(gnome.belt.doorstep, id, "reach the door of " + id)
		gnome.belt._unhandled_input(press)
		_equal(gnome.belt.visiting, id, "enter the home of " + id)
		await get_tree().physics_frame
		for step in 12:
			gnome.walk(Vector2.ZERO, false, 1.0 / 60)
		_check(gnome.is_on_floor(), id + " has a solid floor")
		await _walk_to(gnome, Vector2(MapData.ROOM.x, MapData.ROOM.z - 0.74), 55)
		gnome.belt._look()
		_check(gnome.belt.room_prompt().contains("note"), "read the note from " + id)
		gnome.belt._unhandled_input(press)
		_check(gnome.belt.room_prompt().contains(ToolBelt.HOUSE_NOTES[id]), "the letter belongs to " + id)
		_check(not gnome.belt.in_own_home() and not gnome.belt._at_bed, "respect the furniture of " + id)
		await _walk_to(gnome, Vector2(MapData.ROOM.x, MapData.ROOM.z + 2.0), 55)
		gnome.belt._look()
		gnome.belt._unhandled_input(press)
		_check(not gnome.belt.indoors() and _feet(gnome).distance_to(map.porch(id)) < 0.2, "exit at the porch of " + id)
	Controls.mouse_mode = mode


func _test_walking(place: Place) -> void:
	Session.start_solo(GnomeProfile.create("Moss", 0))
	Place.here = place
	# The garden began at home, and logs and stones set out for that map could block a lane here.
	Session.garden.wilds.scatter(place.map(), 1, 1)
	var world := World.new()
	add_child(world)
	world.enter()
	var gnome := world.own_gnome()
	gnome.set_physics_process(false)
	var map := place.map()
	_check_seasonal_art(world)
	world.frame_photo(ImageTexture.create_from_image(Image.create_empty(96, 64, false, Image.FORMAT_RGB8)))
	Session.garden.current_day = 5
	Session.clock.day = 5
	Session.garden_replaced.emit()
	_check_market_models(world._market, map)
	_check_scenery(world, map)
	var start_position := gnome.position
	await _visit_houses(gnome, map)
	gnome.stand_at(start_position)
	var side := signf(map.cottage.y)
	await _walk_to(gnome, Vector2(0.0, side * 14.3))
	await _walk_to(gnome, map.tunnel_stand)
	_check(map.is_at_tunnel(_feet(gnome)), "%s: the round door can be reached" % place.id)
	await _walk_to(gnome, map.festival_stops[1])
	Session.send_pose({"position": gnome.position})
	_check((Session.garden.festival_stops & 2) != 0, "festival stop 2 in " + place.id)
	await _walk_to(gnome, Vector2(0.0, side * 14.3))
	for i in [2, 1, 0]:
		await _walk_to(gnome, map.paths[0][i])
	_check(_feet(gnome).distance_to(map.door) < 1.9, "%s: the front door can be reached" % place.id)
	await _walk_to(gnome, map.mailbox.lerp(map.door, 0.35))
	_check(_feet(gnome).distance_to(map.mailbox) < MapData.MAIL_REACH, "%s: the mailbox can be reached" % place.id)
	await _walk_to(gnome, map.festival_stops[0])
	Session.send_pose({"position": gnome.position})
	_check((Session.garden.festival_stops & 1) != 0, "festival stop 1 in " + place.id)
	for i in [1, 2]:
		await _walk_to(gnome, map.paths[0][i])
	await _walk_to(gnome, Vector2(0.0, side * 14.3))
	await _walk_to(gnome, Vector2.ZERO)
	_check(_feet(gnome).length() < 0.5, "%s: the garden can be reached" % place.id)
	await _walk_to(gnome, Vector2(0.0, side * -13.0))
	for point in map.paths[2].slice(1, -1):
		await _walk_to(gnome, point)
	var front := Vector2(sin(map.rack_turn), cos(map.rack_turn))
	await _walk_to(gnome, map.ribbon_rack + front * 1.45)
	_check(_feet(gnome).distance_to(map.ribbon_rack) < 2.2, "the ribbon rack is reachable in " + place.id)
	await _walk_to(gnome, map.festival_stops[2])
	Session.send_pose({"position": gnome.position})
	_check((Session.garden.festival_stops & 4) != 0, "festival stop 3 in " + place.id)
	await _walk_to(gnome, map.paths[2][-1])
	_check(map.market_distance(_feet(gnome)) < 0.0, "%s: the market can be reached" % place.id)
	for who: String in map.keepsakes:
		Session.story_action(who, 0, map.stalls[who])
		var target: Vector2 = map.keepsakes[who]
		var start := target + target.direction_to(Vector2.ZERO) * 2.7
		gnome.stand_at(map.on_ground(start) + Vector3.UP * 0.1)
		await _walk_to(gnome, target)
		Session.story_action(who, 1, _feet(gnome))
		_equal(Session.garden.market.stories[who], 2, "recover %s's keepsake in %s" % [who, place.id])
		Session.story_action(who, 2, map.stalls[who])
	gnome.stand_at(map.on_ground(map.paths[2][1].lerp(map.paths[2][2], 0.55)) + Vector3.UP * 0.1)
	await _walk_to(gnome, map.botanical)
	_check(_feet(gnome).distance_to(map.botanical) < Session.STORIES.REACH, "reach restored bell in " + place.id)
	var compost := Session.garden.market.compost
	Session.story_action("bell", 0, _feet(gnome))
	Session.story_action("bell", 0, _feet(gnome))
	_equal(Session.garden.market.compost, compost, "one gnome cannot duet alone")
	gnome.stand_at(map.on_ground(map.paths[1][-2]) + Vector3.UP * 0.1)
	await _walk_to(gnome, map.fishing_bank)
	await _test_pond(world, gnome, place)
	_test_wildlife(world, gnome, place)
	Session.clock.hour = 22
	world._scenery._update_mooncaps(1.0)
	for i in map.mooncaps.size():
		_check(world._scenery._bugs[i * 3].visible, "fireflies come out in " + place.id)
		var approach := map.paths[i][[1, 2, 1][i]]
		gnome.stand_at(map.on_ground(approach) + Vector3.UP * 0.1)
		await _walk_to(gnome, map.mooncaps[i])
		Session.send_pose({"position": gnome.position})
		world._scenery._update_mooncaps(1.0)
		_check(not world._scenery._bugs[i * 3].visible, "fireflies leave after a visit in " + place.id)
	_check(Session.garden.market.has_plan("moon_lamp"), "all paths reachable in " + place.id)
	await _walk_to_finds(gnome, place)
	await _walk_through_gates(gnome, place)
	if place.id in ["mossy", "lagoon"]:
		var mark: Array = place.land["landmark"]
		var at := MapData.point_of(mark)
		var along := Vector2(sin(mark[2]), cos(mark[2])) if place.id == "mossy" else -at.normalized()
		gnome.stand_at(map.on_ground(at + along * 4.6) + Vector3.UP * 0.3)
		var far := at - along * (4.6 if place.id == "mossy" else 4.0)
		await _walk_to(gnome, far)
		_check(_feet(gnome).distance_to(far) < 0.6, "%s: gnomes can walk along the landmark, %.1f left" % [place.id, _feet(gnome).distance_to(far)])
		_check(gnome.position.y > map.sea, "%s: with dry feet" % place.id)
	for turn in 4:
		gnome.stand_at(map.on_ground(Vector2.from_angle(TAU * turn / 4.0 + 0.4) * 21.0) + Vector3.UP * 0.3)
		await _walk_to(gnome, Vector2.from_angle(TAU * turn / 4.0 + 0.4) * 80.0, 420)
		var reach := _feet(gnome).length()
		_check(reach < map.edge + MapData.PADDLING, "%s: the edge stops gnomes, at %.1f" % [place.id, reach])
		_check(gnome.position.y > map.sea - 1.2 and gnome.position.y > -40.0, "%s: nobody falls off, at %.1f" % [place.id, gnome.position.y])
	Session.leave()
	world.queue_free()
	await get_tree().process_frame


## The headless renderer has no framebuffer. Exercise the real camera, crop,
## album and shared record with a small stand-in for the captured pixels.
func _test_wildlife(world: World, gnome: Gnome, place: Place) -> void:
	var wild := world.wildlife
	_check(not wild.clear_view(Vector3(14, 0.7, 0), Vector3(17, 0.7, 0)), "the fence blocks a hidden visitor")
	_check(wild.clear_view(Vector3(14, 1.4, 0), Vector3(15.6, 1.4, 0)), "a robin above a picket stays in view")
	var mode := preload("res://src/ui/photo_mode.gd").new()
	mode.album.path = "user://walk-%s.dat" % place.id
	add_child(mode)
	mode.setup(world, null)
	gnome.taking_photo = true
	gnome._place_camera(0.0)
	var crop := mode._crop(mode.size)
	var camera := gnome._camera
	camera.make_current()
	var image := Image.create_empty(72, 48, false, Image.FORMAT_RGB8)
	for bird in [false, true]:
		Session.clock.hour = 18.1 if bird else 12.0
		wild._process(0.1)
		_check(wild.visible and wild.birds == bird and wild.guests.size() >= 6, "roaming visitors in " + place.id)
		if bird:
			_check(wild._perches.any(func(at: Vector3) -> bool: return at in world._scenery.rocks), "rock perches in " + place.id)
			_check(wild._perches.any(func(at: Vector3) -> bool: return not at in world._scenery.rocks), "tree perches in " + place.id)
		else:
			_check(wild._beds.size() > 6 and wild._meadow.size() > 6, "flowers beyond the paths in " + place.id)
			_check(wild.guests.any(func(guest: Wildlife.Guest) -> bool: return Market.WINGS.is_bee(guest.species)), "bees on the wing")
		var visitor := wild.guests[0]
		var subject := wild.subjects.find(visitor)
		_check(visitor.at(wild.hour).is_equal_approx(visitor.body.position), "host can reconstruct the subject at shutter time")
		_check(visitor.at(wild.hour + 0.25).distance_to(visitor.body.position) > 0.1, "leaves the landing spot")
		var center := visitor.center()
		var toward := Vector3(center.x, 0, center.z).normalized()
		var reach := Market.WINGS.photo_range(bird)
		var eyes := center - toward * (reach + 0.2)
		gnome.stand_at(eyes - Vector3.UP * Gnome.EYE_HEIGHT)
		camera.look_at(center)
		camera.fov = 30.0
		_check(wild.focus(camera, crop).get("guest", -1) != subject, "zoom alone cannot record a distant visitor")
		Session.send_pose({"position": gnome.position})
		Session.wildlife_photo(subject, Session.clock.day, place.id, wild.hour, eyes, toward)
		_check(not visitor.recorded(), "host rejects distant wildlife photos")
		eyes = center - toward * 1.5
		gnome.stand_at(eyes - Vector3.UP * Gnome.EYE_HEIGHT)
		camera.fov = 70.0
		camera.look_at(eyes - toward)
		_check(wild.focus(camera, crop).get("guest", -1) != subject, "no portraits behind the camera")
		Session.send_pose({"position": gnome.position})
		Session.wildlife_photo(subject, Session.clock.day, place.id, wild.hour, eyes, -toward)
		Session.wildlife_photo(subject, Session.clock.day, place.id, wild.hour - 1.0, eyes, toward)
		_check(not visitor.recorded(), "reject misdirected and stale exposures")
		camera.look_at(center)
		var focus := world.photo_focus(camera, crop)
		_equal(focus.get("animal"), visitor.title(), "a close visitor in " + place.id)
		_check(not visitor.recorded(), "looking alone never registers")
		mode.album.readable = false
		mode._keep(image, Session.clock.day, place.id)
		_check(not visitor.recorded(), "an unsaved shot never registers")
		mode.album.readable = true
		mode._keep(image, Session.clock.day, place.id)
		_check(visitor.recorded(), "a saved close-up registers in " + place.id)
		_equal(mode.album.pictures[0].animal, visitor.title(), "species caption matches the portrait")
		mode.album.remove(0)
		_check(visitor.recorded(), "removing the print leaves the discovery intact")
	# The shelter journal is separate from the morning seed rewards.
	camera.look_at(camera.global_position + Vector3(0.1, 1, 0))
	var ladybug := world._scenery._visitors._ladybug
	ladybug.show()
	ladybug.position = camera.global_position - camera.global_basis.z - Vector3.UP * 0.045
	_equal(world.photo_focus(camera, crop).get("animal"), "Ladybug", "the camera identifies a shelter visitor")
	mode._keep(image, Session.clock.day, place.id)
	_check(Session.garden.market.portraits.has("ladybug_logs"), "shelter portraits register")
	ladybug.hide()
	Session.clock.hour = 22.0
	wild._process(0.1)
	_check(not wild.visible and wild.focus(camera, crop).is_empty(), "night hides the last visitors")
	mode.album.remove(0)
	DirAccess.remove_absolute(mode.album.folder().path_join(mode.album.LIST))
	DirAccess.remove_absolute(mode.album.folder())
	mode.queue_free()
	gnome.taking_photo = false
	camera.transform = Transform3D.IDENTITY


## Straight from a path to every spot where the morning may bring something. The nearest path
## can have a pond or a house in the way, so the others are tried as well.
func _walk_to_finds(gnome: Gnome, place: Place) -> void:
	if place.id == Place.HOME:
		return
	var map := place.map()
	for group: Array in Market.LOCAL._spots_in(place).values():
		for spot: Vector2 in group:
			var starts: Array[Vector2] = []
			for path in map.paths:
				for i in path.size() - 1:
					var start := Geometry2D.get_closest_point_to_segment(spot, path[i], path[i + 1])
					# Not from behind a gate that is still shut.
					if map.is_free(start):
						starts.append(start)
			starts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(spot) < b.distance_to(spot))
			# Straight there first, then around either side.
			for bend: float in [0.0, 0.3, -0.3]:
				for start in starts.slice(0, 6):
					gnome.stand_at(map.on_ground(start) + Vector3.UP * 0.3)
					if bend:
						await _walk_to(gnome, spot.rotated(bend) * 0.85, 200)
					await _walk_to(gnome, spot, maxi(200, int(start.distance_to(spot) * 12.0)))
					if _feet(gnome).distance_to(spot) < Market.LOCAL.REACH:
						break
				if _feet(gnome).distance_to(spot) < Market.LOCAL.REACH:
					break
			_check(_feet(gnome).distance_to(spot) < Market.LOCAL.REACH, "%s: the find at %s can be reached, %.1f left" % [place.id, spot, _feet(gnome).distance_to(spot)])


## While every gate is shut, nobody slips through beside a post. A gnome is 0.56 wide.
func _check_walls(map: MapData) -> void:
	await get_tree().physics_frame
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = SphereShape3D.new()
	query.shape.radius = 0.27
	var free: Dictionary = {}
	for ground: Dictionary in map.land["grounds"].values():
		if ground["cost"] == 0:
			free = ground
	var line := PackedVector2Array()
	if map.land["edge"] == "none":
		# On an island each closed place has a fence of its own, and deep water at both ends of it.
		for ground: Dictionary in map.land["grounds"].values():
			for i in (500 if ground["cost"] > 0 else 0):
				line.append(Vector2.from_angle(deg_to_rad(lerpf(ground["from"], ground["to"], i / 499.0))) * MapData.EDGE_RADIUS)
			for end: float in ([ground["from"], ground["to"]] if ground["cost"] > 0 else []):
				for i in 130:
					line.append(Vector2.from_angle(deg_to_rad(end)) * (MapData.EDGE_RADIUS + i * 0.2))
	for i in (1100 if map.land["edge"] != "none" else 0):
		line.append(Vector2.from_angle(deg_to_rad(lerpf(free["to"], free["from"] + 360.0, i / 1100.0))) * MapData.EDGE_RADIUS)
	for side: Array in map.land["sides"]:
		for i in 130:
			line.append(Vector2.from_angle(deg_to_rad(side[0])) * (MapData.EDGE_RADIUS + i * 0.2))
	var space := get_viewport().world_3d.direct_space_state
	var gaps := PackedVector2Array()
	for at in line:
		if at.length() > map.reach_towards(at.angle()):
			continue
		query.transform.origin = map.on_ground(at) + Vector3.UP * 0.8
		if space.intersect_shape(query, 1).is_empty():
			gaps.append(at)
	_check(gaps.is_empty(), "the closed walls have no gaps: %s" % gaps)


## Closed gates stop gnomes. Open ones let them up every walk and across to the ground next door.
func _walk_through_gates(gnome: Gnome, place: Place) -> void:
	if not Market.GROUNDS.has(place):
		return
	var map := place.map()
	var market := Session.garden.market
	await _check_walls(map)
	for ground: String in place.land["grounds"]:
		if place.land["grounds"][ground]["cost"] == 0:
			continue
		var gate := Market.GROUNDS.gate(place, ground)
		var walk: PackedVector2Array = map.walks[ground]
		for is_open: bool in [false, true]:
			if is_open:
				market.grounds[Market.GROUNDS.key(place, ground)] = true
				Session.garden_changed.emit({"market": market.to_dictionary()})
				# The doors take a second to swing out of the way.
				for frame in 90:
					await get_tree().physics_frame
			gnome.stand_at(map.on_ground(gate * 0.93) + Vector3.UP * 0.3)
			await _walk_to(gnome, gate * 1.08, 120)
			_equal(_feet(gnome).length() > gate.length() + 1.0, is_open, "%s: the gate to %s is %s, at %.1f" % [place.id, ground, "open" if is_open else "shut", _feet(gnome).length()])
		for point in walk:
			if point.length() > MapData.EDGE_RADIUS:
				await _walk_to(gnome, point)
		_check(_feet(gnome).distance_to(walk[-1]) < 0.6, "%s: the walk to %s can be followed" % [place.id, ground])
	# From the nearest place on a path to everything there is to do.
	var spots: Dictionary = Market.GROUNDS.WORK[place.id].SPOTS
	for what: String in spots:
		var spot: Vector2 = spots[what][1]
		var starts: Array[Vector2] = []
		for path in map.paths:
			for i in path.size() - 1:
				starts.append(Geometry2D.get_closest_point_to_segment(spot, path[i], path[i + 1]))
		starts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(spot) < b.distance_to(spot))
		gnome.stand_at(map.on_ground(starts[0]) + Vector3.UP * 0.3)
		await _walk_to(gnome, spot, 300)
		_check(_feet(gnome).distance_to(spot) < spots[what][2], "%s: %s can be reached, %.1f left" % [place.id, what, _feet(gnome).distance_to(spot)])
	for side: Array in place.land["sides"]:
		if not side[3]:
			continue
		var out := Vector2.from_angle(deg_to_rad(side[0]))
		var middle := out * 56.0
		for way: float in [-1.0, 1.0]:
			var over := out.orthogonal() * 3.0 * way
			gnome.stand_at(map.on_ground(middle + over) + Vector3.UP * 0.3)
			await _walk_to(gnome, middle - over, 200)
			_check(_feet(gnome).distance_to(middle - over) < 0.6, "%s: the side gate at %d leads both ways" % [place.id, side[0]])
	market.grounds.clear()


func _feet(gnome: Gnome) -> Vector2:
	return Vector2(gnome.position.x, gnome.position.z)


func _test_pond(world: World, gnome: Gnome, place: Place) -> void:
	var map := place.map()
	var water := world._fishing
	var mode := Controls.mouse_mode
	Controls.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var weather := Session.weather
	var out := map.fish_point - _feet(gnome)
	gnome.face(atan2(-out.x, -out.y))
	gnome.belt._look()
	_check(gnome.belt.at_fish_point, "can reach the fishing spot in " + place.id)
	_check(map.height_at(map.fish_point.x, map.fish_point.y) < MapData.WATER_LEVEL, "bubbles are over open water")
	var seed_value := 1
	while Market.FISH.spawns(place.id, Session.clock.day, seed_value):
		seed_value += 1
	Session.weather = Weather.new(seed_value, place.climate)
	gnome.belt.choose(Garden.Tool.ROD)
	gnome._share_pose(1.1)
	Session.fish()
	water._process(0.0)
	_equal(Session.cork, Session.FloatState.IDLE, "no casting on a quiet day")
	_check(not water._ring.visible and not water._bubbles[0].visible, "no false fishing marker")
	while not Market.FISH.spawns(place.id, Session.clock.day, seed_value):
		seed_value += 1
	Session.weather = Weather.new(seed_value, place.climate)
	water._process(0.0)
	_check(water._ring.visible and water._bubbles[0].visible and not water._line.visible, "ring and bubbles mark an unused spot")
	Session.send_pose({"position": Vector3.ZERO, "yaw": gnome.rotation.y, "tool": Garden.Tool.ROD})
	Session.fish()
	_equal(Session.cork, Session.FloatState.IDLE, "cannot cast from the garden lawn")
	gnome.belt.choose(Garden.Tool.SHOVEL)
	gnome._share_pose(1.1)
	Session.fish()
	_equal(Session.cork, Session.FloatState.IDLE, "only a rod can cast")
	var press := InputEventAction.new()
	press.action = "right_tool"
	press.pressed = true
	gnome.belt._unhandled_input(press)
	_equal(gnome.belt.tool, Garden.Tool.ROD, "quick select at a bubbling spot")
	Input.action_press("use_tool")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("use_tool")
	_equal(Session.cork, Session.FloatState.WAITING, "tool button casts in " + place.id)
	water._process(0.0)
	water._process(0.7)
	_check(water._line.visible and water._cork.position.length() < 0.05, "cork lands in the ring")
	var rod := gnome.fishing_rod()
	_check(rod != null and water._line.to_global(Vector3.UP * 0.5).distance_to(rod.to_global(ToolModel.ROD_TIP)) < 0.001, "line follows the rod tip")
	Session.fish()
	_check(Session.garden.market.fish_records.is_empty(), "no catch before a bite")
	Session._tick_fishing(4.1)
	_equal(Session.cork, Session.FloatState.BITE, "the float dips")
	Session._tick_fishing(5.0)
	_equal(Session.cork, Session.FloatState.IDLE, "a missed bite clears the rod")
	Session.fish()
	gnome.belt.choose(Garden.Tool.PICK)
	gnome._share_pose(1.1)
	_equal(Session.cork, Session.FloatState.IDLE, "putting away the rod frees the point")
	gnome.belt.choose(Garden.Tool.ROD)
	gnome._share_pose(1.1)
	Session.fish()
	Session._tick_fishing(4.1)
	Session.fish()
	_equal(Session.garden.market.fish_records.size(), 1, "reel in and release a fish")
	Session.fish()
	water._process(0.0)
	_check(not Session.has_fish_point() and Session.cork == Session.FloatState.IDLE, "one catch per pond per day")
	_check(not water._ring.visible and not water._bubbles[0].visible and not water._line.visible, "catch clears the marker and line")
	gnome.belt.choose(Garden.Tool.SHOVEL)
	Session.weather = weather
	Controls.mouse_mode = mode


func _walk_to(gnome: Gnome, target: Vector2, max_steps := 420) -> void:
	for step in max_steps:
		var offset := target - _feet(gnome)
		if offset.length() < 0.25:
			return
		gnome.face(atan2(-offset.x, -offset.y))
		gnome.walk(Vector2(0.0, -1.0), true, 1.0 / Engine.physics_ticks_per_second)
		if step % 8 == 0:
			await get_tree().physics_frame


func _remove_saves() -> void:
	for path: String in [SAVE_PATH, SAVE_PATH + ".old"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
