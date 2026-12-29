class_name Wardrobe
extends HBoxContainer
## Dresses the player's gnome: gender, hair, hat, and a piece and dye for each slot of
## data/clothes.json. Every change shows at once, to friends too, and is kept for next time.
##
## It shows one page at a time. The garden's menu lists them beside it, and elsewhere
## "with_tabs" puts them along the top.

signal turned

## Page -> its name. All but the first belong to a slot, or to the hats.
const PAGES := {"style": "Style", "hats": "Hats", "tops": "Tops", "bottoms": "Pants", "shoes": "Shoes", "glasses": "Sunglasses"}
const SLOTS := {"tops": "top", "bottoms": "bottom", "shoes": "shoes", "glasses": "glasses"}
const VIEWS := {
	"style": GnomePortrait.Part.ALL, "hats": GnomePortrait.Part.HEAD, "tops": GnomePortrait.Part.BODY,
	"bottoms": GnomePortrait.Part.LEGS, "shoes": GnomePortrait.Part.LEGS, "glasses": GnomePortrait.Part.HEAD,
}
const LABEL_WIDTH := 108.0
const WORD_HEIGHT := 46.0
## Small enough for twelve dyes in a row.
const SWATCH := Vector2(37.0, 36.0)
const TILE := Vector2(154.0, 118.0)
const PICTURE := 72
const PORTRAIT := Vector2(330.0, 360.0)
## What the choices need beside the portrait, which gets narrower on a small screen.
const CHOICES_WIDTH := 700.0
const LEAST_PORTRAIT := 190.0
const TURN := PI / 4.0

## Everything there is to choose, which may be longer than the page.
var scroll := ScrollContainer.new()
var page := "style"
var with_tabs := false

var _profile := {}
var _portrait := GnomePortrait.new()
## Page -> its rows, and the keys of the profile that they change.
var _pages: Dictionary[String, Control] = {}
var _keys: Dictionary[String, Array] = {}
var _tabs: Dictionary[String, Button] = {}
## Key of the profile -> its buttons by the value they stand for.
var _choices: Dictionary[String, Dictionary] = {}
## Key of the profile -> the words beside its row, which name the color.
var _names: Dictionary[String, Label] = {}
var _hat_note := Label.new()
## The hat a guest asked for, until the host's answer, or -1.
var _asked_hat := -1
var _before: Control
var _below: Control


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 20)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = PORTRAIT.x
	add_child(left)
	_portrait.custom_minimum_size = PORTRAIT
	_portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_portrait)
	var turns := HBoxContainer.new()
	turns.alignment = BoxContainer.ALIGNMENT_CENTER
	turns.add_theme_constant_override("separation", 10)
	left.add_child(turns)
	for way: float in [-1.0, 1.0]:
		var turn := CozyTheme.secondary(CozyTheme.button("‹" if way < 0.0 else "›", func() -> void: _portrait.model.rotation.y += TURN * way))
		turn.accessibility_name = "Turn left" if way < 0.0 else "Turn right"
		turn.tooltip_text = turn.accessibility_name
		turn.custom_minimum_size.x = 56.0
		turns.add_child(turn)
	resized.connect(func() -> void:
		_portrait.custom_minimum_size.x = clampf(size.x - CHOICES_WIDTH, LEAST_PORTRAIT, PORTRAIT.x)
		left.custom_minimum_size.x = _portrait.custom_minimum_size.x)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	add_child(right)
	if with_tabs:
		var tabs := HBoxContainer.new()
		tabs.add_theme_constant_override("separation", 8)
		right.add_child(tabs)
		for id: String in PAGES:
			_tabs[id] = CozyTheme.tab(PAGES[id], show_page.bind(id))
			tabs.add_child(_tabs[id])
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(scroll)
	# Room for the outline of whatever has the focus, which the scroll area would cut off.
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 8)
	scroll.add_child(margin)
	for id: String in PAGES:
		var rows := VBoxContainer.new()
		rows.add_theme_constant_override("separation", 14)
		margin.add_child(rows)
		_pages[id] = rows
		var known := _choices.keys()
		if id == "style":
			_fill_style(rows)
		elif id == "hats":
			_fill_hats(rows)
		else:
			_fill_slot(rows, SLOTS[id])
		_keys[id] = _choices.keys().filter(func(key: String) -> bool: return not key in known)
	show_page(page)
	Session.roster_changed.connect(func() -> void:
		_keep_hat()
		if is_visible_in_tree():
			refresh())


