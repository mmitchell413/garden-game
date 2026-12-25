extends Node
## The developer console (tools/devconsole). Run with tests/run.sh.

const Commands := preload("res://tools/devconsole/commands.gd")
const Console := preload("res://tools/devconsole/devconsole.gd")
const MAIN_SCENE := preload("res://scenes/main.tscn")

var _checks := 0
var _failures := 0
var _main: Node


func _ready() -> void:
	_test_names()
	_test_hours()
	_check(Commands.run("give coins 5").contains("Open a garden"), "nothing to change on the main menu")
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	# Not Main's own start, which would open the garden saved on this computer.
	Session.start_solo(GnomeProfile.create("Tester", 1, 1))
	_main._enter_garden()
	await _frames(5)
	_check(not get_tree().root.has_node(Console.NODE_NAME), "a game inside a test has no console of its own")
	_test_giving()
	_test_garden()
	_test_unlocking()
	_test_time()
	_test_weather()
	_test_guest()
	await _test_window()
	await _test_travel()
	_check(Garden.from_dictionary(Session.garden.to_dictionary()) != null, "the garden can still be saved and opened")
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAILED: ", what)


func _equal(actual: Variant, expected: Variant, what: String) -> void:
	_check(actual == expected, "%s: expected %s, got %s" % [what, expected, actual])


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _test_names() -> void:
	_equal(Commands.pick(Commands.gardens(), "Prairie Rise"), "prairie", "a garden by its name")
	_equal(Commands.pick(Commands.gates(), "creek"), "prairie/creek", "a gate without its garden")
	_equal(Commands.pick(Commands.gates(), "the rock pools".trim_prefix("the ")), "seaside/pools", "a gate by its name")
	_equal(Commands.pick(Commands.plants(), "bachelor's button"), "bachelors_button", "a plant by its name")
	_equal(Commands.pick(Commands.plants(), "p"), "", "too short to know which")
	_equal(Commands.pick(Commands.plants(), ""), "", "nothing at all")
	# "give" looks through all of these, so a name may not stand for two things.
	var seen := {}
	for from: Dictionary in [Commands.materials(), Commands.decorations(), Commands.plants()]:
		for id: String in from:
			_check(not seen.has(id) and not id in Commands.GIFTS, "%s means one thing" % id)
			seen[id] = true
	for verb in Commands.HELP:
		_check(Commands.run("help " + verb).begins_with(Commands.HELP[verb][0]), "help for " + verb)
	for what in Commands.LISTS:
		_check(Commands.run("list " + what).contains(", "), "list " + what)
	_check(Commands.run("fly").contains("no command"), "an unknown command")
	_equal(Commands.endings("unl"), ["unlock"] as Array[String], "the end of a command")
	_equal(Commands.endings("go lag"), ["lagoon"] as Array[String], "the end of a name")
	_equal(Commands.endings("give crop radi"), ["radish"] as Array[String], "the end of a crop")
	_equal(Commands.endings("sleep 3 "), [] as Array[String], "nothing to add")


func _test_hours() -> void:
	var hours := {"18": 18.0, "18:30": 18.5, "6pm": 18.0, "12am": 0.0, "12pm": 12.0, "9:15am": 9.25, "noon": -1.0, "7:75": -1.0, "13pm": -1.0, "": -1.0}
	for text: String in hours:
		_equal(Commands.read_hour(text), hours[text], "the hour \"%s\"" % text)


