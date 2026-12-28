extends ColorRect
## One question above the page it came from. Keep navigation inside until dismissed.

signal canceled

var body := VBoxContainer.new()
var actions := HBoxContainer.new()
var _heading := CozyTheme.heading("", 34)
var _page: Control
var _previous: Control
var _processing: Node.ProcessMode
var _focus := Control.FOCUS_BEHAVIOR_INHERITED


func _ready() -> void:
	visible = false
	theme = CozyTheme.create()
	color = Color("38264487")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper := PanelContainer.new()
	paper.custom_minimum_size.x = 630
	center.add_child(paper)
	var column := MenuParts.column(paper)
	column.add_theme_constant_override("separation", 18)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	column.add_child(row)
	var robin := TextureRect.new()
	robin.texture = CozyTheme.art(CozyTheme.Art.ROBIN, 84)
	robin.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(robin)
	var words := MenuParts.column(row)
	words.add_child(_heading)
	words.add_child(body)
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 14)
	column.add_child(actions)


func present(page: Control, title: String, first: Control) -> void:
	_heading.text = title
	if not visible:
		_page = page
		_previous = get_viewport().gui_get_focus_owner()
		_processing = page.process_mode
		_focus = page.focus_behavior_recursive
		page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		page.process_mode = Node.PROCESS_MODE_DISABLED
		visible = true
		CozyTheme.reveal(self)
	first.grab_focus()


func dismiss() -> void:
	if not visible:
		return
	hide()
	_page.process_mode = _processing
	_page.focus_behavior_recursive = _focus
	if is_instance_valid(_previous) and _previous.is_visible_in_tree():
		_previous.grab_focus()


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		canceled.emit()


func _unhandled_input(_event: InputEvent) -> void:
	if visible:
		get_viewport().set_input_as_handled()
