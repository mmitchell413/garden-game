extends Node
## Checks the garden's rules, saving, bedtime and tools. Run with tests/run.sh.

## Late enough in spring for a radish to be at its happiest.
const MILD_DAY := 20
const SAVE_PATH := "user://test-garden.save"

var _failures := 0
var _checks := 0


func _ready() -> void:
	_test_plant_data()
	_test_soil_and_planting()
	_test_growth()
	_test_harvest()
	_test_distress()
	_test_seasons()
	_test_weather()
	_test_frost_and_hail()
	_test_rain()
	_test_patches()
	_test_saving()
	_test_bedtime()
	await _test_using_tools()
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAILED: ", what)


func _equal(actual: Variant, expected: Variant, what: String) -> void:
	_check(actual == expected, "%s: expected %s, got %s" % [what, expected, actual])


func _prepared_garden() -> Garden:
	var garden := Garden.new()
	for square in garden.soil:
		square["ground"] = Garden.Ground.TILLED
	_water_all(garden)
	return garden


func _water_all(garden: Garden) -> void:
	for square in garden.soil:
		square["moisture"] = 1.0


func _test_plant_data() -> void:
	_equal(Species.all().size(), 5, "five plants")
	for species in Species.all():
		_check(species.sprout_days < species.days, "%s sprouts before it is ripe" % species.id)
		_check(species.regrow_days > 0.0 or species.picks == 1, "%s regrows if picked often" % species.id)
		_check(PlantShapes.FULL_SIZE.has(species.id), "%s has a shape" % species.id)
	_equal(Species.find("radish").days, 9.0, "radish days")
	_equal(Species.find("tomato").days, 34.0, "tomato days")
	_equal(Species.find("pea").count_text(5), "Five pea pods", "counting peas")


func _test_soil_and_planting() -> void:
	var garden := Garden.new()
	var spot := Vector2i(3, 2)
	_check(garden.use(Garden.Tool.TROWEL, spot, "radish").is_empty(), "no planting in rough ground")
	_equal(garden.offer(Garden.Tool.TROWEL, spot, "radish")["tool"], Garden.Tool.SHOVEL, "the prompt names the shovel")
	garden.use(Garden.Tool.SHOVEL, spot)
	_equal(garden.offer(Garden.Tool.TROWEL, spot, "radish")["tool"], Garden.Tool.HOE, "then the hoe")
	garden.use(Garden.Tool.HOE, spot)
	_check(not garden.use(Garden.Tool.TROWEL, spot, "radish").is_empty(), "a radish goes into raked soil")
	_check(garden.use(Garden.Tool.TROWEL, spot, "pea").is_empty(), "one plant to a slot")
	_check(garden.use(Garden.Tool.TROWEL, Vector2i(2, 2), "nonsense").is_empty(), "unknown seeds are refused")
	_check(garden.use(Garden.Tool.CAN, Vector2i(-1, 40)).is_empty(), "nothing happens outside the bed")

	garden = _prepared_garden()
	garden.use(Garden.Tool.TROWEL, Vector2i(11, 5), "tomato")
	_equal(garden.plants[1]["slot"], Vector2i(8, 2), "a tomato at the edge moves inside")
	_check(garden.use(Garden.Tool.TROWEL, Vector2i(8, 2), "radish").is_empty(), "a tomato fills its space")
	_equal(garden.offer(Garden.Tool.SHOVEL, Vector2i(9, 3))["hold"], true, "digging up needs a steady press")
	for square in garden.soil:
		square["moisture"] = 0.0
	_equal(garden.offer(Garden.Tool.SHOVEL, Vector2i(9, 3))["tool"], Garden.Tool.CAN, "but a thirsty plant is offered the can first")
	garden.use(Garden.Tool.CAN, Vector2i(9, 3))
	_equal(garden.needs(1, DayWeather.usual(MILD_DAY))["water"], 1.0, "one click waters all of a large plant")
	garden = Garden.new()
	garden.soil[0]["ground"] = Garden.Ground.TILLED
	_check(garden.offer(Garden.Tool.TROWEL, Vector2i.ZERO, "tomato")["text"].contains("four squares"), "a tomato says how much room it needs")


