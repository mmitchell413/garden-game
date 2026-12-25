extends Node
## Developer notes, the live log and the dev bridge (tools/devnotes). Run with tests/run.sh.

const Actor := preload("res://tools/devnotes/actor.gd")
const Bridge := preload("res://tools/devnotes/bridge.gd")
const DevNotes := preload("res://tools/devnotes/devnotes.gd")
const LiveLog := preload("res://tools/devnotes/live_log.gd")
const Marks := preload("res://tools/devnotes/marks.gd")
const NoteWindow := preload("res://tools/devnotes/note_window.gd")
const Pick := preload("res://tools/devnotes/pick.gd")
const Probe := preload("res://tools/devnotes/probe.gd")
const MAIN_SCENE := preload("res://scenes/main.tscn")

var _checks := 0
var _failures := 0
var _root := ProjectSettings.globalize_path("user://devnotes_test/.devnotes")
var _main: Node


func _ready() -> void:
	_clear(_root)
	_test_f1_is_free()
	_test_marks()
	_test_comparing()
	_test_pick()
	await _test_log()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	# Not Main's own start, which would open the garden saved on this computer.
	Session.start_solo(GnomeProfile.create("Tester", 1, 1))
	_main._enter_garden()
	for i in 5:
		await get_tree().process_frame
	_check(not get_tree().root.has_node(DevNotes.NODE_NAME), "a game inside a test has no notes of its own")
	_test_probe()
	await _test_note()
	await _test_pause()
	await _test_bridge()
	_clear(_root.get_base_dir())
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAILED: ", what)


func _equal(actual: Variant, expected: Variant, what: String) -> void:
	_check(actual == expected, "%s: expected %s, got %s" % [what, expected, actual])


func _test_f1_is_free() -> void:
	for action in InputMap.get_actions():
		for event in InputMap.action_get_events(action):
			_check(not (event is InputEventKey and event.physical_keycode == KEY_F1), "%s does not use F1" % action)


func _test_marks() -> void:
	var state := {
		"ui": [
			{"rect": [0, 0, 800, 600], "text": "Card", "class": "Label", "script": "a.gd", "path": "A"},
			{"rect": [100, 100, 80, 30], "text": "Sell", "class": "Button", "script": "b.gd", "path": "B"},
			{"rect": [700, 500, 50, 20], "text": "Far", "class": "Button", "script": "c.gd", "path": "C"},
		],
		"things": [{"screen": [130, 120], "name": "radish"}, {"screen": [600, 100], "name": "pea"}, {"name": "behind"}],
	}
	var arrow := {"issue": 1, "role": "problem", "tool": "arrow", "points": [Vector2(10, 10), Vector2(120, 110)], "blank": false}
	var under := Marks.under([arrow], 1, state)
	_equal(under["ui"].map(func(item: Dictionary) -> String: return item["text"]), ["Sell", "Card"], "the smallest control at the tip comes first")
	_equal(under["things"].map(func(thing: Dictionary) -> String: return thing["name"]), ["radish"], "only what is near the tip")
	_equal(Marks.under([arrow], 2, state)["ui"].size(), 0, "another issue's marks do not count")
	_equal(Marks.bbox({"tool": "circle", "points": [Vector2(100, 100), Vector2(130, 140)]}), Rect2(50, 50, 100, 100), "room of a circle")
	_equal(Marks.serialize(arrow)["points"], [[10, 10], [120, 110]], "points in a note")


func _test_comparing() -> void:
	_check(Actor.compare(5.0, ">", 4), "more than")
	_check(Actor.compare(5, "==", 5.0), "whole and decimal numbers are the same")
	_check(not Actor.compare("abc", ">", 1), "words are not more than numbers")
	_check(Actor.compare("Spring 1", "contains", "Spring"), "contains")


