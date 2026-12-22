extends Node
## Checks of invites, keys, settings, sounds and art. Run with tests/run.sh.

const EVERY_SOUND: Array[String] = [
	"dig", "till", "plant", "water", "snip", "pick", "pull", "knock", "step_grass", "step_stone",
	"step_wood", "step_snow", "step_sand", "page", "tap", "dull", "coins", "door", "robin", "songbird",
	"dove", "owl", "gull", "bee", "frog", "voice", "thunder", "cue_sprout", "cue_harvest", "cue_discover",
	"cue_night", "tune_title", "tune_spring", "tune_summer", "tune_autumn", "tune_winter", "tune_market",
	"tune_night",
]

var _failures := 0
var _checks := 0


func _ready() -> void:
	_test_garden_kit()
	_test_gnome()
	_test_painted_materials()
	_test_tools()
	_test_invites()
	_test_private_addresses()
	_test_sounds()
	_test_soundscape()
	_test_key_names()
	_test_changing_keys()
	_test_controller()
	_test_no_mark_is_left()
	_test_guide()
	_test_journal_ui()
	_test_door()
	_test_opening_to_friends()
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAILED: ", what)


func _equal(actual: Variant, expected: Variant, what: String) -> void:
	_check(actual == expected, "%s: expected %s, got %s" % [what, expected, actual])


func _test_garden_kit() -> void:
	for scene in [GardenKit.CAN, GardenKit.GRIP, GardenKit.WAVE, GardenKit.SLEEVE,
			GardenKit.POST, GardenKit.BOARD, GardenKit.TOMATO, GardenKit.CALYX, GardenKit.RADISH]:
		var mesh := GardenKit.mesh(scene)
		_equal(mesh.get_surface_count(), 1, scene.resource_path + " has one painted surface")
		var arrays := mesh.surface_get_arrays(0)
		var count: int = arrays[Mesh.ARRAY_VERTEX].size()
		_equal(arrays[Mesh.ARRAY_COLOR].size(), count, scene.resource_path + " has vertex colors")
		_check(arrays[Mesh.ARRAY_INDEX].size() > 0, scene.resource_path + " is indexed")
	for kind in ["basic_bed", "raised_bed"]:
		for size: Vector2i in [Vector2i(1, 3), Vector2i(6, 2)]:
			var model := PieceModel.create(PieceKind.find(kind), size)
			var bounds := (model.get_child(0) as MeshInstance3D).mesh.get_aabb()
			var extra := Vector2(bounds.size.x, bounds.size.z) - Vector2(size) * MapData.SQUARE
			_check(extra.x > 0.0 and extra.y > 0.0 and extra.x < 0.65 and extra.y < 0.65,
				"%s rails fit the footprint %s" % [kind, size])
			model.free()
	for crop in ["radish", "tomato"]:
		var species := Species.find(crop)
		var look := {"size": 1.0, "fruit": 1.0, "bare": false}
		var plant := PlantShapes.mesh_for(species, look, 0)
		_equal(plant.get_surface_count(), 1, crop + " batches fruit with leaves")
		var arrays := plant.surface_get_arrays(0)
		_equal(arrays[Mesh.ARRAY_TEX_UV].size(), arrays[Mesh.ARRAY_VERTEX].size(), crop + " has wind data")


func _test_gnome() -> void:
	var model := GnomeModel.new()
	var profiles: Array[Dictionary] = []
	for i in GnomeProfile.HAT_COLORS.size():
		profiles.append(GnomeProfile.create("Gnome", i, i))
	for neighbor in Neighbor.all():
		profiles.append(neighbor.look)
	for profile in profiles:
		model.dress(profile)
		var parts := model.find_children("*", "MeshInstance3D", true, false)
		var meshes := parts.map(func(part: MeshInstance3D) -> Mesh: return part.mesh)
		_check(GardenKit.mesh(GnomeModel.HATS[profile["hat"]]) in meshes, "hat follows profile")
		_equal(GardenKit.mesh(GnomeModel.BEARD) in meshes, profile.get("hair", "beard") == "beard", "beard follows profile")
		_equal(GardenKit.mesh(GnomeModel.BRAIDS) in meshes, profile.get("hair") == "braids", "braids follow profile")
	model.hold_tool(Garden.Tool.CAN)
	model.swing_tool()
	model.animate(GnomeModel.SWING_SECONDS * 0.5, 0.0, 0.0)
	_check((model._arms[1].basis * model._held.basis * Vector3.FORWARD).y < 0, "rose tips down")
	model.animate(GnomeModel.SWING_SECONDS, 0.0, 0.0)
	for arm in model._arms:
		_check(arm.scale.is_equal_approx(Vector3.ONE), "sleeves return to resting length")
	model.free()