func _test_growth() -> void:
	var garden := _prepared_garden()
	garden.use(Garden.Tool.TROWEL, Vector2i.ZERO, "radish")
	var report := garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
	_equal(report["sprouted"], {"radish": 1}, "a radish sprouts the first night")
	var nights := 1
	while not garden.is_ready(1) and nights < 40:
		_water_all(garden)
		garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
		nights += 1
	_equal(nights, 9, "a well-kept radish takes nine nights")
	_check(garden.quality_of(1) > 0.95, "good care makes good quality")
	for i in 8:
		garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
	_equal(garden.stage_of(1), Garden.Stage.PAST, "a forgotten radish goes past its best")
	_check(garden.is_ready(1), "but can still be pulled")


func _test_harvest() -> void:
	var garden := _prepared_garden()
	var lettuce := Species.find("lettuce")
	garden.use(Garden.Tool.TROWEL, Vector2i.ZERO, "lettuce")
	garden.use(Garden.Tool.TROWEL, Vector2i(4, 0), "radish")
	garden.plants[1]["growth"] = lettuce.days
	garden.plants[2]["growth"] = Species.find("radish").days
	_check(garden.use(Garden.Tool.BASKET, Vector2i.ZERO).is_empty(), "lettuce is cut, not picked")
	_equal(garden.offer(Garden.Tool.BASKET, Vector2i.ZERO)["tool"], Garden.Tool.SHEARS, "the prompt names the shears")
	garden.use(Garden.Tool.SHEARS, Vector2i.ZERO)
	garden.use(Garden.Tool.BASKET, Vector2i(4, 0))
	_equal(garden.stores["lettuce"][0], 1, "lettuce in the basket")
	_check(garden.plants.has(1) and not garden.plants.has(2), "lettuce regrows and the radish is pulled up")
	_check(not garden.is_ready(1), "cut lettuce needs time")
	for pick in lettuce.picks - 1:
		garden.plants[1]["growth"] = lettuce.days
		garden.use(Garden.Tool.SHEARS, Vector2i.ZERO)
	_equal(garden.stage_of(1), Garden.Stage.SPENT, "lettuce is done after its last cutting")
	var before: float = garden.soil[0]["nutrients"]
	garden.use(Garden.Tool.SHOVEL, Vector2i.ZERO)
	_check(garden.soil[0]["nutrients"] > before and garden.plants.is_empty(), "digging it in feeds the soil")


func _test_distress() -> void:
	var garden := _prepared_garden()
	garden.use(Garden.Tool.TROWEL, Vector2i.ZERO, "radish")
	garden.plants[1]["growth"] = 4.0
	for i in 40:
		garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
	_check(garden.plants.has(1), "a forgotten plant does not die")
	_check(garden.plants[1]["growth"] < 9.0, "but it stops growing")
	_equal(garden.plants[1]["stress"], Garden.MAX_STRESS, "and looks unhappy")
	for i in 2:
		_water_all(garden)
		garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
	_equal(garden.plants[1]["stress"], 0, "two good nights bring it back")


## Plants each crop on the first day that suits it and tends it well until it is ripe.
func _test_seasons() -> void:
	_check(Climate.daytime_high(1) < Climate.daytime_high(28), "spring warms up")
	_check(Climate.daytime_high(45) > 80.0, "summer is hot")
	_check(Climate.daytime_high(100) < 50.0, "winter is cold")
	for species in Species.all():
		var garden := _prepared_garden()
		var day := 1
		while species.warmth_score(Climate.daytime_high(day)) < 0.35:
			day += 1
		_check(day <= GardenCalendar.DAYS_PER_SEASON, "%s suits spring from day %d" % [species.id, day])
		var planted := day
		garden.use(Garden.Tool.TROWEL, Vector2i.ZERO, species.id)
		while not garden.is_ready(1) and day < planted + GardenCalendar.DAYS_PER_YEAR:
			_water_all(garden)
			garden.pass_night(DayWeather.usual(day), DayWeather.usual(day + 1))
			day += 1
		_check(day - planted <= species.days * 1.5,
			"%s ripens in good time: %d nights, planted on day %d" % [species.id, day - planted, planted])

	var peas := _prepared_garden()
	peas.use(Garden.Tool.TROWEL, Vector2i.ZERO, "pea")
	peas.plants[1]["growth"] = 5.0
	for i in 5:
		_water_all(peas)
		peas.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
	_check(peas.soil[0]["nutrients"] > Garden.START_NUTRIENTS, "peas feed the soil")
	_test_tired_soil()