func _test_pick() -> void:
	var holder := Node3D.new()
	add_child(holder)
	var camera := Camera3D.new()
	holder.add_child(camera)
	camera.position = Vector3(0.0, 1.0, 5.0)
	camera.make_current()
	for z: float in [0.0, -3.0]:
		var box := MeshInstance3D.new()
		box.name = "Near" if z == 0.0 else "Far"
		box.mesh = BoxMesh.new()
		box.position = Vector3(0.0, 1.0, z)
		holder.add_child(box)
	var view := Pick.view_of(get_tree())
	var middle: Vector2 = view["size"] / 2.0
	var hit := Pick.at(get_tree(), view, middle)
	_equal(hit.get("point"), [0.0, 1.0, 0.5], "the front of the nearest box")
	_equal(hit["things"].map(func(thing: Dictionary) -> String: return thing["path"].get_file()), ["Near", "Far"], "nearest first")
	_check(Pick.pixel_of(view, Vector3(0.0, 1.0, 0.0)).distance_to(middle) < 0.01, "a place in the middle of the view")
	var aside := Vector3(1.2, 0.4, 0.3)
	var towards := Pick.direction(view, Pick.pixel_of(view, aside))
	_check(towards.angle_to(aside - camera.position) < 0.001, "to the screen and back")
	_equal(Pick.pixel_of(view, Vector3(0.0, 1.0, 9.0)), Vector2.INF, "behind the camera")
	_equal(Pick.at(get_tree(), view, Vector2.ZERO), {}, "nothing in the corner")
	holder.free()


func _test_log() -> void:
	var live := LiveLog.new()
	live.root = _root
	add_child(live)
	var from := live.seq
	live.add("print", "Alpha")
	live.add("print", "Alpha")
	live.add("error", "Broken pipe")
	_equal(live.query(from).size(), 2, "repeats share a line")
	_equal(live.query(from)[0]["n"], 2, "and are counted")
	_equal(live.query(from, ["error"]).size(), 1, "one kind")
	_equal(live.query(from, [], "broken").size(), 1, "matching text")
	Session.told.emit("The peas are up")
	_equal(live.query(from, ["event"], "told The peas are up").size(), 1, "signals of Session")
	Session.sleepers_changed.emit()
	_equal(live.query(from, ["event"], "sleepers_changed").size(), 1, "signals with nothing to say")
	_check(FileAccess.get_file_as_string(live.path).contains("Broken pipe"), "written as it happens")
	live.free()


func _test_probe() -> void:
	_check(Probe.main(get_tree()) == _main, "finds the main scene inside another")
	var found := Probe.collect(get_tree())
	_equal(found["game"]["mode"], "solo", "mode")
	_equal(found["garden"]["coins"], Session.garden.market.coins, "coins")
	_equal(found["player"]["tool"], "shovel", "tool")
	_check(found["things"].any(func(thing: Dictionary) -> bool: return thing["kind"] == "piece"), "the first bed is there")
	var layout := Session.garden.layout
	var bench := layout.next_id
	layout.put(bench, DecorSpots.create(PieceKind.find("bench"), Vector3(1.0, 0.0, 0.5), PI / 2.0, true))
	var benches := Probe.things(get_tree(), 1000).filter(func(thing: Dictionary) -> bool: return thing["name"] == "bench")
	layout.drop(bench)
	_equal(benches.size(), 1, "a decoration that stands on no square")
	if benches.size() == 1:
		_equal(benches[0]["at"], Pick.numbers(MapData.ROOM + Vector3(1.0, 0.0, 0.5)), "and where it is in the cottage")
		_equal([benches[0]["turn"], benches[0]["inside"]], [90, true], "and how it stands")
	_check(not JSON.stringify(found["settings"]).contains("address"), "no addresses in a note")
	_check(JSON.parse_string(JSON.stringify(found)) is Dictionary, "all of it fits in a file")
	_equal(Probe.windows(get_tree()), [] as Array[String], "nothing open")
	_main._hud.open_menu("journal")
	_check(Probe.windows(get_tree())[0].begins_with("menu: journal"), "an open page")
	_main._hud.close_cards()