func _test_giving() -> void:
	var market := Session.garden.market
	var before := market.coins
	Commands.run("give coins 500")
	_equal(market.coins, before + 500, "coins")
	Commands.run("coins")
	_equal(market.coins, before + 1500, "the short way, with the usual number")
	Commands.run("give coins -999999")
	_equal(market.coins, 0, "never less than nothing")
	Commands.run("GIVE Oriental Lily 3")
	_equal(market.seeds.get("oriental_lily"), 3, "seeds by name")
	Commands.run("give wood 7")
	_equal(market.materials.get("wood"), 7, "a material")
	Commands.run("give bench 2")
	Commands.run("give bench -5")
	_check(not market.crafted.has("bench"), "decorations can all be taken away")
	Commands.run("give crop radish 4")
	_equal([market.count_of("radish"), market.quality_of("radish")], [4, 1.0], "a crop at its best")
	Commands.run("give crop radish -9")
	_equal(market.count_of("radish"), 0, "and gone again")
	Commands.run("give seeds 2")
	_check(Species.all().all(func(species: Species) -> bool: return market.seeds.get(species.id, 0) >= 2), "seeds of everything")
	Commands.run("give materials 5")
	_equal(market.materials.get("wood"), 12, "every material")
	_check(Commands.run("give moonbeams").contains("no gift"), "an unknown gift")
	_check(Commands.run("give lettuc_ 1").contains("lettuce"), "suggests what was meant")


func _test_garden() -> void:
	var garden := Session.garden
	Commands.run("water")
	_check(garden.soil.values().all(func(square: Dictionary) -> bool: return square["moisture"] == 1.0), "wet soil")
	_check(Commands.run("grow").contains("Nothing"), "nothing to grow")
	var spot := Vector2(Layout.FIRST_BED.position) + Vector2(1.0, 1.0)
	garden.use(Garden.Tool.SHOVEL, spot)
	garden.use(Garden.Tool.TROWEL, spot, "radish")
	var id := garden.plant_at(spot)
	_check(id != 0, "a radish to try it on")
	Commands.run("grow")
	_check(garden.is_ready(id), "ready to harvest")
	_check(not garden.use(Garden.Tool.BASKET, spot).is_empty() and garden.market.count_of("radish") > 0, "and it can be harvested")


func _test_unlocking() -> void:
	var market := Session.garden.market
	Commands.run("unlock prairie")
	_equal(market.gardens.keys(), ["hollow", "prairie"], "one garden")
	_check(market.grounds.is_empty(), "with its gates closed")
	Commands.run("unlock mossy/glade")
	_check(market.gardens.has("mossy") and market.grounds.has("mossy/glade"), "a gate, and the garden it is in")
	var jobs := market.jobs.duplicate()
	Commands.run("unlock glade")
	_equal(market.jobs, jobs, "twice changes nothing")
	_check(Commands.run("unlock atlantis").contains("no region"), "an unknown region")
	Commands.run("unlock regions")
	_equal(market.gardens.size(), Place.all().size(), "every garden")
	_check(Place.all().all(func(place: Place) -> bool: return place.land["grounds"].keys().all(
		func(ground: String) -> bool: return Market.GROUNDS.is_open(place, ground, market))), "every gate")
	Commands.run("unlock plants")
	_check(Species.all().all(market.is_unlocked), "every plant is in stock")
	Commands.run("unlock tools")
	_check(Upgrade.all().all(func(upgrade: Upgrade) -> bool: return market.level_of(upgrade.id) == upgrade.steps.size()), "every tool")
	Commands.run("unlock plans")
	_check(PieceKind.all().all(func(kind: PieceKind) -> bool: return market.has_plan(kind.id)), "every plan")
	Commands.run("unlock all")


func _test_time() -> void:
	Commands.run("time 9pm")
	_equal(Session.clock.hour, 21.0, "later")
	Commands.run("time 7:30")
	_equal(Session.clock.hour, 7.5, "and earlier")
	_check(Commands.run("time 3").contains("6 AM"), "not in the night")
	var mornings: Array[int] = []
	var count := func(day: int, _notes: Array[String]) -> void: mornings.append(day)
	Session.day_started.connect(count)
	var day := Session.clock.day
	var nights := Session.garden.market.nights
	Commands.run("sleep 5")
	_equal([Session.clock.day, Session.garden.market.nights], [day + 5, nights + 5], "five nights")
	_equal(mornings, [day + 5] as Array[int], "but one morning to see")
	Commands.run("date summer 5")
	_equal(GardenCalendar.label(Session.clock.day), "Summer 5, Year 1", "a date ahead")
	_equal(Session.garden.current_day, Session.clock.day, "the garden knows")
	Commands.run("date spring")
	_equal(GardenCalendar.label(Session.clock.day), "Spring 1, Year 2", "never back in time")
	_check(Commands.run("date summer 40").contains("1 to 28"), "no such date")
	_check(Commands.run("sleep zzz").contains("nights"), "no such number")
	Session.day_started.disconnect(count)


