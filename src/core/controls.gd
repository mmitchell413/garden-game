extends Node
## Which keys and buttons do what, and what they are called on screen. Autoloaded as Controls.
##
## Text that names a key holds the action in braces, as in "Press {build}", and fill() puts
## in the key or button this player really has, so the words follow a change of keys and a
## switch between keyboard and controller.

## The player picked up another device, or changed a key.
signal changed

const AXIS_PRESS := 0.5
const STICK_REST := 0.18
## Movement of the mouse or a stick smaller than this is not someone picking it up.
const MOUSE_NOISE := 3.0
const STICK_NOISE := 0.5

## Action -> what it does, in the order of the settings page.
const CHANGEABLE: Dictionary[String, String] = {
	"move_forward": "Walk forward", "move_back": "Walk back", "move_left": "Walk left",
	"move_right": "Walk right", "skip_along": "Skip along", "jump": "Hop",
	"use_tool": "Use tool", "right_tool": "Right tool, or turn a decoration", "next_seed": "Next seeds, or turn a piece",
	"interact": "Talk, sleep, travel or brush flowers", "build": "Build", "move_piece": "Move a piece", "take_back": "Take a piece back",
	"menu": "Open the menu", "calendar": "Today and calendar", "inventory": "Inventory", "journal": "Journal",
	"places": "Places", "camera": "Camera and album", "wave": "Wave", "pass_hour": "Wait one hour when alone",
	"toggle_view": "Switch first and third person",
	"agree": "Say yes to a trip", "decline": "Say no to a trip",
}
## Keys of the actions that open the menu.
const MENU_KEYS: Dictionary[String, Key] = {"menu": KEY_TAB, "inventory": KEY_I, "places": KEY_M}
## A controller reaches these through the menu, so they go by the name of its button.
const MENU_ACTIONS: Array[String] = ["calendar", "journal", "places"]
## A device number no real controller takes, for presses that a script or a test makes.
const SCRIPTED_PAD := 99
const PAD_BUTTONS: Dictionary[String, JoyButton] = {
	"jump": JOY_BUTTON_A, "interact": JOY_BUTTON_X, "next_seed": JOY_BUTTON_Y, "take_back": JOY_BUTTON_B,
	"move_piece": JOY_BUTTON_X, "tool_previous": JOY_BUTTON_LEFT_SHOULDER, "tool_next": JOY_BUTTON_RIGHT_SHOULDER,
	"skip_along": JOY_BUTTON_LEFT_STICK, "wave": JOY_BUTTON_RIGHT_STICK, "build": JOY_BUTTON_DPAD_UP,
	"group_previous": JOY_BUTTON_DPAD_LEFT, "group_next": JOY_BUTTON_DPAD_RIGHT, "inventory": JOY_BUTTON_DPAD_DOWN,
	"camera": JOY_BUTTON_DPAD_LEFT, "toggle_view": JOY_BUTTON_B,
	"menu": JOY_BUTTON_BACK, "pass_hour": JOY_BUTTON_DPAD_RIGHT, "pause": JOY_BUTTON_START,
	"agree": JOY_BUTTON_Y, "decline": JOY_BUTTON_B,
}
## Action -> axis, and which way along it.
const PAD_AXES := {
	"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
	"move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0],
	"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
	"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
	"use_tool": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "right_tool": [JOY_AXIS_TRIGGER_LEFT, 1.0],
}
const STICKS: Array[String] = ["move_left", "move_right", "move_forward", "move_back", "look_left", "look_right", "look_up", "look_down"]
const KEYCAPS := preload("res://assets/fonts/GardenKeys.ttf")
## Private glyph ranges in GardenKeys, indexed by the key printed on this keyboard.
const ASCII_CAP := 0xe100
const SPECIAL_CAP := 0xe200
const MOUSE_CAP := 0xe300
const LATIN_CAP := 0xe400
const MOUSE_NAMES := {
	MOUSE_BUTTON_LEFT: "Click", MOUSE_BUTTON_RIGHT: "Right click", MOUSE_BUTTON_MIDDLE: "Middle click",
	MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5",
}
const ARROWS := "D-pad "
const SHARED_NAMES := {
	JOY_BUTTON_DPAD_UP: ARROWS + "up", JOY_BUTTON_DPAD_DOWN: ARROWS + "down",
	JOY_BUTTON_DPAD_LEFT: ARROWS + "left", JOY_BUTTON_DPAD_RIGHT: ARROWS + "right",
}
const XBOX_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "Left stick press", JOY_BUTTON_RIGHT_STICK: "Right stick press",
	JOY_BUTTON_BACK: "View button", JOY_BUTTON_START: "Menu button", "left": "LT", "right": "RT",
}
const PLAYSTATION_NAMES := {
	JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle", JOY_BUTTON_LEFT_SHOULDER: "L1",
	JOY_BUTTON_RIGHT_SHOULDER: "R1", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_BACK: "Create button", JOY_BUTTON_START: "Options button", "left": "L2", "right": "R2",
}
## Nintendo has the same places with other letters.
const NINTENDO_NAMES := {
	JOY_BUTTON_A: "B", JOY_BUTTON_B: "A", JOY_BUTTON_X: "Y", JOY_BUTTON_Y: "X", JOY_BUTTON_LEFT_SHOULDER: "L",
	JOY_BUTTON_RIGHT_SHOULDER: "R", JOY_BUTTON_LEFT_STICK: "Left stick press", JOY_BUTTON_RIGHT_STICK: "Right stick press",
	JOY_BUTTON_BACK: "Minus", JOY_BUTTON_START: "Plus", "left": "ZL", "right": "ZR",
}

