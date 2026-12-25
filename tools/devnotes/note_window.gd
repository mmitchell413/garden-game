extends CanvasLayer
## The window of a developer note (F1): the picture taken before it opened, a line for each
## issue, Send and Cancel. The picture opens markup_view.gd to draw on. Send writes the note.

signal closed()
## Something to say once the window is gone.
signal told(text: String)

const _Markup := preload("res://tools/devnotes/markup_view.gd")
const _Marks := preload("res://tools/devnotes/marks.gd")
const _Store := preload("res://tools/devnotes/note_store.gd")
const _Render := preload("res://tools/devnotes/render.gd")
const _Pick := preload("res://tools/devnotes/pick.gd")

## Where notes are written (tests point this elsewhere).
var root: String = _Store.default_root()
## Path of the note written by send() ("" until then).
var saved_path := ""

var _shot: Image
var _state: Dictionary = {}
var _log: Array = []
## How the camera stood when the picture was taken.
var _view: Dictionary = {}
var _markup: PanelContainer
var _rows: VBoxContainer
var _edits: Array[LineEdit] = []
var _thumb: TextureButton
var _hint: Label
var _sending := false
var _dim: ColorRect
var _center: CenterContainer


func _init() -> void:
	name = "DevNoteWindow"
	layer = 126
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("dev_note")
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.5)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)
	_center = CenterContainer.new()
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_center)

	_center.theme = CozyTheme.create()
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(900, 0)
	_center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	box.add_child(CozyTheme.heading("Developer note"))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	_thumb = TextureButton.new()
	_thumb.name = "Thumbnail"
	_thumb.ignore_texture_size = true
	_thumb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_thumb.custom_minimum_size = Vector2(256, 144)
	_thumb.tooltip_text = "Draw on the screenshot"
	_thumb.pressed.connect(open_markup)
	row.add_child(_thumb)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_rows)

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 10)
	box.add_child(tools)
	var mark := CozyTheme.secondary(CozyTheme.button("Draw on the picture", open_markup))
	mark.name = "MarkUp"
	tools.add_child(mark)
	var more := CozyTheme.secondary(CozyTheme.button("Add another issue", add_issue))
	more.name = "AddIssue"
	tools.add_child(more)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_child(space)
	tools.add_child(CozyTheme.secondary(CozyTheme.button("Cancel", close)))
	var post := CozyTheme.button("Send", send)
	post.name = "Send"
	tools.add_child(post)
	_hint = CozyTheme.note("Enter sends. Esc cancels.")
	box.add_child(_hint)

	_markup = _Markup.new()
	_markup.visible = false
	_markup.done.connect(close_markup)
	_markup.issue_added.connect(func() -> void:
		add_issue()
		_markup.set_issues(issue_texts(), _edits.size()))
	_markup.issue_text_changed.connect(func(i: int, t: String) -> void: _edits[i].text = t)
	add_child(_markup)
	add_issue()


## "shot" is the frame from before this window (null without one), "state" is from probe.gd,
## "log_entries" are the last lines of the live log and "view" is from pick.gd.
func setup(shot: Image, state: Dictionary, log_entries: Array, view: Dictionary) -> void:
	_shot = shot
	_state = state
	_log = log_entries
	_view = view
	if shot != null:
		_thumb.texture_normal = ImageTexture.create_from_image(shot)
		_markup.set_image(shot)


func _ready() -> void:
	_edits[0].grab_focus.call_deferred()


func issue_texts() -> Array:
	var out: Array = []
	for e in _edits:
		out.append(e.text)
	return out


func add_issue() -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = _Marks.ASK % (_edits.size() + 1)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.text_submitted.connect(func(_t: String) -> void: send())
	_edits.append(e)
	_rows.add_child(e)
	if is_inside_tree() and not _markup.visible:
		e.grab_focus.call_deferred()
	return e


func set_issue_text(index: int, text: String) -> void:
	_edits[index].text = text


func marks() -> Array:
	return _markup.marks


func markup() -> PanelContainer:
	return _markup


func open_markup() -> void:
	var current := 1
	for i in _edits.size():
		if _edits[i].has_focus():
			current = i + 1
	_center.hide()
	_markup.set_issues(issue_texts(), current)
	_markup.show()


func close_markup() -> void:
	_markup.hide()
	_center.show()
	_edits[_markup.issue - 1].grab_focus.call_deferred()


