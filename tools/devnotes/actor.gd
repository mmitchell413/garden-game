extends Node
## Plays the game for the dev bridge, in the sandboxed copy only: does a list of steps with real
## input, waits and checks, and stops at the first that fails. tools/devmcp.py describes the
## steps to Claude. Positions are window pixels, as in screenshots.
##
## Each step has one of these, and its options:
##   {"do": "walk_to 0 -11"}   any step of tools/playtest.sh except shot
##   {"wait": seconds}         {"wait_for": check, "timeout": seconds}      {"expect": check}
##   {"press": action, "seconds": held}   {"hold": action}   {"release": action}
##   {"key": "F1" or "Ctrl+Z"} {"text": "typed into the field that has the focus"}
##   {"click": "button text" or {"text", "node" or "pos"}, "button": "left" or "right"}
##   {"scroll": {"pos": [x, y], "amount": notches, more than 0 is down}}
##   {"drag": {"from": [x, y], "to": [x, y]}}
##   {"new_garden": true}      {"load": path of a note's garden, "settings": {}}
##   {"place": {"position": [x, y, z], "yaw": degrees, "pitch": degrees, "tool": name}}
##   {"screenshot": {"scale", "crop"}}    {"pause": true or false}
## A check is {"text": on screen}, {"no_text": ...}, {"window": open page}, {"log": text logged
## since the list began}, {"no_errors": true} or {"path": "garden.coins", "op": "== != > < >= <=
## contains", "value": ...}.

const Probe := preload("res://tools/devnotes/probe.gd")
const PlaySteps := preload("res://tools/play_steps.gd")

const MAIN_SCENE := "res://scenes/main.tscn"
const LONGEST_WAIT := 120.0
const FRAMES_PER_SECOND := 60.0

var bridge: Node

var _steps := PlaySteps.new()
var _mouse := Vector2.ZERO
var _since := 0


func _ready() -> void:
	add_child(_steps)


func run(steps: Array) -> Dictionary:
	_since = bridge.live_log.seq if bridge.live_log else 0
	var shots: Array[String] = []
	var done := 0
	var error := ""
	for step: Variant in steps:
		error = await _do(step, shots) if step is Dictionary else "a step has to be an object"
		if error != "":
			break
		done += 1
	await _frames(1)
	var report := {"ok": error == "", "steps_done": done, "of": steps.size()}
	if error != "":
		report["failed_step"] = steps[done]
		report["error"] = error
	if bridge.live_log:
		var bad: Array = bridge.live_log.query(_since, ["error", "warning"], "", 8)
		if not bad.is_empty():
			report["errors"] = bad.map(func(entry: Dictionary) -> String: return entry["msg"])
		var printed: Array = bridge.live_log.query(_since, ["print"], "", 12)
		if not printed.is_empty():
			report["printed"] = printed.map(func(entry: Dictionary) -> String: return entry["msg"])
		report["seq"] = bridge.live_log.seq
	if not shots.is_empty():
		report["screenshots"] = shots
	var player := Probe.player(get_tree())
	report["now"] = {"windows": Probe.windows(get_tree()), "date": GardenCalendar.label(Session.clock.day),
		"time": Session.clock.time_label(), "position": player.get("position"), "prompt": player.get("prompt", "")}
	return report


## Returns why the step could not be done, or nothing.
func _do(step: Dictionary, shots: Array[String]) -> String:
	if step.has("do"):
		_steps.main = Probe.main(get_tree())
		if _steps.main == null:
			return "the game's main scene is not open"
		var line := str(step["do"])
		if line.begins_with("shot"):
			return "use a screenshot step"
		return "" if await _steps.run(line) else "unknown or impossible: %s" % line
	if step.has("wait"):
		await _frames(roundi(clampf(step["wait"], 0.0, LONGEST_WAIT) * FRAMES_PER_SECOND))
	elif step.has("wait_for"):
		return await _wait_for(step["wait_for"], float(step.get("timeout", 15.0)))
	elif step.has("expect"):
		var why := check(step["expect"])
		return "" if why == "" else "expectation failed: " + why
	elif step.has("press") or step.has("hold") or step.has("release"):
		return await _use_action(step)
	elif step.has("key"):
		var key := OS.find_keycode_from_string(str(step["key"]))
		if key == KEY_NONE:
			return "unknown key '%s'" % step["key"]
		for is_down: bool in [true, false]:
			_send_key(key, 0, is_down)
			await _frames(2)
	elif step.has("text"):
		for letter in str(step["text"]):
			for is_down: bool in [true, false]:
				_send_key(KEY_NONE, letter.unicode_at(0), is_down)
		await _frames(2)
	elif step.has("click"):
		return await _click(step["click"], str(step.get("button", "left")))
	elif step.has("scroll"):
		var at := _point(step["scroll"].get("pos", [get_tree().root.size.x / 2, get_tree().root.size.y / 2]))
		var amount := int(step["scroll"].get("amount", 1))
		_move_mouse(at)
		for i in mini(absi(amount), 30):
			for is_down: bool in [true, false]:
				_send_button(at, MOUSE_BUTTON_WHEEL_DOWN if amount > 0 else MOUSE_BUTTON_WHEEL_UP, is_down)
		await _frames(2)
	elif step.has("drag"):
		await _drag(_point(step["drag"].get("from")), _point(step["drag"].get("to")))
	elif step.has("new_garden"):
		return await _open_garden("")
	elif step.has("load"):
		return await _open_garden(str(step["load"]), step.get("settings", {}))
	elif step.has("place"):
		return await _place(step["place"])
	elif step.has("screenshot"):
		var shot: Dictionary = await bridge.screenshot(step["screenshot"] if step["screenshot"] is Dictionary else {})
		if shot.has("error"):
			return shot["error"]
		shots.append(shot["path"])
	elif step.has("pause"):
		get_tree().paused = bool(step["pause"])
	else:
		return "unknown step"
	return ""