## Growing the same crop again and again slows down but never gets stuck.
func _test_tired_soil() -> void:
	var garden := _prepared_garden()
	var pulled := 0
	for night in GardenCalendar.DAYS_PER_YEAR:
		for slot: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			pulled += 0 if garden.use(Garden.Tool.BASKET, slot).is_empty() else 1
			garden.use(Garden.Tool.TROWEL, slot, "radish")
		_water_all(garden)
		garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
	_check(pulled >= 32, "a year of radishes in one square keeps giving, pulled %d" % pulled)
	for square in garden.soil:
		square["nutrients"] = 0.0
	garden = Garden.from_dictionary(garden.to_dictionary())
	garden.plants.clear()
	garden.use(Garden.Tool.TROWEL, Vector2i.ZERO, "pea")
	for night in 25:
		_water_all(garden)
		garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
	_check(garden.is_ready(garden.plants.keys()[0]), "peas grow even in tired soil")


## Many gardens, two years each, all have a full and fair helping of weather.
func _test_weather() -> void:
	_equal(Weather.new(7).on(60).high, Weather.new(7).on(60).high, "the same garden always gets the same weather")
	_check(Weather.new(7).on(60).high != Weather.new(8).on(60).high, "and other gardens get their own")
	var counts := {}
	for garden_seed in range(1, 41):
		var weather := Weather.new(garden_seed)
		var kinds := {}
		for day in range(1, GardenCalendar.DAYS_PER_YEAR * 2 + 1):
			var today := weather.on(day)
			var day_of_year := (day - 1) % GardenCalendar.DAYS_PER_YEAR + 1
			kinds[today.kind] = kinds.get(today.kind, 0) + 1
			counts[today.kind] = counts.get(today.kind, 0) + 1
			if today.low >= today.high or today.ends > DayClock.DAY_END_HOUR + 1.0:
				_check(false, "day %d of garden %d makes sense" % [day, garden_seed])
			if today.has_frost() and day_of_year > Weather.LAST_FROST and day_of_year < Weather.FIRST_FROST:
				_check(false, "no frost on day %d of garden %d" % [day, garden_seed])
		for kind: DayWeather.Kind in [DayWeather.Kind.HEAT, DayWeather.Kind.HAIL, DayWeather.Kind.SNOW, DayWeather.Kind.RAIN]:
			_check(kinds.get(kind, 0) >= 2, "garden %d sees %s every year" % [garden_seed, DayWeather.NAMES[kind]])
		var first := _prepared_garden()
		first.use(Garden.Tool.TROWEL, Vector2i.ZERO, "radish")
		_equal(first.pass_night(weather.on(1), weather.on(2))["sprouted"], {"radish": 1}, "garden %d opens with a sprout" % garden_seed)
		var has_early_frost := false
		for day in range(1, 15):
			has_early_frost = has_early_frost or weather.on(day).has_frost()
		_check(has_early_frost, "garden %d has frost in early spring" % garden_seed)
		var most_snow := 0.0
		for day in range(85, 113):
			most_snow = maxf(most_snow, weather.snow_depth(day, 18.0))
		_check(most_snow > 0.5, "snow settles in garden %d" % garden_seed)
		_equal(weather.snow_depth(56, 18.0), 0.0, "and is gone by summer")
	var shares: Array[String] = []
	for kind: DayWeather.Kind in counts:
		shares.append("%s %.1f" % [DayWeather.NAMES[kind], counts[kind] / 80.0])
	print("Days a year: ", ", ".join(shares))


