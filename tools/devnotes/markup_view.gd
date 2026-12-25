extends PanelContainer
## Draws arrows, circles, boxes, freehand lines and labels over the picture of a developer note,
## in red (this is wrong) or green (make it look like this), for each numbered issue. The note
## window owns the marks and the issues.

## Dark and plain, so the garden behind it keeps its colors and the tools take little room.
static var CHOSEN := _box(Color("3d5a80"), Color("9cc4ff"))

signal done()
signal issue_added()
signal issue_text_changed(index: int, text: String)

const _Marks := preload("res://tools/devnotes/marks.gd")
const GAP := 8
const TOOLS := [["arrow", "Arrow"], ["circle", "Circle"], ["box", "Box"], ["pen", "Freehand"], ["text", "Label"]]

var marks: Array = []
var tool_id := "arrow"
var role := "problem"
var issue := 1
## Drawing on the blank canvas instead of over the screenshot.
var blank := false

var _texture: ImageTexture
var _image_size := Vector2(1600, 900)
var _canvas: Control
var _issue_bar: HBoxContainer
var _issue_line: LineEdit
var _issue_texts: Array = [""]
var _drawing: Dictionary = {}
var _label_edit: LineEdit
var _label_at := Vector2.ZERO


func _init() -> void:
	name = "Markup"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.07, 0.98)
	style.set_content_margin_all(8)
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	add_child(box)
	theme = tool_theme()

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", GAP)
	box.add_child(bar)
	var tools := ButtonGroup.new()
	for t in TOOLS:
		var b := _toggle(t[1], tools, t[0] == tool_id)
		b.name = "Tool_" + t[0]
		b.pressed.connect(func() -> void: tool_id = t[0])
		bar.add_child(b)
	bar.add_child(VSeparator.new())
	var roles := ButtonGroup.new()
	for r in [["problem", "Problem (red)", _Marks.PROBLEM], ["sketch", "Sketch it (green)", _Marks.SKETCH]]:
		var b := _toggle(r[1], roles, r[0] == role)
		b.name = "Role_" + r[0]
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(state, r[2])
		b.pressed.connect(func() -> void: role = r[0])
		bar.add_child(b)
	var blank_box := CheckButton.new()
	blank_box.name = "Blank"
	blank_box.text = "Blank canvas"
	blank_box.toggled.connect(func(on: bool) -> void:
		blank = on
		if on:
			(bar.get_node("Role_sketch") as Button).button_pressed = true
			role = "sketch"
		_canvas.queue_redraw())
	bar.add_child(blank_box)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	bar.add_child(_button("Undo", undo, "Ctrl+Z"))
	bar.add_child(_button("Clear", clear, "Remove every mark"))
	bar.add_child(_button("Done", func() -> void: done.emit(), "Back to the note (Esc)"))

	_canvas = Control.new()
	_canvas.name = "Canvas"
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.clip_contents = true
	_canvas.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_canvas.draw.connect(_draw_canvas)
	_canvas.gui_input.connect(_canvas_input)
	box.add_child(_canvas)
	_label_edit = LineEdit.new()
	_label_edit.placeholder_text = "label, then Enter"
	_label_edit.custom_minimum_size.x = 260
	_label_edit.visible = false
	_label_edit.text_submitted.connect(_commit_label)
	_canvas.add_child(_label_edit)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", GAP)
	box.add_child(foot)
	_issue_bar = HBoxContainer.new()
	foot.add_child(_issue_bar)
	foot.add_child(_button("+ Issue", func() -> void: issue_added.emit(), "Add another numbered issue"))
	_issue_line = LineEdit.new()
	_issue_line.name = "IssueLine"
	_issue_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_issue_line.text_changed.connect(func(t: String) -> void:
		_issue_texts[issue - 1] = t
		issue_text_changed.emit(issue - 1, t))
	_issue_line.text_submitted.connect(func(_t: String) -> void: done.emit())
	foot.add_child(_issue_line)


func set_image(image: Image) -> void:
	if image == null:
		return
	_texture = ImageTexture.create_from_image(image)
	_image_size = Vector2(image.get_size())


## The note's issue texts; `current` is the selected issue number.
func set_issues(texts: Array, current: int) -> void:
	_issue_texts = texts.duplicate()
	issue = clampi(current, 1, _issue_texts.size())
	for c in _issue_bar.get_children():
		_issue_bar.remove_child(c)
		c.queue_free()
	var group := ButtonGroup.new()
	for i in _issue_texts.size():
		var b := _toggle(str(i + 1), group, i + 1 == issue)
		b.pressed.connect(_select_issue.bind(i + 1))
		_issue_bar.add_child(b)
	_select_issue(issue)