## GardenButtons.ttf uses private glyphs in this order. Nintendo's face
## buttons have neutral wood finishes and follow the letters on its controller.
const PAD_GLYPHS := [
	"A", "B", "X", "Y", "Cross", "Circle", "Square", "Triangle",
	"LB", "RB", "LT", "RT", "View button", "Menu button", "Minus", "Plus",
	"L1", "R1", "L2", "R2", "L3", "R3", "L", "R",
	"ZL", "ZR", "Left stick", "Right stick", "D-pad up", "D-pad down", "D-pad left", "D-pad right",
	"Switch A", "Switch B", "Switch X", "Switch Y", "Create button", "Options button", "Left stick press", "Right stick press",
]
const FIRST_GLYPH := 0xe000

## Whether the last thing touched was a controller.
var is_pad := false

## Scripted input needs the same gameplay and menu transitions without moving,
## hiding or confining the desktop cursor.
var simulate_mouse := _use_free_mouse(DisplayServer.get_name(), OS.get_cmdline_user_args())
var mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE:
	get:
		return mouse_mode if simulate_mouse else Input.mouse_mode
	set(value):
		if simulate_mouse:
			mouse_mode = value
		else:
			Input.mouse_mode = value

## Set in a copy of the game that a tool plays, so the menu does not open when its window is
## not in front.
var ignores_focus := false

var _pad_names := XBOX_NAMES
var _active_pad := -1
var _triggers_down: Dictionary[int, bool] = {}
## Action -> the keyboard and mouse events it came with.
var _first_events: Dictionary[String, Array] = {}


func _use_free_mouse(display: String, args: PackedStringArray) -> bool:
	return display == "headless" or "--free-mouse" in args


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action: String in MENU_KEYS:
		if not InputMap.has_action(action):
			var key := InputEventKey.new()
			key.physical_keycode = MENU_KEYS[action]
			key.device = -1
			_add(action, key)
	for action: String in CHANGEABLE:
		_first_events[action] = InputMap.action_get_events(action)
	for action: String in PAD_AXES:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_set_deadzone(action, STICK_REST if action in STICKS else AXIS_PRESS)
	# Scripted presses come from a pad of their own, which also gives every action a button to name.
	_bind_buttons(SCRIPTED_PAD, true)
	_bind_axes(SCRIPTED_PAD, true)
	Input.joy_connection_changed.connect(_joy_changed)
	for device in Input.get_connected_joypads():
		_joy_changed(device, true)
	_apply_keys()