func _test_frost_and_hail() -> void:
	var lettuce := Species.find("lettuce")
	_check(not GardenWords.is_too_late(lettuce, 57), "lettuce suits early autumn")
	_check(GardenWords.is_too_late(lettuce, 70), "but not Autumn 14")
	_check(not GardenWords.is_too_late(Species.find("radish"), 74), "radishes still suit Autumn 18")
	for species in Species.all():
		_check(species.hardy_to <= DayWeather.FREEZING, "%s only suffers frosts the forecast shows" % species.id)
		_check(not GardenWords.is_too_late(species, 20), "%s suits spring" % species.id)
	var garden := _prepared_garden()
	garden.use(Garden.Tool.TROWEL, Vector2i(0, 0), "tomato")
	garden.use(Garden.Tool.TROWEL, Vector2i(6, 0), "pea")
	garden.use(Garden.Tool.TROWEL, Vector2i(8, 0), "tomato")
	garden.plants[1]["growth"] = 20.0
	garden.plants[2]["growth"] = 10.0
	var cold := DayWeather.usual(MILD_DAY)
	cold.low = 31.0
	var report := garden.pass_night(cold, DayWeather.usual(MILD_DAY))
	_equal(report["nipped"], {"tomato": 1}, "a light frost nips the tomato but not the pea or the seed")
	_check(garden.stage_of(1) != Garden.Stage.SPENT, "and does not end it")
	cold.low = 27.0
	report = garden.pass_night(cold, DayWeather.usual(MILD_DAY))
	_equal(report["ended"], {"tomato": 1}, "a hard frost does")
	_equal(garden.stage_of(1), Garden.Stage.SPENT, "leaving it ready to dig in")
	cold.low = 24.0
	_check(garden.fears_frost(2, cold) and not garden.fears_frost(2, cold, 0.6), "snow keeps peas safe from the cold")
	var hail := DayWeather.usual(MILD_DAY)
	hail.kind = DayWeather.Kind.HAIL
	garden.pass_night(hail, DayWeather.usual(MILD_DAY))
	_check(garden.plants[2]["bruised"] > 0, "hail bruises")
	for i in Garden.MARKED_NIGHTS:
		_water_all(garden)
		garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY))
	_equal(garden.plants[2]["bruised"], 0, "and bruises heal")


func _test_rain() -> void:
	var rain := DayWeather.usual(MILD_DAY)
	rain.kind = DayWeather.Kind.RAIN
	rain.starts = 8.0
	rain.ends = 12.0
	_equal(rain.fallen_by(10.0), 0.5, "half the rain has fallen halfway through")
	var early := Garden.new()
	var late := Garden.new()
	late.soak(rain.rainfall())
	for garden: Garden in [early, late]:
		garden.pass_night(rain, DayWeather.usual(MILD_DAY))
	_check(is_equal_approx(early.soil[0]["moisture"], late.soil[0]["moisture"]), "sleeping early does not lose the rain")
	_check(early.soil[0]["moisture"] > Garden.START_MOISTURE, "rain leaves the bed wetter")
	Session.start_solo(GnomeProfile.create("Moss", 0, 0))
	Session.clock.day = 3
	Session.clock.hour = Session.today().starts - 0.1
	var before: float = Session.garden.soil[4]["moisture"]
	Session.skip_hours(12.0)
	Session._process(0.0)
	_check(Session.garden.soil[4]["moisture"] > before + 0.5, "the first rain waters the bed")
	_equal(Garden.new().soak(0.2)["rained"], 0.2, "guests learn how much rain has fallen")
	Session.leave()
	var thirsty := _prepared_garden()
	thirsty.use(Garden.Tool.TROWEL, Vector2i.ZERO, "lettuce")
	thirsty.soil[0]["moisture"] = 0.1
	_check(not thirsty.wants_water(1, rain), "no need for the can when rain is coming")
	rain.kind = DayWeather.Kind.DRIZZLE
	_check(thirsty.wants_water(1, rain), "but drizzle is not enough for lettuce")

	# A garden saved before there was weather.
	var old := _prepared_garden()
	old.use(Garden.Tool.TROWEL, Vector2i.ZERO, "pea")
	var raw := old.to_dictionary()
	raw.erase("rained")
	for key: String in ["frosted", "bruised", "ended"]:
		raw["plants"][1].erase(key)
	_check(Garden.from_dictionary(raw) != null, "older saves still open")