func undo() -> void:
	if not marks.is_empty():
		marks.pop_back()
		_canvas.queue_redraw()


func clear() -> void:
	marks.clear()
	_canvas.queue_redraw()


## Adds a finished mark (tests; drawing ends here too).
func add_mark(points: Array, text: String = "") -> void:
	marks.append({"issue": issue, "role": role, "tool": tool_id, "points": points, "text": text, "blank": blank})
	_canvas.queue_redraw()


## From pixels of the picture to the canvas, fitted and centered.
func _to_canvas() -> Transform2D:
	var s := minf(_canvas.size.x / _image_size.x, _canvas.size.y / _image_size.y)
	var off := (_canvas.size - _image_size * s) / 2.0
	return Transform2D(Vector2(s, 0), Vector2(0, s), off)


func _draw_canvas() -> void:
	var xf := _to_canvas()
	var area := Rect2(xf.origin, _image_size * xf.get_scale())
	if blank or _texture == null:
		_canvas.draw_rect(area, Color(0.1, 0.12, 0.15))
		var x := area.position.x
		while x < area.end.x:
			_canvas.draw_line(Vector2(x, area.position.y), Vector2(x, area.end.y), Color(1, 1, 1, 0.05))
			x += 40.0
		var y := area.position.y
		while y < area.end.y:
			_canvas.draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), Color(1, 1, 1, 0.05))
			y += 40.0
	else:
		_canvas.draw_texture_rect(_texture, area, false)
	var shown := marks.filter(func(m: Dictionary) -> bool: return bool(m.get("blank", false)) == blank)
	if not _drawing.is_empty():
		shown = shown + [_drawing]
	_Marks.draw(_canvas, shown, xf, _image_size.x)


func _canvas_input(event: InputEvent) -> void:
	var xf := _to_canvas().affine_inverse()
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = (xf * mb.position).clamp(Vector2.ZERO, _image_size)
		if mb.pressed:
			if tool_id == "text":
				_label_at = at
				_label_edit.position = mb.position
				_label_edit.text = ""
				_label_edit.visible = true
				_label_edit.grab_focus.call_deferred()
				_canvas.accept_event()
				return
			_drawing = {"issue": issue, "role": role, "tool": tool_id, "points": [at, at], "blank": blank}
		elif not _drawing.is_empty():
			var pts: Array = _drawing["points"]
			if tool_id == "pen" or (pts[0] as Vector2).distance_to(pts[pts.size() - 1]) > 6.0:
				add_mark(pts)
			_drawing = {}
		_canvas.accept_event()
		_canvas.queue_redraw()
	var mm := event as InputEventMouseMotion
	if mm != null and not _drawing.is_empty():
		var at: Vector2 = (xf * mm.position).clamp(Vector2.ZERO, _image_size)
		var pts: Array = _drawing["points"]
		if str(_drawing["tool"]) == "pen":
			pts.append(at)
		else:
			pts[1] = at
		_canvas.queue_redraw()


func _commit_label(text: String) -> void:
	_label_edit.visible = false
	if not text.strip_edges().is_empty():
		add_mark([_label_at], text.strip_edges())


func _select_issue(n: int) -> void:
	issue = n
	_issue_line.text = str(_issue_texts[n - 1])
	_issue_line.placeholder_text = _Marks.ASK % n


func _toggle(text: String, group: ButtonGroup, on: bool) -> Button:
	var b := Button.new()
	b.text = text
	# The game's buttons look alike pressed or not, so the chosen one is outlined.
	b.add_theme_stylebox_override("pressed", CHOSEN)
	b.add_theme_stylebox_override("hover_pressed", CHOSEN)
	b.toggle_mode = true
	b.button_group = group
	b.button_pressed = on
	return b


func _button(text: String, cb: Callable, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.pressed.connect(cb)
	return b


static func tool_theme() -> Theme:
	var made := Theme.new()
	made.default_font = CozyTheme.FONT
	made.default_font_size = 18
	for type: String in ["Button", "LineEdit"]:
		made.set_stylebox("normal", type, _box(Color("262c36"), Color("48515f")))
		made.set_stylebox("focus", type, _box(Color.TRANSPARENT, Color("9cc4ff")))
	made.set_stylebox("hover", "Button", _box(Color("343d4b"), Color("6c7889")))
	made.set_stylebox("pressed", "Button", _box(Color("3d5a80"), Color("9cc4ff")))
	return made


static func _box(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(8)
	return box