func send() -> void:
	if _sending:
		return
	var used: Array = []  # issue numbers with a note or a mark
	for i in _edits.size():
		var n := i + 1
		if not _edits[i].text.strip_edges().is_empty() or marks().any(func(m: Dictionary) -> bool: return int(m["issue"]) == n):
			used.append(n)
	if used.is_empty():
		_hint.text = "Write a note or draw a mark first."
		return
	_sending = true
	_dim.hide()
	_center.hide()
	_markup.hide()
	var id := _Store.new_id(root)
	var note := {
		"id": id,
		"status": "new",
		"created": Time.get_datetime_string_from_system(false, true),
		"issues": [],
		"marks": [],
		"images": {},
		"state": _state,
		"log": _log,
		"errors": _log.filter(func(e: Dictionary) -> bool: return str(e.get("kind", "")) in ["error", "warning"]),
	}
	for n: int in used:
		var text := _edits[n - 1].text.strip_edges()
		note["issues"].append({"n": n, "text": text, "status": "new", "summary": "", "commit": "",
			"under_marks": _under(n)})
	for m: Dictionary in marks():
		note["marks"].append(_Marks.serialize(m))
	await _save_images(id, note)
	# The gallery has a garden of its own, which is not worth keeping.
	if not (_state.get("player", {}) as Dictionary).is_empty():
		var file := id + "_garden.save"
		DirAccess.make_dir_recursive_absolute(root)
		if Session.save_copy(root.path_join(file)) == OK:
			note["save"] = file
	saved_path = _Store.save_note(root, note)
	if saved_path.is_empty():
		push_error("DevNotes: could not write the note to %s" % root)
		told.emit("The note could NOT be saved. The log says why.")
	else:
		told.emit("Developer note saved, with %d %s" % [used.size(), "issue" if used.size() == 1 else "issues"])
	close()


func _save_images(id: String, note: Dictionary) -> void:
	var images: Dictionary = note["images"]
	if _shot == null:
		return
	images["clean"] = _Store.save_image(root, id + ".png", _shot)
	if not marks().is_empty():
		var marked: Image = await _Render.marked(self, _shot, marks(), _strip_lines(note))
		images["marked"] = _Store.save_image(root, id + "_marked.png", marked)
	var debug: Image = await _Render.debug(self, _shot, _state)
	images["debug"] = _Store.save_image(root, id + "_debug.png", debug)
	var sketches := marks().filter(func(m: Dictionary) -> bool: return str(m["role"]) == "sketch")
	var over := sketches.filter(func(m: Dictionary) -> bool: return not m.get("blank", false))
	var blank := sketches.filter(func(m: Dictionary) -> bool: return m.get("blank", false))
	if not over.is_empty():
		var img: Image = await _Render.sketch(self, _shot.get_size(), over, _shot)
		images["sketch"] = _Store.save_image(root, id + "_sketch.png", img)
	if not blank.is_empty():
		var img: Image = await _Render.sketch(self, _shot.get_size(), blank)
		images["sketch_blank"] = _Store.save_image(root, id + "_sketch_blank.png", img)


## What an issue's marks point at: controls, things in the garden, and models.
func _under(n: int) -> Dictionary:
	var found := _Marks.under(marks(), n, _state)
	var models: Array[Dictionary] = []
	for mark: Dictionary in marks():
		if mark["issue"] == n and not mark["blank"]:
			var hit := _Pick.at(get_tree(), _view, _Marks.focus(mark))
			if not hit.is_empty():
				models.append(hit)
	found["models"] = models
	return found


func _strip_lines(note: Dictionary) -> PackedStringArray:
	var game: Dictionary = _state.get("game", {})
	var player: Dictionary = _state.get("player", {})
	var lines := PackedStringArray()
	lines.append("%s | %s | %s | %s | gnome at %s | %d fps | commit %s" % [str(game.get("scene", "")).get_file(),
		game.get("garden", ""), game.get("date", ""), game.get("weather", ""), player.get("position", "-"),
		int(_state.get("perf", {}).get("fps", 0)), game.get("commit", "")])
	for issue: Dictionary in note["issues"]:
		lines.append("%d: %s" % [issue["n"], issue["text"]])
	return lines


func close() -> void:
	if is_queued_for_deletion():
		return
	hide()
	closed.emit()
	queue_free()


## This window comes last in the tree, so it sees every key first.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if event.is_action_pressed("ui_cancel") or (event.is_action_pressed("pause") and not (key and key.unicode)):
		get_viewport().set_input_as_handled()
		if _markup.visible:
			close_markup()
		elif not _sending:
			close()
	elif key and key.pressed and key.keycode == KEY_TAB:
		# With friends around the menu may still be listening, and Tab would close it.
		get_viewport().set_input_as_handled()
		var now := get_viewport().gui_get_focus_owner()
		if now:
			(now.find_prev_valid_focus() if key.shift_pressed else now.find_next_valid_focus()).grab_focus()
	elif key and key.pressed and _markup.visible and key.ctrl_pressed and key.keycode == KEY_Z \
			and not get_viewport().gui_get_focus_owner() is LineEdit:
		_markup.undo()
		get_viewport().set_input_as_handled()


## Keys the window has no use for never reach the game.
func _unhandled_key_input(_event: InputEvent) -> void:
	if visible:
		get_viewport().set_input_as_handled()