## Flight sticks, pedals and shifters can rest at -1 on what would be a gamepad stick, or hold
## what would be a button down for as long as they are plugged in. Only gamepads are listened to.
func _joy_changed(device: int, connected: bool) -> void:
	if not connected and device == _active_pad:
		_active_pad = -1
	if connected and not Input.is_joy_known(device):
		return
	_bind_axes(device, connected)
	_bind_buttons(device, connected)


func _bind_buttons(device: int, connected: bool) -> void:
	var buttons := PAD_BUTTONS.duplicate()
	# Godot only gives these keys of the keyboard.
	buttons.merge({"ui_accept": JOY_BUTTON_A, "ui_cancel": JOY_BUTTON_B})
	for action: String in buttons:
		var button := InputEventJoypadButton.new()
		button.button_index = buttons[action]
		button.device = device
		if connected:
			_add(action, button)
		elif InputMap.has_action(action):
			InputMap.action_erase_event(action, button)


func _bind_axes(device: int, connected: bool) -> void:
	for action: String in PAD_AXES:
		var motion := InputEventJoypadMotion.new()
		motion.axis = PAD_AXES[action][0]
		motion.axis_value = PAD_AXES[action][1]
		motion.device = device
		if connected:
			InputMap.action_add_event(action, motion)
		else:
			InputMap.action_erase_event(action, motion)


func _add(action: String, event: InputEvent) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_add_event(action, event)


func _input(event: InputEvent) -> void:
	if ((event is InputEventJoypadButton or event is InputEventJoypadMotion) and event.device != SCRIPTED_PAD
			and not Input.is_joy_known(event.device)):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		# One squeeze sends many movements. Only the first and last mean something.
		var is_down: bool = event.axis_value > AXIS_PRESS
		if is_down == _triggers_down.get(event.axis, false):
			get_viewport().set_input_as_handled()
		_triggers_down[event.axis] = is_down
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > STICK_NOISE):
		_pick_up(true, event.device)
		if mouse_mode == Input.MOUSE_MODE_VISIBLE:
			mouse_mode = Input.MOUSE_MODE_HIDDEN
		_find_focus(event)
	elif event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative.length() > MOUSE_NOISE):
		_pick_up(false, 0)
		if mouse_mode == Input.MOUSE_MODE_HIDDEN:
			mouse_mode = Input.MOUSE_MODE_VISIBLE


func _pick_up(pad: bool, device: int) -> void:
	if pad == is_pad and (not pad or device == _active_pad):
		return
	if pad:
		_active_pad = device
		var layout := names_for(Input.get_joy_name(device))
		if is_pad and layout == _pad_names:
			return
		_pad_names = layout
	is_pad = pad
	changed.emit()


static func names_for(joy: String) -> Dictionary:
	var title := joy.to_lower()
	for word: String in ["dualsense", "dualshock", "playstation", "ps3", "ps4", "ps5", "sony"]:
		if title.contains(word):
			return PLAYSTATION_NAMES
	for word: String in ["nintendo", "switch", "joy-con"]:
		if title.contains(word):
			return NINTENDO_NAMES
	return XBOX_NAMES


## A controller needs a button to start from, so give it the first one on the open page.
func _find_focus(event: InputEvent) -> void:
	if mouse_mode == Input.MOUSE_MODE_CAPTURED or get_viewport().gui_get_focus_owner():
		return
	for action: String in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_accept"]:
		if event.is_action(action):
			var first := _first_button(get_tree().root)
			if first:
				first.grab_focus()
				get_viewport().set_input_as_handled()
			return


## The newest page is last in the tree, so look from the end.
func _first_button(root: Node) -> Control:
	var pages := root.find_children("*", "PanelContainer", true, false)
	pages.reverse()
	for page: Control in pages:
		if not page.is_visible_in_tree():
			continue
		for button: BaseButton in page.find_children("*", "BaseButton", true, false):
			if button.is_visible_in_tree() and not button.disabled and button.focus_mode == Control.FOCUS_ALL:
				return button
	return null


