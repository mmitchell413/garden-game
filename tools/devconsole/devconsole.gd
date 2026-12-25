extends CanvasLayer
## The developer console: ` opens it, and commands.gd does what is typed. See docs/DEV_CONSOLE.md.
##
## Only there when the game runs from the project: tools/ is left out of every release. It sits
## beside the current scene, like the developer notes. The garden goes on behind it, so what a
## command does can be seen at once.

const Self := preload("res://tools/devconsole/devconsole.gd")
const Commands := preload("res://tools/devconsole/commands.gd")

const NODE_NAME := "DevConsole"
## Under the window of a developer note, which can be written about the console too.
const LAYER := 125
const HEIGHT := 380.0
const MOST_REMEMBERED := 50
## This many endings are shown for Tab.
const MOST_ENDINGS := 40

var _panel := PanelContainer.new()
var _answers := RichTextLabel.new()
var _line := LineEdit.new()
var _said: Array[String] = []
## Which of the earlier lines is shown. The size of _said means the new one.
var _at := 0
var _mouse_was := Input.MOUSE_MODE_VISIBLE
var _focus_was: Control


static func attach(tree: SceneTree) -> void:
	if not OS.has_feature("editor") or tree.root.has_node(NODE_NAME):
		return
	var console := Self.new()
	console.name = NODE_NAME
	# The root is still busy adding the scene that asks for this.
	tree.root.add_child.call_deferred(console)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = LAYER
	visible = false
	# Clicks beside the panel stay here, so that typing is never lost to the game.
	var rest := Control.new()
	rest.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rest.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			_line.grab_focus())
	add_child(rest)
	_panel.theme = CozyTheme.create()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_panel.custom_minimum_size.y = HEIGHT
	var back := StyleBoxFlat.new()
	back.bg_color = Color(CozyTheme.INK, 0.93)
	back.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", back)
	add_child(_panel)
	var box := VBoxContainer.new()
	_panel.add_child(box)
	_answers.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_answers.scroll_following = true
	_answers.selection_enabled = true
	_answers.focus_mode = Control.FOCUS_NONE
	_answers.add_theme_color_override("default_color", CozyTheme.PAPER)
	_answers.add_theme_font_size_override("normal_font_size", 20)
	box.add_child(_answers)
	_line.placeholder_text = "give coins 500"
	_line.keep_editing_on_text_submit = true
	_line.context_menu_enabled = false
	_line.text_submitted.connect(submit)
	box.add_child(_line)
	_say("Developer console. Type help for the commands. Tab completes, Up brings back earlier lines, Esc closes.")


func is_open() -> bool:
	return visible


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not get_tree().get_nodes_in_group("dev_note").is_empty():
		return
	if key.physical_keycode == KEY_QUOTELEFT:
		if not visible and _is_writing_elsewhere():
			return
		get_viewport().set_input_as_handled()
		if key.pressed and not key.echo:
			close() if visible else open()
		return
	if not visible:
		return
	match key.keycode:
		KEY_ESCAPE:
			if key.pressed:
				close()
		KEY_TAB:
			if key.pressed:
				_complete()
		KEY_UP:
			if key.pressed:
				_recall(-1)
		KEY_DOWN:
			if key.pressed:
				_recall(1)
		_:
			return
	get_viewport().set_input_as_handled()


func _is_writing_elsewhere() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	return focus is LineEdit or focus is TextEdit


func open() -> void:
	if visible:
		return
	_mouse_was = Controls.mouse_mode
	_focus_was = get_viewport().gui_get_focus_owner()
	Controls.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_line.clear()
	_at = _said.size()
	_line.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	_line.release_focus()
	if is_instance_valid(_focus_was) and _focus_was.is_visible_in_tree():
		_focus_was.grab_focus()
	# A page may have opened behind the console, for example when the window lost focus.
	if _mouse_was != Input.MOUSE_MODE_CAPTURED or _is_playing():
		Controls.mouse_mode = _mouse_was


func _is_playing() -> bool:
	if not Session.is_active():
		return false
	var huds := get_tree().root.find_children("*", "Hud", true, false)
	return not huds.is_empty() and not (huds[0] as Hud).is_card_open()


func submit(text: String) -> void:
	text = text.strip_edges()
	_line.clear()
	if text == "":
		return
	if _said.is_empty() or _said[-1] != text:
		_said.append(text)
		if _said.size() > MOST_REMEMBERED:
			_said.pop_front()
	_at = _said.size()
	if text.to_lower() == "clear":
		_answers.clear()
		return
	_say("> " + text, CozyTheme.PAPER_EDGE)
	_say(Commands.run(text))


func _say(text: String, color := CozyTheme.PAPER) -> void:
	_answers.push_color(color)
	_answers.add_text(text + "\n")
	_answers.pop()


func _recall(step: int) -> void:
	_at = clampi(_at + step, 0, _said.size())
	_line.text = _said[_at] if _at < _said.size() else ""
	_line.caret_column = _line.text.length()


## Writes as much of the last word as is certain, and shows the choices when there are several.
func _complete() -> void:
	var found := Commands.endings(_line.text)
	if found.is_empty():
		return
	var shared := found[0]
	for ending in found:
		while not ending.begins_with(shared):
			shared = shared.left(-1)
	var before := _line.text.left(_line.text.rfind(" ") + 1)
	if found.size() > 1 and before + shared == _line.text:
		var rest := found.size() - MOST_ENDINGS
		_say(", ".join(found.slice(0, MOST_ENDINGS)) + (" and %d more" % rest if rest > 0 else ""), CozyTheme.PAPER_EDGE)
	_line.text = before + shared + (" " if found.size() == 1 else "")
	_line.caret_column = _line.text.length()
