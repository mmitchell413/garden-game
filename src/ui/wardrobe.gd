class_name Wardrobe
extends HBoxContainer
## Dresses the player's gnome: gender, hair, hat, and a piece and dye for each slot of
## data/clothes.json. Every change shows at once, to friends too, and is kept for next time.

const LABEL_WIDTH := 100.0
const WORD_HEIGHT := 46.0
## Small enough for twelve dyes in a row.
const SWATCH := Vector2(37.0, 36.0)
const PORTRAIT := Vector2(330.0, 360.0)
const TURN := PI / 4.0
const HAT_SHAPES: Array[String] = ["M3 26L16 2L29 26Z", "M2 26Q5 -3 30 10L25 16L19 12L27 26Z",
	"M1 26L3 21L7 20L15 7L24 20L30 21L31 26Z", "M3 26Q13 -8 27 7Q30 17 18 12Q27 9 20 7L29 26Z"]

## Everything there is to choose, which may be longer than the page.
var scroll := ScrollContainer.new()

var _profile := {}
var _portrait := GnomePortrait.new()
## Key of the profile -> its buttons by the value they stand for.
var _choices: Dictionary[String, Dictionary] = {}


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

	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	# Room for the outline of whatever has the focus, which the scroll area would cut off.
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 8)
	scroll.add_child(margin)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 9)
	margin.add_child(rows)

	_add_words(_add_row(rows, "Gender"), "gender", GnomeProfile.GENDERS, func(gender: String) -> void:
		_change(GnomeProfile.with_gender(_profile, gender)))
	_add_words(_add_row(rows, "Hair"), "hair", GnomeProfile.HAIRS)
	_add_words(_add_row(rows, "Beard"), "beard", {true: "Beard", false: "No beard"})
	var hats := _add_row(rows, "Hat", SWATCH.y)
	_choices["hat"] = {}
	for i in GnomeProfile.HAT_NAMES.size():
		var hat := _swatch(CozyTheme.PAPER_EDGE, GnomeProfile.HAT_NAMES[i], func() -> void:
			Settings.hat = i
			_change({"hat": i}))
		hat.icon = CozyTheme.svg('<svg xmlns="http://www.w3.org/2000/svg" width="26" height="26" viewBox="0 0 32 32"><path d="%s" fill="#%s"/></svg>' % [HAT_SHAPES[i], GnomeProfile.HAT_COLORS[i].to_html(false)])
		hats.add_child(hat)
		_choices["hat"][i] = hat
	for slot: String in Garment.slots:
		rows.add_child(HSeparator.new())
		var pieces := {}
		for piece in Garment.all(slot):
			pieces[piece.id] = piece.title
		_add_words(_add_row(rows, Garment.slots[slot]["name"]), slot, pieces)
		_add_dyes(_add_row(rows, "Color", SWATCH.y), slot)
	Session.roster_changed.connect(func() -> void:
		if is_visible_in_tree():
			refresh())


## Shows the gnome as it is now.
func refresh() -> void:
	_profile = Session.roster[Session.own_id()].duplicate() if Session.roster.has(Session.own_id()) else Settings.profile()
	_show()
	# Hats tell friends apart, so nobody wears the same one.
	for i: int in _choices["hat"]:
		var hat: Button = _choices["hat"][i]
		hat.disabled = Session.is_hat_taken(i)
		hat.tooltip_text = GnomeProfile.HAT_NAMES[i] + (" (a friend has this one on)" if hat.disabled else "")


func focus_first() -> void:
	_choices["gender"][_profile["gender"]].grab_focus()


func _change(changes: Dictionary) -> void:
	_profile.merge(changes, true)
	Settings.remember_look(_profile)
	if Session.is_active():
		Session.change_look(_profile)
	# A guest sees it before the host's answer comes back.
	_show()


func _show() -> void:
	_portrait.model.dress(_profile)
	for key in _choices:
		for value: Variant in _choices[key]:
			_choices[key][value].set_pressed_no_signal(value == _profile[key])


func _add_row(rows: Control, title: String, height := WORD_HEIGHT) -> HFlowContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	rows.add_child(row)
	var label := Label.new()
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


func _add_dyes(row: Control, slot: String) -> void:
	var key := slot + "_dye"
	_choices[key] = {}
	var dyes := Garment.dyes(slot)
	for dye: String in dyes:
		var color := Color(dyes[dye][1])
		var title := "%s %s" % [dyes[dye][0], String(Garment.slots[slot]["name"]).to_lower()]
		var swatch := _swatch(color, title, _change.bind({key: dye}))
		row.add_child(swatch)
		_choices[key][dye] = swatch


func _swatch(color: Color, title: String, action: Callable) -> Button:
	var swatch := Button.new()
	swatch.toggle_mode = true
	swatch.custom_minimum_size = SWATCH
	swatch.tooltip_text = title
	swatch.accessibility_name = title
	swatch.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = color.lightened(0.1) if state == "hover" else color
		if state == "disabled":
			box.bg_color.a = 0.35
		box.set_content_margin_all(2)
		box.set_corner_radius_all(12)
		# Pale dyes would fade into the paper without an edge.
		box.border_color = color.darkened(0.18)
		box.set_border_width_all(2)
		if state.contains("pressed"):
			# A pale ring inside the dark one shows on every dye.
			box.border_color = CozyTheme.INK
			box.set_border_width_all(4)
			box.shadow_color = CozyTheme.PAPER
			box.shadow_size = 2
		swatch.add_theme_stylebox_override(state, box)
	swatch.add_theme_color_override("icon_disabled_color", Color(1.0, 1.0, 1.0, 0.35))
	swatch.pressed.connect(func() -> void:
		action.call()
		swatch.set_pressed_no_signal(true))
	return swatch