## Puts this player's own keys or buttons into a line of text.
func fill(text: String) -> String:
	if not text.contains("{"):
		return text
	if text.contains("{walk}") or text.contains("{the_walk}"):
		var walk := _glyph("Left stick") if is_pad else _walking_keys()
		text = text.replace("{walk}", walk).replace("{the_walk}", walk)
	var look := _glyph("Right stick") if is_pad else String.chr(MOUSE_CAP)
	text = text.replace("{look}", look).replace("{the_look}", look)
	var use := button_for("use_tool")
	text = text.replace("{press_use}", "press %s" % use)
	text = text.replace("{hold}", _hold_name("use_tool"))
	text = text.replace("{hold_take_back}", _hold_name("take_back"))
	text = text.replace("{drag}", "%s, move, then %s again" % [use, use] if Settings.tap_to_hold
		else "Hold %s and move" % use if is_pad else "%s and drag" % use)
	if text.contains("{tools}"):
		var tools := "%s and %s" % [button_for("tool_previous"), button_for("tool_next")] if is_pad \
			else "%s to %s or %s" % [keycap(KEY_1), keycap(KEY_9), mouse_icon(MOUSE_BUTTON_MIDDLE)]
		text = text.replace("{tools}", tools)
	if text.contains("{groups}"):
		var groups := "%s and %s" % [button_for("group_previous"), button_for("group_next")] if is_pad \
			else "%s to %s" % [keycap(KEY_1), keycap(KEY_8)]
		text = text.replace("{groups}", groups)
	for action in InputMap.get_actions():
		var mark := "{%s}" % action
		if text.contains(mark):
			text = text.replace(mark, button_for(action))
	return text


func _hold_name(action: String) -> String:
	var button := button_for(action)
	if Settings.tap_to_hold:
		return button
	return "Hold %s" % button


## Keep the plain binding names available for settings and unrecognized controls.
func button_for(action: String) -> String:
	return _glyph(name_of(action)) if is_pad else key_icon(action)


## Settings always shows the keyboard binding, including while a pad is in use.
func key_icon(action: String) -> String:
	var event := _own_event(action)
	if event is InputEventMouseButton:
		return mouse_icon(event.button_index)
	if event is InputEventKey:
		return keycap(event.physical_keycode) if event.physical_keycode else _printed_cap(event.keycode)
	return "?"


static func mouse_icon(button: MouseButton) -> String:
	if button in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return String.chr(MOUSE_CAP + MOUSE_BUTTON_MIDDLE) + keycap(KEY_UP if button == MOUSE_BUTTON_WHEEL_UP else KEY_DOWN)
	return String.chr(MOUSE_CAP + button) if button in MOUSE_NAMES else "Mouse %d" % button


static func keycap(physical: Key) -> String:
	return _printed_cap(_printed_key(physical))


static func _printed_cap(key: Key) -> String:
	var glyph := 0
	if key >= KEY_SPECIAL and key < KEY_SPECIAL + 256:
		glyph = SPECIAL_CAP + key - KEY_SPECIAL
	elif key >= 32 and key <= 126:
		glyph = ASCII_CAP + String.chr(key).to_upper().unicode_at(0)
	elif key >= 161 and key < 384:
		var upper := String.chr(key).to_upper()
		if upper.length() == 1:
			glyph = LATIN_CAP + upper.unicode_at(0)
	if glyph and KEYCAPS.has_char(glyph):
		return String.chr(glyph)
	return OS.get_keycode_string(key)


func _glyph(binding: String) -> String:
	var key := binding
	if _pad_names == NINTENDO_NAMES and binding in ["A", "B", "X", "Y"]:
		key = "Switch " + binding
	var index := PAD_GLYPHS.find(key)
	return String.chr(FIRST_GLYPH + index) if index >= 0 else binding