## Why a check does not hold, or nothing if it does.
func check(wanted: Variant) -> String:
	if not wanted is Dictionary:
		return "a check has to be an object"
	if wanted.has("text") or wanted.has("no_text"):
		var text := str(wanted.get("text", wanted.get("no_text", ""))).to_lower()
		var is_there := Probe.ui(get_tree(), 1000).any(func(item: Dictionary) -> bool: return str(item["text"]).to_lower().contains(text))
		if wanted.has("text"):
			return "" if is_there else "'%s' is not on screen" % text
		return "'%s' is on screen" % text if is_there else ""
	if wanted.has("window"):
		var open := Probe.windows(get_tree())
		return "" if open.any(func(name: String) -> bool: return name.contains(str(wanted["window"]))) else "open now: %s" % ", ".join(open)
	if wanted.has("log"):
		return "" if not bridge.live_log.query(_since, [], str(wanted["log"]), 1).is_empty() else "nothing logged with '%s'" % wanted["log"]
	if wanted.has("no_errors"):
		var bad: Array = bridge.live_log.query(_since, ["error"], "", 3)
		return "" if bad.is_empty() else "errors: %s" % bad[0]["msg"]
	if wanted.has("path"):
		var names := str(wanted["path"]).split(".")
		var value: Variant = Probe.read(get_tree(), names[0])
		for part in names.slice(1):
			if value is Dictionary and value.has(part):
				value = value[part]
			elif value is Array and part.is_valid_int() and part.to_int() < value.size():
				value = value[part.to_int()]
			else:
				return "there is nothing at %s" % wanted["path"]
		return "" if compare(value, str(wanted.get("op", "==")), wanted.get("value")) else "%s is %s" % [wanted["path"], value]
	return "unknown check"


static func compare(value: Variant, op: String, wanted: Variant) -> bool:
	if op == "contains":
		return str(value).contains(str(wanted))
	var is_number := (value is int or value is float) and (wanted is int or wanted is float)
	match op:
		"==": return is_equal_approx(value, wanted) if is_number else str(value) == str(wanted)
		"!=": return not compare(value, "==", wanted)
		">": return is_number and value > wanted
		"<": return is_number and value < wanted
		">=": return is_number and value >= wanted
		"<=": return is_number and value <= wanted
	return false


func _wait_for(wanted: Variant, seconds: float) -> String:
	# In game time, which can run faster or slower than the clock on the wall.
	var frames_left := clampf(seconds, 0.0, LONGEST_WAIT) * FRAMES_PER_SECOND
	var why := check(wanted)
	while why != "" and frames_left > 0.0:
		await _frames(6)
		frames_left -= 6.0
		why = check(wanted)
	return "" if why == "" else "timed out: " + why


