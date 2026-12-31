extends Node
## Quick checks of the rules that need no window. Run with tests/run.sh.

var _failures := 0
var _checks := 0


func _ready() -> void:
	_test_calendar()
	_test_growth_scaling()
	_test_clock()
	_test_profile_sanitizing()
	_test_pose_sanitizing()
	_test_land()
	_test_sky()
	_test_lighting_detail()
	_test_solo_session()
	await _test_walking()
	await _test_bouncing()
	await _test_startup()
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAILED: ", what)


func _equal(actual: Variant, expected: Variant, what: String) -> void:
	_check(actual == expected, "%s: expected %s, got %s" % [what, expected, actual])


func _test_calendar() -> void:
	_equal(GardenCalendar.label(1), "Spring 1, Year 1", "first day")
	_equal(GardenCalendar.label(28), "Spring 28, Year 1", "last day of spring")
	_equal(GardenCalendar.label(29), "Summer 1, Year 1", "first day of summer")
	_equal(GardenCalendar.label(112), "Winter 28, Year 1", "last day of the year")
	_equal(GardenCalendar.label(113), "Spring 1, Year 2", "second year")


func _test_growth_scaling() -> void:
	_equal(GardenCalendar.to_game_days(30), 9, "radish")
	_equal(GardenCalendar.to_game_days(110), 34, "tomato")
	_equal(GardenCalendar.to_game_days(240), 74, "garlic")
	_equal(GardenCalendar.to_game_days(365), 112, "one year")
	_equal(GardenCalendar.to_game_days(365 * 3), 168, "three years")
	_equal(GardenCalendar.to_game_days(365 * 10), 364, "titan arum")


func _test_clock() -> void:
	var clock := DayClock.new()
	clock.hour = DayClock.DAY_START_HOUR
	_check(not clock.advance(DayClock.REAL_SECONDS_PER_DAY - 1.0), "the day lasts until its end")
	_check(clock.advance(2.0), "the day ends after 15 minutes")
	clock = DayClock.new()
	clock.hour = DayClock.DAY_START_HOUR
	_equal(DayClock.day_length(6), 30.0 * 60.0, "with six gardens a day is half an hour")
	_check(not clock.advance(30.0 * 60.0 - 1.0, 6) and clock.advance(2.0, 6), "and lasts exactly that long")
	_equal(clock.day, 2, "day after midnight")
	_equal(clock.hour, DayClock.DAY_START_HOUR, "morning hour")
	clock.hour = 12.0
	_equal(clock.time_label(), "12:00 PM", "noon")
	clock.hour = 6.99
	_equal(clock.time_label(), "6:50 AM", "time shows in tens of minutes")


func _test_profile_sanitizing() -> void:
	var profile := GnomeProfile.sanitize({"name": "  " + "x".repeat(5000), "hat": 99, "top": "crown", "bottom": "boots", "top_dye": 7, "hair": []})
	_equal(profile["name"].length(), GnomeProfile.MAX_NAME_LENGTH, "long name is cut")
	_equal(profile["hat"], Garment.hats.size() - 1, "hat stays in range")
	_equal([profile["top"], profile["bottom"], profile["top_dye"], profile["hair"]], ["wool_coat", "trousers", "olive", "short"], "only clothes that exist, each in its own slot")
	var dressed := GnomeProfile.create("Moss", 1, {"gender": "woman", "top": "t_shirt", "top_dye": "sky", "shoes": "sandals"})
	_equal(GnomeProfile.sanitize(dressed), dressed, "a finished look passes unchanged")
	_equal([dressed["skin"], dressed["hair_dye"]], ["rosy", "cream"], "older looks keep their skin and hair")
	var odd := GnomeProfile.sanitize({"skin": "plaid", "hair_dye": 3})
	_equal([odd["skin"], odd["hair_dye"]], ["rosy", "cream"], "only skin tones and hair colors that exist")
	_equal(GnomeProfile.sanitize({"name": 7, "hat": "red", "beard": "long"}), GnomeProfile.create("Gnome", 0), "wrong types")
	var woman := GnomeProfile.with_gender(GnomeProfile.create("Moss", 0), "woman")
	_equal([woman["gender"], woman["hair"], woman["beard"]], ["woman", "braids", false], "hair follows a change of gender")
	woman["hair"] = "bun"
	var man := GnomeProfile.with_gender(woman, "man")
	_equal([man["gender"], man["hair"], man["beard"]], ["man", "bun", false], "but not once it was picked")
	_equal(GnomeProfile.sanitize({"name": "\n\t "})["name"], "Gnome", "blank name")