func _test_painted_materials() -> void:
	var root := Node3D.new()
	var coat := GnomeProfile.COAT_COLORS[0]
	var sleeve := GardenKit.part(root, GardenKit.SLEEVE, GardenKit.Finish.WOOL, coat)
	var second := GardenKit.part(root, GnomeModel.COAT, GardenKit.Finish.WOOL, coat)
	var felt := GardenKit.part(root, GnomeModel.HATS[0], GardenKit.Finish.FELT, coat)
	_check(sleeve.material_override == second.material_override, "matching wool shares a material")
	_check(sleeve.material_override != felt.material_override, "felt keeps its own brushwork")
	var can := ToolModel.create(Garden.Tool.CAN)
	root.add_child(can)
	var metal := (can.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
	_equal(metal.get_shader_parameter("finish"), GardenKit.Finish.TIN, "watering can uses tin")
	root.free()


func _test_tools() -> void:
	for tool in [Garden.Tool.SHOVEL, Garden.Tool.HOE, Garden.Tool.TROWEL, Garden.Tool.SHEARS, Garden.Tool.BASKET]:
		var model := ToolModel.create(tool)
		var shears: bool = tool == Garden.Tool.SHEARS
		_equal(model.get_child_count(), 2 if shears else 1, "tool has one mesh per moving part")
		for part: MeshInstance3D in model.get_children():
			var arrays := part.mesh.surface_get_arrays(0)
			_check(arrays[Mesh.ARRAY_COLOR] != null, "tool carries painted vertex colours")
			var material := part.material_override as ShaderMaterial
			var finish := GardenKit.Finish.WICKER if tool == Garden.Tool.BASKET else GardenKit.Finish.TOOL
			_equal(material.get_shader_parameter("finish"), finish, "tool uses its painted finish")
		if shears:
			var upper := model.get_child(0) as MeshInstance3D
			var lower := model.get_child(1) as MeshInstance3D
			_check(upper.position == lower.position, "blades share a pivot")
			model.snip(1.0)
			_check(is_zero_approx(upper.rotation.y - lower.rotation.y), "blades meet")
			model.snip(0.0)
			_check(upper.rotation.y < 0 and lower.rotation.y > 0, "blades reopen")
		model.free()


func _test_invites() -> void:
	var key := Invite.new_key()
	_check(key > 0 and key < 1 << Invite.KEY_BITS, "a key fits its place")
	for address: String in ["203.0.113.7", "255.255.255.254", "1.0.0.1"]:
		for port: int in [Session.DEFAULT_PORT, 50123]:
			var code := Invite.write(address, port, key)
			_equal(code.length(), 14 if port == Session.DEFAULT_PORT else 19, "length of %s" % code)
			_check(Invite.looks_like_code(code), "%s is taken for a code" % code)
			var typed := code.to_lower().replace("-", " ").replace("0", "o").replace("1", "l")
			var found := Invite.read(typed)
			_check(found != null, "%s can be read" % typed)
			if found:
				_equal([found.address, found.port, found.key], [address, port, key], "what is in %s" % code)
	var good := Invite.write("203.0.113.7", Session.DEFAULT_PORT, key)
	var caught := 0
	for i in good.length():
		if good[i] != "-":
			var slip := good
			slip[i] = "7" if good[i] != "7" else "8"
			caught += int(Invite.read(slip) == null)
	_check(caught >= 11, "a wrong letter is noticed, %d of 12" % caught)
	for text: String in ["", "hello", "192.168.1.20", "7KQ2-M9XD"]:
		_check(Invite.read(text) == null, "\"%s\" is no code" % text)
	_check(not Invite.looks_like_code("192.168.1.20"), "an address is not taken for a code")


func _test_private_addresses() -> void:
	for address: String in ["10.0.0.4", "192.168.1.2", "172.20.0.1", "100.64.3.3", "127.0.0.1", "169.254.0.9"]:
		_check(Invite.is_private(address), "%s stays inside" % address)
	for address: String in ["203.0.113.7", "172.32.0.1", "100.128.0.1", "8.8.8.8"]:
		_check(not Invite.is_private(address), "%s is on the internet" % address)


func _test_sounds() -> void:
	for sound in EVERY_SOUND:
		_check(Sounds.find(sound) != null, "there is a sound for %s" % sound)
	for tool in Garden.TOOL_NAMES.size():
		_check(Sounds.find(GardenView.TOOL_SOUNDS[tool]) != null, "the %s can be heard" % Garden.TOOL_NAMES[tool])
	for kind in PieceKind.all():
		_check(Sounds.find("step_" + kind.tread) != null, "steps on the %s can be heard" % kind.title)
	for sound in Soundscape.LOOPS:
		var stream := Sounds.find_loop(sound)
		_check(stream != null and stream.get("loop"), "%s goes on and on" % sound)
	var first := Sounds.find("dig")
	for i in 6:
		var next := Sounds.find("dig")
		_check(next != first, "the same sound never comes twice in a row")
		first = next


func _test_soundscape() -> void:
	var view := WeatherView.new()
	var map := Place.here.map()
	for kind: DayWeather.Kind in DayWeather.Kind.values():
		var today := DayWeather.new()
		today.kind = kind
		for hour: float in [7.0, 13.0, 23.0]:
			var levels := Soundscape.levels_for(hour, today, view, map, Vector2.ZERO)
			for sound in levels:
				_check(levels[sound] >= 0.0 and levels[sound] <= 1.0, "%s stays gentle" % sound)
			for i in 10:
				var who := Soundscape.caller(hour, today, view, map)
				_check(who == "" or Sounds.find(who) != null, "%s can be heard" % who)
	view.free()


func _test_key_names() -> void:
	_equal(Controls.fill("Press {build} now"), "Press B now", "a key in a line")
	_equal(Controls.fill("{walk}"), "WASD", "walking keys")
	_equal(Controls.fill("{use_tool}, {hold}, {drag}"), "Click, Hold click, Click and drag", "mouse words")
	Settings.tap_to_hold = true
	_equal(Controls.fill("{hold} / {drag}"), "Click / Click, move, then click again", "words without holding")
	Settings.tap_to_hold = false


func _test_changing_keys() -> void:
	var press := InputEventKey.new()
	press.physical_keycode = KEY_J
	_check(Controls.rebind("build", press), "J can be used for building")
	_equal(Controls.key_name("build"), "J", "the new key")
	_equal(Controls.key_name("journal"), "B", "the action that had it takes the old one")
	press.pressed = true
	_check(press.is_action_pressed("build") and not press.is_action_pressed("journal"), "the new key works")
	for key: Key in [KEY_ESCAPE, KEY_3]:
		press.physical_keycode = key
		_check(not Controls.rebind("wave", press), "%s stays as it is" % OS.get_keycode_string(key))
	var rebound := Settings.keys.duplicate()
	Controls.reset_keys()
	_equal([Controls.key_name("build"), Controls.key_name("journal")], ["B", "J"], "the usual keys")
	Controls.reset_keys(rebound)
	_equal(Controls.key_name("build"), "J", "undo restores the previous bindings")
	Controls.reset_keys()
	press.physical_keycode = KEY_UP
	_check(not Controls.rebind("wave", press), "the arrow keys cannot be given away")
	_check(press.is_action_pressed("move_forward"), "the arrow keys still walk")


func _test_controller() -> void:
	_equal(Controls.names_for("PS5 Controller")[JOY_BUTTON_A], "Cross", "PlayStation names")
	_equal(Controls.names_for("Nintendo Switch Pro Controller")[JOY_BUTTON_A], "B", "Nintendo names")
	_equal(Controls.names_for("Xbox Series Controller")[JOY_BUTTON_A], "A", "Xbox names")
	Controls.is_pad = true
	_equal(Controls.fill("{walk}, {hold}, {interact}, {build}, {calendar}"), "Left stick, Hold RT, X, D-pad up, View button", "names on a controller")
	for action: String in Controls.CHANGEABLE:
		_check(Controls.name_of(action) != "?", "%s has a button" % action)
	Controls.is_pad = false
	var press := InputEventJoypadButton.new()
	press.pressed = true
	press.button_index = JOY_BUTTON_A
	_check(press.is_action_pressed("ui_accept"), "A presses a menu button")
	press.button_index = JOY_BUTTON_B
	_check(press.is_action_pressed("ui_cancel"), "B closes a page")
	var motion := InputEventJoypadMotion.new()
	motion.axis = JOY_AXIS_RIGHT_X
	motion.axis_value = -1.0
	motion.device = 100
	Controls._bind_axes(100, true)
	_check(motion.is_action("look_left"), "a mapped gamepad can turn left")
	motion.device = 101
	_check(not motion.is_action("look_left"), "an unrelated joystick cannot turn the camera")
	Controls._bind_axes(100, false)
	motion.device = 100
	_check(not motion.is_action("look_left"), "a disconnected gamepad frees its device number")


## Every key named in the game's text is one that exists.
func _test_no_mark_is_left() -> void:
	var mark := RegEx.create_from_string("\\{[a-z_0-9]+\\}")
	for folder: String in ["garden", "ui", "player"]:
		for file in DirAccess.get_files_at("res://src/%s" % folder):
			if file.ends_with(".gd"):
				for found in mark.search_all(FileAccess.get_file_as_string("res://src/%s/%s" % [folder, file])):
					_check(not Controls.fill(found.get_string()).contains("{"), "%s in %s is filled in" % [found.get_string(), file])


func _test_journal_ui() -> void:
	_equal(SettingsCard._display_value("main_volume", 0.8), "80%", "volume readout")
	_equal(SettingsCard._display_value("grass_density", 0.35), "35%", "grass readout")
	_equal(SettingsCard._display_value("field_of_view", 75.0), "75°", "camera angle")
	_equal(SettingsCard._display_value("stick_speed", 1.25), "1.25×", "controller speed")
	var current := Place.new()
	current.id = Place.here.id
	_equal(TravelCard.state_text(current, Market.new()), "You are here", "travel identifies the current garden by ID")
	_equal(CozyTheme.REGIONS.size(), CozyTheme.Art.size(), "one region for each painted sprite")


func _test_guide() -> void:
	var garden := Garden.new()
	var far := Vector3(-9.5, 0.0, -15.0)
	var bed := garden.layout.beds()[0]
	var near := MapData.area_middle(garden.layout.area_of(bed))
	var slot := garden.layout.area_of(bed).position * Garden.SLOTS_PER_SQUARE
	_equal(GuideCard.step_of(garden, 1, far), 0, "the guide starts at the gate")
	_equal(GuideCard.step_of(garden, 1, near), 1, "the bed is found")
	garden.use(Garden.Tool.SHOVEL, slot, "radish")
	_equal(GuideCard.step_of(garden, 1, far), 2, "then it is raking")
	garden.use(Garden.Tool.HOE, slot, "radish")
	_equal(GuideCard.step_of(garden, 1, far), 3, "then planting")
	garden.use(Garden.Tool.TROWEL, slot, "radish")
	_equal(GuideCard.step_of(garden, 1, far), 4, "then watering")
	garden.use(Garden.Tool.CAN, slot, "radish")
	_equal(GuideCard.step_of(garden, 1, far), 5, "then sleep")
	_equal(GuideCard.step_of(garden, 2, far), GuideCard.STEPS.size(), "and then the guide is done")
	_equal(GuideCard.step_of(Garden.new(), 40, far), GuideCard.STEPS.size(), "no guide in an old garden")


func _test_opening_to_friends() -> void:
	Session.start_solo(GnomeProfile.create("Fern", 0, 0))
	Session.skip_hours(2.0)
	var hour := Session.clock.hour
	_equal(Session.open_to_friends(24777), OK, "a garden can be opened while you play")
	_equal([Session.mode, Session.clock.hour, Session.roster.size()], [Session.Mode.HOST, hour, 1], "and stays as it was")
	Session.leave()
	_equal(Session.door_key, 0, "a closed garden has no code")


func _test_door() -> void:
	_equal(Session._why_not_enter(Session.PROTOCOL, 0, true), "", "friends at home need no code")
	_check(Session._why_not_enter(Session.PROTOCOL - 1, 0, true) != "", "another version stays out")
	_check(Session._why_not_enter(Session.PROTOCOL, 0, false) != "", "nobody comes in from the internet uninvited")
	Session.door_key = 77
	_equal(Session._why_not_enter(Session.PROTOCOL, 77, false), "", "the right code opens the door")
	for i in Session.WRONG_CODES:
		_check(Session._why_not_enter(Session.PROTOCOL, i, false) != "", "a wrong code does not")
	_check(Session._why_not_enter(Session.PROTOCOL, 77, false) != "", "after many wrong codes the door stays shut for a while")
	_equal(Session._why_not_enter(Session.PROTOCOL, 0, true), "", "but not for friends at home")
	Session._shut_until = 0
	Session.door_key = Session.OPEN_DOOR
	_equal(Session._why_not_enter(Session.PROTOCOL, 0, false), "", "a door opened by hand needs no code")
	Session.leave()