func _fill_style(rows: Control) -> void:
	_add_words(_add_row(rows, "Gender"), "gender", GnomeProfile.GENDERS, func(gender: String) -> void:
		_change(GnomeProfile.with_gender(_profile, gender)))
	_add_words(_add_row(rows, "Hair"), "hair", GnomeProfile.HAIRS)
	_add_words(_add_row(rows, "Beard"), "beard", {true: "Beard", false: "No beard"})


func _fill_hats(rows: Control) -> void:
	var tiles := _add_tiles(rows)
	_choices["hat"] = {}
	for i in Garment.hats.size():
		var title: String = Garment.hats[i]["name"]
		_add_tile(tiles, "hat", i, title, ToolIcons.hat(i, PICTURE), func() -> void:
			_asked_hat = i
			_change({"hat": i}))
	_hat_note.text = "Friends are wearing the faded ones."
	_hat_note.add_theme_font_size_override("font_size", 17)
	rows.add_child(_hat_note)
	_add_dyes(_add_row(rows, "Color", SWATCH.y), "hat_dye", Garment.hat_dyes(0), "hat")


func _fill_slot(rows: Control, slot: String) -> void:
	var tiles := _add_tiles(rows)
	_choices[slot] = {}
	for piece in Garment.all(slot):
		_add_tile(tiles, slot, piece.id, piece.title, ToolIcons.garment(piece, PICTURE), _change.bind({slot: piece.id}))
	_add_dyes(_add_row(rows, "Color", SWATCH.y), slot + "_dye", Garment.dyes(slot), String(Garment.slots[slot]["name"]).to_lower())


func show_page(id: String) -> void:
	page = id
	for other in _pages:
		_pages[other].visible = other == id
	for other in _tabs:
		_tabs[other].set_pressed_no_signal(other == id)
	scroll.scroll_vertical = 0
	_portrait.part = VIEWS[id]
	_join_focus()
	turned.emit()


## Shows the gnome as it is now.
func refresh() -> void:
	_profile = Session.roster[Session.own_id()].duplicate() if Session.roster.has(Session.own_id()) else Settings.profile()
	_show()
	# Hats tell friends apart, so nobody wears the same one.
	for i: int in _choices["hat"]:
		var hat: Button = _choices["hat"][i]
		hat.disabled = Session.is_hat_taken(i)
		hat.modulate.a = 0.45 if hat.disabled else 1.0
		hat.tooltip_text = "A friend has this one on." if hat.disabled else ""
		hat.accessibility_name = Garment.hats[i]["name"] + (" (a friend has this one on)" if hat.disabled else "")
	_hat_note.visible = _choices["hat"].values().any(func(hat: Button) -> bool: return hat.disabled)


## The choice that is on, or the first tab where there are any.
func focus_first() -> void:
	var key: String = _keys[page][0]
	_choices[key][_profile[key]].grab_focus()


## Keeps the arrow keys on the page. Left of a row is "before", or nothing without one, and
## the way up from "below" is the last row.
func connect_focus(before: Control, below: Control) -> void:
	_before = before
	_below = below
	_join_focus()


func _join_focus() -> void:
	if not _below:
		return
	# The menu lists its pages anew each time.
	var before := _before if is_instance_valid(_before) and _before.is_inside_tree() else null
	var last: Control
	for key: String in _keys[page]:
		var row: Array = _choices[key].values()
		if not row[0].is_visible_in_tree() and _is_dye_hidden(key):
			continue
		for i in row.size():
			var button: Control = row[i]
			var left: Control = row[i - 1] if i > 0 else before
			var right: Control = row[mini(i + 1, row.size() - 1)]
			button.focus_neighbor_left = button.get_path_to(left if left else button)
			button.focus_neighbor_right = button.get_path_to(right)
		last = row[0]
	_below.focus_neighbor_top = _below.get_path_to(last)


## There is nothing to color on no glasses.
func _is_dye_hidden(key: String) -> bool:
	var slot := key.trim_suffix("_dye")
	return slot != key and Garment.slots.has(slot) and not Garment.worn(_profile, slot).takes_dye()


func _change(changes: Dictionary) -> void:
	_profile.merge(changes, true)
	Settings.remember_look(changes)
	if Session.is_active():
		Session.change_look(changes)
	else:
		_keep_hat()
	# A guest sees it before the host's answer comes back.
	_show()


## A hat is only a favorite once it is on. A friend may have been quicker.
func _keep_hat() -> void:
	var worn: int = Session.roster[Session.own_id()]["hat"] if Session.roster.has(Session.own_id()) else _asked_hat
	if _asked_hat >= 0 and worn == _asked_hat:
		Settings.hat = worn
		Settings.save()
		_asked_hat = -1