func _test_pose_sanitizing() -> void:
	_equal(Session.sanitize_pose({}), {}, "empty pose")
	_equal(Session.sanitize_pose({"position": Vector3(NAN, 0, 0)}), {}, "broken position")
	var pose: Dictionary = Session.sanitize_pose({"position": Vector3(9999, 0, 0), "yaw": INF, "pitch": 40.0})
	_equal(pose["position"].x, Session.WORLD_LIMIT, "position stays in the world")
	_equal(pose["yaw"], 0.0, "broken yaw")
	_check(pose["pitch"] <= PI / 2.0, "pitch stays in range")


func _test_land() -> void:
	var map := Place.here.map()
	for corner: Vector2 in [Vector2.ZERO, MapData.GARDEN_HALF, -MapData.GARDEN_HALF]:
		_equal(map.height_at(corner.x, corner.y), 0.0, "garden is flat at %s" % corner)
	_check(map.height_at(map.pond.x, map.pond.y) < MapData.WATER_LEVEL, "the pond holds water")
	_check(map.path_distance(Vector2(-10.0, -15.0)) < 0.01, "the path passes the cottage")
	_check(map.path_distance(Vector2.ZERO) > 5.0, "no path crosses the garden")
	_equal(MapData.new(Place.here.land).heights, map.heights, "every build makes the same land")
	_check(Place.here == Place.find(Place.HOME), "joining or loading at home finds the land that is already built")


func _test_sky() -> void:
	_equal(SkyRig.darkness(12.0), 0.0, "noon is bright")
	_equal(SkyRig.darkness(23.0), 1.0, "night is dark")
	for hour: float in [6.0, 12.0, 20.0]:
		_check(SkyRig.sun_direction(hour).y > 0.0, "the sun is up at %s" % hour)
	for hour: float in [21.0, 23.9]:
		_check(SkyRig.moon_direction(hour).y > 0.0, "the moon is up at %s" % hour)


func _test_lighting_detail() -> void:
	var previous := Settings.light_detail
	var rig := SkyRig.new()
	var weather := WeatherView.new()
	add_child(rig)
	var forward := RenderingServer.get_current_rendering_method() == "forward_plus"
	for lighter in [false, true, false]:
		Settings.light_detail = lighter
		Settings.changed.emit()
		var enhanced: bool = forward and not lighter
		_equal(rig._environment.ssao_enabled, enhanced, "occlusion follows renderer and detail")
		_equal(rig._environment.ssil_enabled, enhanced, "bounce follows renderer and detail")
		_equal(rig._light.light_angular_distance, 0.0, "a sun without a size keeps small shadows free of pinstripes")
		weather.overcast = 0.0
		rig.show_sky(12.0, weather)
		var clear := rig._light.light_energy
		var shadow := rig._light.shadow_opacity
		weather.overcast = 1.0
		rig.show_sky(12.0, weather)
		_check(rig._light.light_energy < clear and rig._light.shadow_opacity < shadow, "clouds soften sunlight and shadows")
		rig.show_sky(SkyRig.SUNSET, weather)
		_equal(rig._light.light_energy, 0.0, "no direct light during handover")
	Settings.light_detail = previous
	Settings.changed.emit()
	rig.free()
	weather.free()


func _test_solo_session() -> void:
	Session.start_solo(GnomeProfile.create("Moss", 1))
	_check(Session.is_host(), "a solo player hosts their own garden")
	_equal(Session.roster.size(), 1, "solo roster")
	Session.clock.hour = 23.5
	Session.skip_hours(1.0)
	_equal(Session.clock.day, 2, "skipping past midnight starts a day")
	Session.leave()
	_check(not Session.is_active(), "leaving ends the session")


## Walks a gnome from the cottage into the garden, and into the hedge.
func _test_walking() -> void:
	var world := World.new()
	add_child(world)
	Session.start_solo(GnomeProfile.create("Moss", 0))
	# A log somewhere in the grass would stop the walk to the hedge on some days.
	Session.garden.wilds.standing.clear()
	world.enter()
	var gnome := world.own_gnome()
	gnome.set_physics_process(false)
	await _walk_to(gnome, Vector2(0.0, -12.5))
	await _walk_to(gnome, Vector2(0.0, 0.0))
	_check(Vector2(gnome.position.x, gnome.position.z).length() < 0.5, "a gnome can walk through the gate")
	_check(absf(gnome.position.y) < 0.1, "feet stay on the lawn")
	await _walk_to(gnome, Vector2(0.0, 12.5))
	await _walk_to(gnome, Vector2(8.0, 60.0), 900)
	var reach := Vector2(gnome.position.x, gnome.position.z).length()
	_check(reach > 38.0 and reach < MapData.EDGE_RADIUS, "the hedge stops gnomes, at %.1f" % reach)
	Session.leave()
	world.queue_free()