func name_of(action: String) -> String:
	if is_pad and action in MENU_ACTIONS:
		return name_of("menu")
	if is_pad and action in STICKS:
		return "Left stick" if action.begins_with("move_") else "Right stick"
	if is_pad and PAD_AXES.has(action):
		return _pad_names["left" if PAD_AXES[action][0] == JOY_AXIS_TRIGGER_LEFT else "right"]
	for event in InputMap.action_get_events(action):
		if is_pad and event is InputEventJoypadButton:
			return SHARED_NAMES.get(event.button_index, _pad_names.get(event.button_index, "?"))
		if not is_pad and (event is InputEventKey or event is InputEventMouseButton):
			return event_name(event)
	return "?"


func _walking_keys() -> String:
	var keys := ""
	for action: String in ["move_forward", "move_left", "move_back", "move_right"]:
		keys += key_icon(action)
	return keys


static func _printed_key(physical: Key) -> Key:
	# Num Lock can make the OS report a keypad button as a navigation key.
	if physical >= KEY_SPECIAL or DisplayServer.get_name() == "headless":
		return physical
	var printed := DisplayServer.keyboard_get_label_from_physical(physical)
	return printed if printed else physical


static func event_name(event: InputEvent) -> String:
	if event is InputEventMouseButton:
		return MOUSE_NAMES.get(event.button_index, "Mouse %d" % event.button_index)
	var press := event as InputEventKey
	var text := OS.get_keycode_string(_printed_key(press.physical_keycode) if press.physical_keycode else press.keycode)
	return "Esc" if text == "Escape" else text


## Gives an action another key. An action that already had that key takes the old one.
## Returns false for keys that cannot be used.
func rebind(action: String, event: InputEvent) -> bool:
	var code := _code_of(event)
	if code == 0 or _is_second_key(code):
		return false
	var old := _code_of(_own_event(action))
	for other: String in CHANGEABLE:
		if other != action and _code_of(_own_event(other)) == code:
			Settings.keys[other] = old
	Settings.keys[action] = code
	_apply_keys()
	return true


## The arrow keys always walk as well.
func _is_second_key(code: int) -> bool:
	for action in _first_events:
		for event: InputEvent in _first_events[action].slice(1):
			if _code_of(event) == code:
				return true
	return false


func reset_keys(bindings := {}) -> void:
	Settings.keys = bindings.duplicate()
	_apply_keys()


## The first key or mouse button of an action.
func _own_event(action: String) -> InputEvent:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey or event is InputEventMouseButton:
			return event
	return null


func _code_of(event: InputEvent) -> int:
	if event is InputEventMouseButton:
		# The wheel changes tools.
		return -event.button_index if MOUSE_NAMES.has(event.button_index) else 0
	if event is InputEventKey:
		var key: Key = event.physical_keycode
		var is_taken := key == KEY_ESCAPE or key == KEY_NONE or (key >= KEY_0 and key <= KEY_9)
		return 0 if is_taken else key
	return 0


## A player may have given Tab, I or M to something else before the menu used them. The menu
## then takes the key that this left free.
func _make_room() -> void:
	for action: String in MENU_KEYS:
		if Settings.keys.has(action):
			continue
		for other: String in Settings.keys:
			if Settings.keys[other] == MENU_KEYS[action] and _first_events.has(other):
				var free := _code_of(_first_events[other][0])
				if not Settings.keys.values().has(free):
					Settings.keys[action] = free
				break


func _apply_keys() -> void:
	_make_room()
	for action in _first_events:
		var events: Array = _first_events[action].duplicate()
		var code: Variant = Settings.keys.get(action, 0)
		if code is int and code != 0:
			events[0] = _event_for(code)
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				events.append(event)
		InputMap.action_erase_events(action)
		for event: InputEvent in events:
			InputMap.action_add_event(action, event)
	changed.emit()


func _event_for(code: int) -> InputEvent:
	if code < 0:
		var click := InputEventMouseButton.new()
		click.button_index = -code as MouseButton
		click.device = -1
		return click
	var press := InputEventKey.new()
	press.physical_keycode = code as Key
	press.device = -1
	return press


## The key of an action, whatever is in the player's hands.
func key_name(action: String) -> String:
	var event := _own_event(action)
	return event_name(event) if event else "None"