func _test_weather() -> void:
	Commands.run("date summer 10")
	for kind: String in ["rain", "sunny", "storm"]:
		Commands.run("weather " + kind)
		_equal(Session.today().name_text().to_lower(), kind, "the weather")
	_check(Commands.run("weather snow").contains("never"), "no snow in summer")
	Commands.run("date winter 10")
	Commands.run("weather snow")
	_equal(Session.today().name_text(), "Snow", "snow in winter")


func _test_guest() -> void:
	var mode := Session.mode
	Session.mode = Session.Mode.GUEST
	_check(Commands.run("give coins 5").contains("Only the host"), "guests cannot use it")
	Session.mode = mode


func _key(code: Key, letter := "") -> void:
	for is_down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.unicode = letter.unicode_at(0) if letter != "" else 0
		event.pressed = is_down
		Input.parse_input_event(event)
		await _frames(2)


func _test_window() -> void:
	var console := Console.new()
	get_tree().root.add_child(console)
	for action in InputMap.get_actions():
		for event in InputMap.action_get_events(action):
			_check(not (event is InputEventKey and event.physical_keycode == KEY_QUOTELEFT), "%s does not use `" % action)
	Controls.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _key(KEY_QUOTELEFT, "`")
	_check(console.is_open(), "` opens it")
	_equal(console._line.text, "", "and is not typed into it")
	_equal(Controls.mouse_mode, Input.MOUSE_MODE_VISIBLE, "the gnome stands still")
	var before := Session.garden.market.coins
	for letter in "coins 25":
		await _key(OS.find_keycode_from_string(letter.to_upper()) if letter != " " else KEY_SPACE, letter)
	await _key(KEY_ENTER)
	_equal(Session.garden.market.coins, before + 25, "typed and done")
	_check(console._line.has_focus(), "ready for the next line")
	await _key(KEY_UP)
	_equal(console._line.text, "coins 25", "the line before")
	await _key(KEY_DOWN)
	_equal(console._line.text, "", "and back")
	console._line.text = "unlock lag"
	await _key(KEY_TAB)
	_equal(console._line.text, "unlock lagoon", "Tab writes what is certain")
	_check(not _main._hud.is_card_open(), "and does not open the menu")
	await _key(KEY_ESCAPE)
	_check(not console.is_open() and not _main._hud.is_card_open(), "Esc closes only the console")
	_equal(Controls.mouse_mode, Input.MOUSE_MODE_CAPTURED, "and the game goes on")
	await _key(KEY_QUOTELEFT, "`")
	_main._hud.open_menu("game")
	await _key(KEY_QUOTELEFT, "`")
	_equal(Controls.mouse_mode, Input.MOUSE_MODE_VISIBLE, "but not while a page is open")
	_main._hud.close_cards()
	console.free()


func _test_travel() -> void:
	_check(Commands.run("go nowhere").contains("no garden"), "an unknown garden")
	Session.garden.market.gardens.erase("lagoon")
	Commands.run("go lagoon")
	_check(Commands.run("coins 1").contains("Wait"), "nothing changes on the way")
	for i in 600:
		if Place.here.id == "lagoon":
			break
		await get_tree().create_timer(0.05).timeout
	_equal(Place.here.id, "lagoon", "arrived in a garden that was locked")
	_check(Commands.run("go lagoon").contains("already"), "already there")