func _test_bouncing() -> void:
	var world := World.new()
	add_child(world)
	Session.start_solo(GnomeProfile.create("Moss", 0))
	world.enter()
	var gnome := world.own_gnome()
	gnome.set_physics_process(false)
	var mushroom: Node3D = get_tree().get_first_node_in_group(Gnome.BOUNCY)
	gnome.position = mushroom.position + Vector3.UP * (mushroom.scale.y + 1.0)
	var highest := 0.0
	for step in 90:
		await get_tree().physics_frame
		gnome.walk(Vector2.ZERO, false, 1.0 / Engine.physics_ticks_per_second)
		highest = maxf(highest, gnome.velocity.y)
	_check(highest > Gnome.BOUNCE_SPEED - 1.0, "mushrooms are springy, rose at %.1f" % highest)
	Session.leave()
	world.queue_free()


func _test_startup() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var window := get_viewport().get_visible_rect().size
	for screen: Control in main.get_node("Screen").get_children():
		_equal(screen.size, window, "%s fills the window" % screen.get_script().get_global_name())
	await _test_studio_intro(main)
	var logo: Rect2 = main._menu._logo.get_global_rect()
	var panel: Rect2 = main._menu._panel.get_global_rect()
	_check(logo.size.y > 0.0 and logo.end.y < panel.position.y, "the title sits above the menu")
	_equal(logo.position.x, panel.position.x, "the title lines up with the left edge of the menu")
	_equal(logo.size.x, panel.size.x, "the title matches the menu width")
	var previous_mode := Input.mouse_mode
	_check(not Controls._use_free_mouse("Windows", []), "desktop gameplay captures the mouse by default")
	_check(Controls._use_free_mouse("Windows", ["--free-mouse"]), "desktop capture can be disabled")
	_check(Controls._use_free_mouse("headless", []), "headless runs simulate capture")
	var previous_simulation := Controls.simulate_mouse
	Controls.simulate_mouse = true
	main._capture_mouse()
	_equal(Controls.mouse_mode, Input.MOUSE_MODE_CAPTURED, "playtests enable gameplay input")
	_equal(Input.mouse_mode, previous_mode, "playtests leave the desktop cursor alone")
	Controls.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Controls.simulate_mouse = previous_simulation
	main.queue_free()


func _test_studio_intro(main: Node) -> void:
	_check(main._menu.visible, "embedded playtests open directly on the menu")
	main._play_intro()
	var intro: ColorRect = main._screen.get_child(-1)
	var player: VideoStreamPlayer = intro._player
	_check(player.is_playing() and player.material is ShaderMaterial, "the studio film plays with its transparency mask")
	_equal(player.bus, &"Effects", "the studio audio follows the effects volume")
	_equal(intro.color, ProjectSettings.get_setting("application/boot_splash/bg_color"), "the loading colour continues behind the film")
	_check(not main._menu.visible and not main.world.is_processing(), "the title and garden sounds wait for the film")
	var press := InputEventKey.new()
	press.keycode = KEY_ENTER
	press.pressed = true
	get_viewport().push_input(press)
	await get_tree().process_frame
	await get_tree().process_frame
	press.echo = true
	get_viewport().push_input(press)
	_check(player.is_playing(), "a key held at startup cannot dismiss the film")
	_equal(player.size, Vector2.ONE * minf(intro.size.x, intro.size.y), "the artwork stays square")
	press.echo = false
	get_viewport().push_input(press)
	_check(not player.is_playing(), "skipping stops the studio audio")
	press.pressed = false
	get_viewport().push_input(press)
	await get_tree().process_frame
	_check(main._menu.visible and main.world.is_processing(), "skipping reveals the title")
	_check(get_viewport().gui_get_focus_owner() == main._menu._play and not Session.is_active(), "Enter skips without starting a garden")


func _walk_to(gnome: Gnome, target: Vector2, max_steps := 400) -> void:
	for step in max_steps:
		var offset := target - Vector2(gnome.position.x, gnome.position.z)
		if offset.length() < 0.2:
			return
		gnome.face(atan2(-offset.x, -offset.y))
		await get_tree().physics_frame
		gnome.walk(Vector2(0.0, -1.0), true, 1.0 / Engine.physics_ticks_per_second)