func _show() -> void:
	_portrait.model.dress(_profile)
	for key in _names:
		_names[key].text = _choices[key][_profile[key]].get_meta("title")
	for key in _choices:
		for value: Variant in _choices[key]:
			_choices[key][value].set_pressed_no_signal(value == _profile[key])
		if key.ends_with("_dye"):
			_names[key].get_parent().visible = not _is_dye_hidden(key)
	_paint_swatch(_choices["hat_dye"][Garment.OWN], Color(Garment.hats[_profile["hat"]]["color"]))
	_join_focus()


func _add_row(rows: Control, title: String, height := WORD_HEIGHT) -> HFlowContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	rows.add_child(row)
	var label := Label.new()
	label.name = "Title"
	label.text = title
	label.custom_minimum_size = Vector2(LABEL_WIDTH, height)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(label)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 7)
	flow.add_theme_constant_override("v_separation", 8)
	row.add_child(flow)
	return flow


## A button in words for each value. "on_pick" takes the value, and without it the value is kept.
func _add_words(row: Control, key: String, titles: Dictionary, on_pick := Callable()) -> void:
	_choices[key] = {}
	for value: Variant in titles:
		var pick := on_pick.bind(value) if on_pick.is_valid() else _change.bind({key: value})
		var button := CozyTheme.tab(titles[value], func() -> void:
			pick.call()
			_choices[key][value].set_pressed_no_signal(true))
		row.add_child(button)
		_choices[key][value] = button


## The words beside a row name what is under the pointer or has the focus, and otherwise what is on.
func _name_on_focus(button: Button, key: String) -> void:
	for looked: Signal in [button.focus_entered, button.mouse_entered]:
		looked.connect(func() -> void: _names[key].text = button.get_meta("title"))
	for left: Signal in [button.focus_exited, button.mouse_exited]:
		left.connect(func() -> void: _names[key].text = _choices[key][_profile[key]].get_meta("title"))


func _add_dyes(row: Control, key: String, dyes: Dictionary, thing: String) -> void:
	_choices[key] = {}
	_names[key] = row.get_node("../Title")
	for dye: String in dyes:
		var swatch := _swatch(Color(dyes[dye][1]), "%s %s" % [dyes[dye][0], thing] if dye != Garment.OWN else "The %s’s own color" % thing, _change.bind({key: dye}))
		row.add_child(swatch)
		_choices[key][dye] = swatch
		swatch.set_meta("title", dyes[dye][0])
		_name_on_focus(swatch, key)


func _add_tiles(rows: Control) -> HFlowContainer:
	var tiles := HFlowContainer.new()
	tiles.add_theme_constant_override("h_separation", 9)
	tiles.add_theme_constant_override("v_separation", 9)
	rows.add_child(tiles)
	return tiles


## A picture over its name.
func _add_tile(tiles: Control, key: String, value: Variant, title: String, picture: Texture2D, action: Callable) -> void:
	var tile := CozyTheme.tab(title, func() -> void:
		action.call()
		_choices[key][value].set_pressed_no_signal(true))
	tile.icon = picture
	tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	tile.custom_minimum_size = TILE
	tile.add_theme_font_size_override("font_size", 17)
	tile.add_theme_constant_override("h_separation", 2)
	tiles.add_child(tile)
	_choices[key][value] = tile


func _swatch(color: Color, title: String, action: Callable) -> Button:
	var swatch := Button.new()
	swatch.toggle_mode = true
	swatch.custom_minimum_size = SWATCH
	swatch.tooltip_text = title
	swatch.accessibility_name = title
	_paint_swatch(swatch, color)
	# A pale ring inside the dark one shows on every dye.
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = CozyTheme.PAPER
	ring.set_border_width_all(3)
	ring.set_corner_radius_all(9)
	swatch.draw.connect(func() -> void:
		if swatch.button_pressed:
			swatch.draw_style_box(ring, Rect2(Vector2.ZERO, swatch.size).grow(-3.0)))
	swatch.pressed.connect(func() -> void:
		action.call()
		swatch.set_pressed_no_signal(true))
	return swatch


func _paint_swatch(swatch: Button, color: Color) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = color.lightened(0.1) if state == "hover" else color
		box.set_content_margin_all(2)
		box.set_corner_radius_all(12)
		# Pale dyes would fade into the paper without an edge.
		box.border_color = color.darkened(0.18)
		box.set_border_width_all(2)
		if state.contains("pressed"):
			box.border_color = CozyTheme.INK
			box.set_border_width_all(3)
		swatch.add_theme_stylebox_override(state, box)
