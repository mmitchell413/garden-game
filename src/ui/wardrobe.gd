class_name Wardrobe
extends HBoxContainer
## Dresses the player's gnome: gender, skin, hair, hat, and a piece and dye for each slot of
## data/clothes.json. Every change shows at once, to friends too, and is kept for next time.
##
## It shows one page at a time. The garden's menu lists them beside it, and elsewhere
## "with_tabs" puts them along the top.

signal turned

## Page -> its name. All but the first three belong to a slot.
const PAGES := {"style": "Style", "hair": "Hair", "hats": "Hats", "tops": "Tops", "bottoms": "Bottoms", "shoes": "Shoes", "glasses": "Sunglasses", "neck": "Neckwear"}
const SLOTS := {"tops": "top", "bottoms": "bottom", "shoes": "shoes", "glasses": "glasses", "neck": "neck"}
const VIEWS := {
	"style": GnomePortrait.Part.ALL, "hair": GnomePortrait.Part.HEAD, "hats": GnomePortrait.Part.HEAD, "tops": GnomePortrait.Part.BODY,
	"bottoms": GnomePortrait.Part.LEGS, "shoes": GnomePortrait.Part.LEGS, "glasses": GnomePortrait.Part.HEAD,
	"neck": GnomePortrait.Part.HEAD,
}
const LABEL_WIDTH := 108.0
const WORD_HEIGHT := 46.0
## Small enough for twelve dyes in a row.
const SWATCH := Vector2(37.0, 36.0)
## And for the fourteen colors of hair.
const NARROW_SWATCH := Vector2(30.0, 36.0)
## Five in a row.
const TILE := Vector2(125.0, 116.0)
const PICTURE := 70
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
## Piece, or "hat" and its number -> the color it had on when it was last worn.
var _picked: Dictionary[String, String] = {}
## The hat a guest asked for, until the host's answer, or -1.
var _asked_hat := -1
## Says that the portrait leaves the hat off, on the page for hair.
var _hat_note := Label.new()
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
	_hat_note.text = "Shown without your hat"
	_hat_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hat_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hat_note.add_theme_font_size_override("font_size", 16)
	left.add_child(_hat_note)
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
		elif id == "hair":
			_fill_hair(rows)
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
	_add_dyes(_add_row(rows, "Skin", SWATCH.y), "skin", GnomeProfile.skins, "skin")
	_add_words(_add_row(rows, "Beard"), "beard", {true: "Beard", false: "No beard"})


func _fill_hair(rows: Control) -> void:
	_add_dyes(_add_row(rows, "Color", SWATCH.y), "hair_dye", GnomeProfile.hair_dyes, "hair", NARROW_SWATCH)
	var tiles := _add_tiles(rows)
	_choices["hair"] = {}
	for style: String in GnomeProfile.hairs:
		_add_tile(tiles, "hair", style, GnomeProfile.hairs[style]["name"], ToolIcons.hair(style, PICTURE), _change.bind({"hair": style}))
		_choices["hair"][style].accessibility_name = "Hairstyle: " + String(GnomeProfile.hairs[style]["name"])


## The colors come first, so that they stay in sight when large text makes the page longer than the screen.
func _fill_hats(rows: Control) -> void:
	_add_dyes(_add_row(rows, "Color", SWATCH.y), "hat_dye", Garment.hat_dyes(0), "hat")
	var tiles := _add_tiles(rows)
	_choices["hat"] = {}
	# A bare head comes first, like no glasses does.
	var order := range(Garment.hats.size())
	order.sort_custom(func(one: int, other: int) -> bool: return Garment.is_bare(one) and not Garment.is_bare(other) or Garment.is_bare(one) == Garment.is_bare(other) and one < other)
	for i: int in order:
		var title: String = Garment.hats[i]["name"]
		_add_tile(tiles, "hat", i, title, ToolIcons.hair("short", PICTURE) if Garment.is_bare(i) else ToolIcons.hat(i, PICTURE), func() -> void:
			_picked["hat %d" % _profile["hat"]] = _profile["hat_dye"]
			_asked_hat = i
			_change({"hat": i, "hat_dye": _picked.get("hat %d" % i, Garment.OWN)}))


func _fill_slot(rows: Control, slot: String) -> void:
	_add_dyes(_add_row(rows, "Color", SWATCH.y), slot + "_dye", Garment.dyes(slot), String(Garment.slots[slot]["name"]).to_lower())
	var tiles := _add_tiles(rows)
	_choices[slot] = {}
	for piece in Garment.all(slot):
		_add_tile(tiles, slot, piece.id, piece.title, ToolIcons.garment(piece, PICTURE), func() -> void:
			# It comes in the color of its picture, or in the one it had before.
			_picked[_profile[slot]] = _profile[slot + "_dye"]
			_change({slot: piece.id, slot + "_dye": _picked.get(piece.id, piece.dye)}))


func show_page(id: String) -> void:
	page = id
	for other in _pages:
		_pages[other].visible = other == id
	for other in _tabs:
		_tabs[other].set_pressed_no_signal(other == id)
	scroll.scroll_vertical = 0
	_portrait.part = VIEWS[id]
	if not _profile.is_empty():
		_dress_portrait()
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
		# Friends may have long names.
		hat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if hat.disabled else TextServer.AUTOWRAP_OFF
		hat.text = "On " + _wearer(i) if hat.disabled else String(Garment.hats[i]["name"])
		hat.tooltip_text = "%s is wearing the %s." % [_wearer(i), String(Garment.hats[i]["name"]).to_lower()] if hat.disabled else ""
		hat.accessibility_name = hat.tooltip_text if hat.disabled else hat.text