## Opens a new garden, or a copy of the one kept with a note. Only ever in the sandbox, because
## it takes the place of the garden saved there.
func _open_garden(from: String, looks := {}) -> String:
	if from != "" and GardenStore.open(from).is_empty():
		return "%s is not a garden this version can read" % from
	var main := Probe.main(get_tree())
	if main == null:
		get_tree().change_scene_to_file(MAIN_SCENE)
		await _frames(5)
		main = Probe.main(get_tree())
	elif Session.is_active():
		main._return_to_menu()
		await _frames(2)
	for path: String in [GardenStore.DEFAULT_PATH, GardenStore.DEFAULT_PATH + ".old"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	if from != "" and DirAccess.copy_absolute(from, ProjectSettings.globalize_path(GardenStore.DEFAULT_PATH)) != OK:
		return "could not copy %s" % from
	for key: String in looks:
		if key in Probe.LOOKS:
			Settings.set(key, type_convert(looks[key], typeof(Settings.get(key))))
	Settings.save()
	main._start_solo()
	await _frames(30)
	return ""


func _place(where: Dictionary) -> String:
	var gnome := Probe.own_gnome(get_tree())
	if gnome == null:
		return "nobody is in the garden"
	if where.has("position"):
		var at: Array = where["position"]
		gnome.stand_at(Vector3(at[0], at[1], at[2]))
	gnome.face(deg_to_rad(where.get("yaw", rad_to_deg(gnome.rotation.y))))
	gnome.pitch = deg_to_rad(where.get("pitch", rad_to_deg(gnome.pitch)))
	if where.has("tool"):
		var tool := Garden.TOOL_NAMES.find(str(where["tool"]))
		if tool < 0:
			return "there is no tool '%s'" % where["tool"]
		gnome.belt.choose(tool as Garden.Tool)
	await _frames(20)
	return ""


func _use_action(step: Dictionary) -> String:
	var action := str(step.get("press", step.get("hold", step.get("release", ""))))
	if not InputMap.has_action(action):
		return "unknown action '%s'" % action
	if not step.has("release"):
		_send_action(action, true)
	if step.has("press"):
		await _frames(maxi(2, roundi(clampf(step.get("seconds", 0.05), 0.0, LONGEST_WAIT) * FRAMES_PER_SECOND)))
	if not step.has("hold"):
		_send_action(action, false)
	await _frames(2)
	return ""


## Presses the first key or mouse button of an action.
func _send_action(action: String, is_down: bool) -> void:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey or event is InputEventMouseButton:
			var press := event.duplicate()
			press.pressed = is_down
			if press is InputEventMouseButton:
				press.position = _mouse
				press.global_position = _mouse
			_send(press)
			return
	var plain := InputEventAction.new()
	plain.action = action
	plain.pressed = is_down
	_send(plain)


func _click(target: Variant, button_name: String) -> String:
	var wanted: Dictionary = target if target is Dictionary else {"text": str(target)}
	var at := Vector2.ZERO
	if wanted.has("pos"):
		at = _point(wanted["pos"])
	else:
		var items := Probe.ui(get_tree(), 1000).filter(func(item: Dictionary) -> bool: return not item.has("disabled"))
		var found: Array
		if wanted.has("node"):
			found = items.filter(func(item: Dictionary) -> bool: return item["path"].ends_with(str(wanted["node"])))
		else:
			var text := str(wanted.get("text", "")).to_lower()
			items = items.filter(func(item: Dictionary) -> bool: return item["clickable"])
			found = items.filter(func(item: Dictionary) -> bool: return item["text"].to_lower() == text)
			if found.is_empty():
				found = items.filter(func(item: Dictionary) -> bool: return item["text"].to_lower().contains(text))
		if found.is_empty():
			var names := PackedStringArray()
			for item: Dictionary in items:
				if item["clickable"] and item["text"] != "" and names.size() < 30:
					names.append(item["text"])
			return "nothing to click for %s. On screen: %s" % [wanted, ", ".join(names)]
		# The last is drawn on top.
		var box: Array = found.back()["rect"]
		at = Vector2(box[0] + box[2] / 2.0, box[1] + box[3] / 2.0)
	var button := MOUSE_BUTTON_RIGHT if button_name == "right" else MOUSE_BUTTON_LEFT
	_move_mouse(at)
	await _frames(2)
	for is_down: bool in [true, false]:
		_send_button(at, button, is_down)
		await _frames(3)
	return ""


func _drag(from: Vector2, to: Vector2) -> void:
	_move_mouse(from)
	await _frames(2)
	_send_button(from, MOUSE_BUTTON_LEFT, true)
	await _frames(2)
	for i in range(1, 9):
		_move_mouse(from.lerp(to, i / 8.0), MOUSE_BUTTON_MASK_LEFT)
		await _frames(1)
	_send_button(to, MOUSE_BUTTON_LEFT, false)
	await _frames(3)


func _send_key(code: Key, letter: int, is_down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code & KEY_CODE_MASK as Key
	event.physical_keycode = event.keycode
	event.ctrl_pressed = code & KEY_MASK_CTRL
	event.shift_pressed = code & KEY_MASK_SHIFT
	event.alt_pressed = code & KEY_MASK_ALT
	event.unicode = letter
	event.pressed = is_down
	_send(event)


## Leaves screen_relative alone, so it never turns the gnome's head. The "look" step does that.
func _move_mouse(at: Vector2, held := 0) -> void:
	var event := InputEventMouseMotion.new()
	event.button_mask = held
	event.position = at
	event.global_position = at
	event.relative = at - _mouse
	_mouse = at
	_send(event)


func _send_button(at: Vector2, button: MouseButton, is_down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = button
	event.pressed = is_down
	_send(event)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


static func _point(pair: Variant) -> Vector2:
	return Vector2(pair[0], pair[1]) if pair is Array and pair.size() == 2 else Vector2.ZERO