## A guest who only receives patches ends up with the same garden as the host.
func _test_patches() -> void:
	var host := Garden.new()
	var guest := Garden.from_dictionary(host.to_dictionary())
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 1500:
		var tool := (rng.randi() % Garden.TOOL_NAMES.size()) as Garden.Tool
		var slot := Vector2i(rng.randi() % Garden.SLOTS.x, rng.randi() % Garden.SLOTS.y)
		guest.apply_patch(host.use(tool, slot, Species.all()[rng.randi() % 5].id))
		if i % 100 == 99:
			for garden: Garden in [host, guest]:
				for id in garden.plants:
					garden.plants[id]["growth"] = garden.species_of(id).days
	var expected := host.to_dictionary()
	var received := guest.to_dictionary()
	# Only the host hands out ids.
	expected.erase("next_id")
	received.erase("next_id")
	_equal(received, expected, "patches keep guests in step")
	_check(not host.stores.is_empty(), "the busy garden gave a harvest")
	_check(Garden.from_dictionary({"soil": [], "plants": {}, "stores": {}, "next_id": 1}) == null, "a broken garden is refused")


func _test_saving() -> void:
	_remove_saves()
	var profile := GnomeProfile.create("Moss", 0, 0)
	Session.start_solo(profile)
	_check(Session.keep_garden_at(SAVE_PATH), "a new garden opens")
	Session.use_tool(Garden.Tool.SHOVEL, Vector2i(2, 2))
	Session.clock.day = 12
	var sky := Session.weather.garden_seed
	Session.leave()
	Session.start_solo(profile)
	_equal(Session.garden.soil[7]["ground"], Garden.Ground.ROUGH, "a garden is fresh until a save is opened")
	Session.keep_garden_at(SAVE_PATH)
	_equal(Session.garden.soil[7]["ground"], Garden.Ground.DUG, "the garden comes back")
	_equal(Session.clock.day, 12, "on the same day")
	_equal(Session.weather.garden_seed, sky, "under the same sky")
	Session.save_garden()
	var damaged := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	damaged.store_string("not a garden at all")
	damaged.close()
	_equal(GardenStore.open(SAVE_PATH).get("day"), 12, "a damaged save falls back to the older copy")
	Session.leave()
	_remove_saves()


func _remove_saves() -> void:
	for path: String in [SAVE_PATH, SAVE_PATH + ".old"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _test_bedtime() -> void:
	Session.start_solo(GnomeProfile.create("Moss", 0, 0))
	var mornings: Array[int] = []
	var listen := func(day: int, _notes: Array[String]) -> void: mornings.append(day)
	Session.day_started.connect(listen)
	Session.set_in_bed(true)
	_check(mornings == [2], "alone, going to bed brings the morning: %s" % [mornings])
	_check(not Session.is_in_bed(Session.own_id()), "and everyone wakes up")
	Session.day_started.disconnect(listen)
	Session.garden = _prepared_garden()
	Session.garden.use(Garden.Tool.TROWEL, Vector2i.ZERO, "radish", 1)
	Session.garden.use(Garden.Tool.TROWEL, Vector2i(4, 0), "radish", 77)
	_check(not Session.may_dig_up(77, 1), "guests cannot dig up the host's plants")
	_check(Session.may_dig_up(77, 2) and Session.may_dig_up(1, 2), "but can dig up their own, and the host any")
	Session.leave()


## Points at the bed and walks onto it the way a player does.
func _test_using_tools() -> void:
	var world := World.new()
	add_child(world)
	Session.start_solo(GnomeProfile.create("Moss", 0, 0))
	world.enter()
	var gnome := world.own_gnome()
	gnome.set_physics_process(false)
	gnome.position = Vector3(0.0, 0.0, -7.6)
	var bed: BedView = world.find_children("*", "BedView", true, false)[0]
	var eyes := gnome.position + Vector3.UP * Gnome.EYE_HEIGHT
	for slot: Vector2i in [Vector2i(5, 0), Vector2i(7, 1), Vector2i(3, 0)]:
		var seen := bed.look_at_bed(eyes, (MapData.slot_position(slot) - eyes).normalized())
		_equal(seen.get("slot"), slot, "looking at a slot finds it")
	_check(bed.look_at_bed(eyes, Vector3.FORWARD).is_empty(), "looking away finds nothing")

	gnome.position = Vector3(0.0, 0.05, -8.4)
	gnome.face(PI)
	for step in 90:
		await get_tree().physics_frame
		gnome.walk(Vector2(0.0, -1.0), false, 1.0 / Engine.physics_ticks_per_second)
	_check(gnome.position.z > -5.5 and gnome.position.y > 0.15, "gnomes stroll onto the bed, reached %s" % gnome.position)
	Session.leave()
	world.queue_free()