func _test_note() -> void:
	var window := NoteWindow.new()
	window.root = _root
	window.setup(null, Probe.collect(get_tree()), [{"kind": "error", "msg": "boom"}, {"kind": "print", "msg": "hi"}], Pick.view_of(get_tree()))
	get_tree().root.add_child(window)
	window.send()
	_equal(window.saved_path, "", "an empty note is not saved")
	window.set_issue_text(0, "the label is cut off")
	window.add_issue().text = "make the button larger"
	window.add_issue()  # Left empty.
	window.markup().add_mark([Vector2(1, 1), window._view["size"] / 2.0])
	Session.garden.market.coins = 4321
	window.send()
	var note: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(window.saved_path))
	_equal(note["issues"].map(func(issue: Dictionary) -> String: return issue["text"]), ["the label is cut off", "make the button larger"], "issues")
	_equal(note["issues"][1]["status"], "new", "waiting")
	_equal(note["marks"].size(), 1, "marks")
	_equal(note["errors"].size(), 1, "errors")
	_equal(GardenStore.open(_root.path_join(note["save"])).get("garden").market.coins, 4321, "the garden can be opened again")
	_check(window.is_queued_for_deletion(), "closes once saved")
	await get_tree().process_frame


func _test_pause() -> void:
	var notes := DevNotes.new()
	notes.root = _root
	add_child(notes)
	Controls.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var window: NoteWindow = await notes.open_note()
	_check(get_tree().paused, "the garden waits behind a note")
	_equal(Controls.mouse_mode, Input.MOUSE_MODE_VISIBLE, "the mouse is free to write")
	window.close()
	_check(not get_tree().paused, "and goes on after it")
	_equal(Controls.mouse_mode, Input.MOUSE_MODE_CAPTURED, "with the mouse back in the game")
	window = await notes.open_note()
	_main._hud.open_menu("game")
	window.close()
	_equal(Controls.mouse_mode, Input.MOUSE_MODE_VISIBLE, "but not while a page is open")
	_main._hud.close_cards()
	var mode := Session.mode
	Session.mode = Session.Mode.HOST
	window = await notes.open_note()
	await get_tree().process_frame
	_check(not get_tree().paused, "friends are never paused")
	window.close()
	Session.mode = mode
	await get_tree().process_frame
	notes.free()


func _test_bridge() -> void:
	var bridge := Bridge.new()
	bridge.root = _root
	add_child(bridge)
	_check(not (await bridge.handle("act", {"steps": [{"wait": 0}]}))["ok"], "never plays the person's own game")
	_check(not (await bridge.handle("quit", {}))["ok"], "or closes it")
	_check((await bridge.handle("state", {"sections": ["garden"]}))["result"]["garden"].has("coins"), "but can look")
	await bridge.handle("state", {"sections": ["windows"]})
	_equal((await bridge.handle("state", {"sections": ["windows"], "changes_only": true}))["result"], {}, "nothing changed, nothing sent")
	_equal((await bridge.handle("state", {"sections": ["things"], "limit": 2}))["result"]["things"].size(), 2, "a limit")
	var stranger := StreamPeerTCP.new()
	_equal(stranger.connect_to_host("127.0.0.1", bridge.port), OK, "the port is open")
	var has_sent := false
	for i in 200:
		await get_tree().process_frame
		stranger.poll()
		if stranger.get_status() == StreamPeerTCP.STATUS_CONNECTED and not has_sent:
			stranger.put_data("POST / HTTP/1.1\n{\"cmd\":\"quit\"}\n".to_utf8_buffer())
			has_sent = true
		if has_sent and stranger.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			break
	_check(has_sent and stranger.get_status() != StreamPeerTCP.STATUS_CONNECTED, "whoever has no token is cut off")
	bridge.control = true
	var done: Dictionary = (await bridge.handle("act", {"steps": [
		{"do": "coins 777"}, {"expect": {"path": "garden.coins", "value": 777}}, {"press": "menu"}, {"expect": {"window": "menu"}},
		{"key": "Escape"}, {"place": {"position": [3.0, 0.5, 6.0], "yaw": 90, "tool": "trowel"}},
		{"expect": {"path": "player.tool", "value": "trowel"}}, {"expect": {"path": "player.yaw", "value": 90}}, {"expect": {"text": "no such words"}},
	]}))["result"]
	_equal([done["steps_done"], done["ok"]], [8, false], "stops at the first step that fails: %s" % done.get("error"))
	bridge.free()


func _clear(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for inner in DirAccess.get_directories_at(folder):
		_clear(folder.path_join(inner))
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