func _wearer(hat: int) -> String:
	for id in Session.roster:
		if id != Session.own_id() and Session.roster[id]["hat"] == hat:
			return Session.roster[id]["name"]
	return ""


## The piece that is on.
func focus_first() -> void:
	var key: String = _keys[page].filter(func(row: String) -> bool: return not row.ends_with("_dye"))[0]
	_choices[key][_profile[key]].grab_focus()


## Keeps the arrow keys on the page. Left of a row is "before", or nothing without one, and
## the way up from "below" is what is worn in the last row.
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
		if _is_dye_hidden(key):
			continue
		for i in row.size():
			var button: Control = row[i]
			var left: Control = row[i - 1] if i > 0 else before
			var right: Control = row[mini(i + 1, row.size() - 1)]
			button.focus_neighbor_left = button.get_path_to(left if left else button)
			button.focus_neighbor_right = button.get_path_to(right)
			button.focus_neighbor_top = button.get_path_to(_tabs[page]) if with_tabs and is_zero_approx(button.position.y) and not last else NodePath()
		last = _choices[key].get(_profile.get(key), row[0])
	_below.focus_neighbor_top = _below.get_path_to(last)


## There is nothing to color on a bare head, no glasses, or acorns.
func _is_dye_hidden(key: String) -> bool:
	if key == "hat_dye":
		return Garment.is_bare(_profile["hat"])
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


## On the title screen Q and E and a controller's triggers turn the pages, as they do in the menu.
func _unhandled_input(event: InputEvent) -> void:
	if not with_tabs or not is_visible_in_tree() or not event.is_pressed() or event.is_echo() or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var step := 0
	if event is InputEventKey:
		step = int(event.physical_keycode == KEY_E) - int(event.physical_keycode == KEY_Q)
	elif event is InputEventJoypadMotion:
		step = int(event.is_action_pressed("use_tool")) - int(event.is_action_pressed("right_tool"))
	if step != 0:
		get_viewport().set_input_as_handled()
		var ids := PAGES.keys()
		show_page(ids[posmod(ids.find(page) + step, ids.size())])
		focus_first()
		# A new page only knows how long it is after a moment, and what is worn may be far down.
		for frame in 2:
			await get_tree().process_frame
		var worn := get_viewport().gui_get_focus_owner()
		if worn and scroll.is_ancestor_of(worn):
			scroll.ensure_control_visible(worn)


## A hat would hide most of a hairstyle.
func _dress_portrait() -> void:
	var is_off: bool = page == "hair" and not Garment.is_bare(_profile["hat"])
	_portrait.model.dress(_profile.merged({"hat": Garment.bare_head()}, true) if is_off else _profile)
	_hat_note.visible = is_off


func _show() -> void:
	_dress_portrait()
	for key in _names:
		_name_color(key, _profile[key])
	for key in _choices:
		for value: Variant in _choices[key]:
			_choices[key][value].set_pressed_no_signal(value == _profile[key])
		if key.ends_with("_dye"):
			# The row keeps its place, so that the pieces below it do not jump.
			var flow: Control = _choices[key].values()[0].get_parent()
			var row: Control = flow.get_parent()
			if flow.visible:
				row.custom_minimum_size.y = row.size.y if _is_dye_hidden(key) else 0.0
			flow.visible = not _is_dye_hidden(key)
			if flow.visible:
				row.custom_minimum_size.y = 0.0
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
	# Which buttons are in the first row is only known once they have their places.
	flow.sort_children.connect(_join_focus, CONNECT_DEFERRED)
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
		looked.connect(func() -> void: _name_color(key, _choices[key].find_key(button)))
	for left: Signal in [button.focus_exited, button.mouse_exited]:
		left.connect(func() -> void: _name_color(key, _profile[key]))


func _name_color(key: String, dye: String) -> void:
	_names[key].text = "" if _is_dye_hidden(key) else ("Skin\n" if key == "skin" else "Color\n") + _choices[key][dye].get_meta("title")


func _add_dyes(row: Control, key: String, dyes: Dictionary, thing: String, swatch_size := SWATCH) -> void:
	_choices[key] = {}
	_names[key] = row.get_node("../Title")
	_names[key].add_theme_constant_override("line_spacing", -2)
	for dye: String in dyes:
		var swatch := _swatch(Color(dyes[dye][1]), "%s %s" % [dyes[dye][0], thing] if dye != Garment.OWN else "The %s’s own color" % thing, _change.bind({key: dye}))
		swatch.custom_minimum_size = swatch_size
		row.add_child(swatch)
		_choices[key][dye] = swatch
		swatch.set_meta("title", dyes[dye][0])
		_name_on_focus(swatch, key)


func _add_tiles(rows: Control) -> HFlowContainer:
	var tiles := HFlowContainer.new()
	tiles.add_theme_constant_override("h_separation", 5)
	tiles.add_theme_constant_override("v_separation", 7)
	tiles.sort_children.connect(_join_focus, CONNECT_DEFERRED)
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
	tile.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tile.add_theme_font_size_override("font_size", 16)
	tiles.add_child(tile)
	# Names get almost the whole width.
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var box := tile.get_theme_stylebox(state).duplicate()
		box.content_margin_left = 3.0
		box.content_margin_right = 3.0
		tile.add_theme_stylebox_override(state, box)
	tile.add_theme_constant_override("h_separation", 2)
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
