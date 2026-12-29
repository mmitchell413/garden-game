class_name BuildBar
extends VBoxContainer
## What can be built, along the bottom of the screen while the plans are out.

const KEYS := "{groups}  change group      %s{move_piece}  move      {hold_take_back}  take back      {build}  finish building"

## More kinds than this would not fit in one row, so the row moves along with the choice.
const MOST_OPTIONS := 6
const SAMPLE := 64.0

var _builder: Builder
var _slots: Array[PanelContainer] = []
var _shelves := HBoxContainer.new()
var _options := HBoxContainer.new()
var _cost := Label.new()
var _coin := TextureRect.new()
var _note := CozyTheme.note()
var _keys := Label.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", 10)
	var detail := PanelContainer.new()
	detail.add_theme_stylebox_override("panel", CozyTheme.slip())
	detail.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	detail.custom_minimum_size.x = 640.0
	add_child(detail)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 6)
	detail.add_child(words)
	_shelves.alignment = BoxContainer.ALIGNMENT_CENTER
	_shelves.add_theme_constant_override("separation", 18)
	words.add_child(_shelves)
	_options.alignment = BoxContainer.ALIGNMENT_CENTER
	_options.add_theme_constant_override("separation", 6)
	words.add_child(_options)
	var summary := HBoxContainer.new()
	summary.add_theme_constant_override("separation", 10)
	_coin.texture = ToolIcons.coin(24)
	_coin.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	summary.add_child(_coin)
	_cost.add_theme_color_override("font_color", CozyTheme.LEAF)
	_cost.add_theme_font_override("font", CozyTheme.strong_font())
	summary.add_child(_cost)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.add_child(_note)
	words.add_child(summary)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(row)
	for i in Builder.groups.size():
		row.add_child(_make_slot(i))
	_keys.add_theme_font_size_override("font_size", 18)
	_keys.add_theme_stylebox_override("normal", CozyTheme.slip())
	_keys.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_keys.text = Controls.fill(KEYS % "")
	Controls.changed.connect(func() -> void:
		if is_instance_valid(_builder):
			refresh())
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_keys)


func use_builder(builder: Builder) -> void:
	_builder = builder
	builder.chose.connect(refresh)
	builder.toggled.connect(refresh)
	refresh()


## Where the words about the chosen piece begin, on the screen.
func panel_top() -> float:
	return (get_child(0) as Control).global_position.y


func refresh() -> void:
	var keys := KEYS if _builder.is_offered(0) or Controls.is_pad else KEYS.replace("{groups}", "{tool_6}, {tool_7}, {tool_8} and {tool_9}")
	if _builder.is_painting():
		keys = keys.replace("{move_piece}  move      ", "").replace("{hold_take_back}  take back      ", "")
	if _builder.is_papering():
		keys = keys.replace("{move_piece}  move      ", "").replace("take back", "take up" if _builder.paper.sort == Wallpaper.FLOORING else "take down")
	_keys.text = Controls.fill(keys % ({Wallpaper.PAPER: "{right_tool}  whole room      ", Wallpaper.FLOORING: "", Wallpaper.CURTAINS: "{right_tool}  every window      "}[_builder.paper.sort] if _builder.is_papering() else "" if _builder.is_painting() else "{right_tool}  turn      " if _builder.is_free() else ""))
	for i in _slots.size():
		_slots[i].visible = _builder.is_offered(i)
		_slots[i].add_theme_stylebox_override("panel", CozyTheme.slip(i == _builder.group))
		_slots[i].custom_minimum_size.y = 114 if i == _builder.group else 96
	MenuParts.clear(_options)
	if _builder.is_papering():
		_show_papers()
		return
	if _builder.is_painting():
		_show_paints()
		return
	var kinds := _builder.options()
	# Nothing of the last sort goes in the cottage. Building there opens on another one.
	if kinds.is_empty():
		return
	var chosen := _builder.kind()
	_show_shelves(chosen)
	if _shelves.visible:
		kinds = kinds.filter(func(kind: PieceKind) -> bool: return kind.shelf == chosen.shelf)
	var first := clampi(kinds.find(chosen) - MOST_OPTIONS / 2, 0, maxi(kinds.size() - MOST_OPTIONS, 0))
	if first > 0:
		_options.add_child(_make_more("‹"))
	for kind in kinds.slice(first, first + MOST_OPTIONS):
		_options.add_child(_make_option(kind.label(), kind == chosen))
	if first + MOST_OPTIONS < kinds.size():
		_options.add_child(_make_more("›"))
	_add_next("Next piece")
	var ready: int = Session.garden.market.crafted.get(chosen.id, 0)
	_cost.text = "None left" if chosen.is_craft_only() else chosen.cost_text()
	if ready:
		_cost.text = "Place owned · %d left" % ready
		if not chosen.is_craft_only():
			_cost.text += "   ·   Then %s" % chosen.cost_text()
	_coin.visible = not ready and not chosen.is_craft_only()
	if _builder.needs_recipe():
		_note.text = "%s  Open recipe" % Controls.button_for("menu" if Controls.is_pad else "inventory")
		return
	if not _builder.is_offered(0) and chosen.group == "wildlife":
		_note.text = "Only for show in here. Visitors come to the ones outdoors."
		return
	_note.text = chosen.note
	if _builder.color_for(chosen) != "":
		_note.text = "Goes up in %s. %s" % [PieceKind.find(_builder.color_for(chosen)).title, chosen.note]


func _add_next(words: String) -> void:
	var next := Label.new()
	next.text = "  %s  %s" % [Controls.button_for("next_seed"), words]
	next.add_theme_color_override("font_color", CozyTheme.FADED_INK)
	next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_options.add_child(next)


## Samples of the wallpapers, floors or curtains, with the chosen one on a green slip.
func _show_papers() -> void:
	var chosen := _builder.paper
	var sorts: Array[String] = []
	sorts.assign(Wallpaper.DATA.keys())
	_list_shelves(sorts, chosen.sort, {Wallpaper.PAPER: "Wallpaper", Wallpaper.FLOORING: "Floors", Wallpaper.CURTAINS: "Curtains"})
	var papers := Wallpaper.all(chosen.sort)
	var first := clampi(papers.find(chosen) - MOST_OPTIONS / 2, 0, papers.size() - MOST_OPTIONS)
	if first > 0:
		_options.add_child(_make_more("‹"))
	for paper in papers.slice(first, first + MOST_OPTIONS):
		var slip := PanelContainer.new()
		slip.add_theme_stylebox_override("panel", CozyTheme.painted(CozyTheme.Art.GREEN if paper == chosen else CozyTheme.Art.PAPER_SLIP, 7))
		var sample := TextureRect.new()
		sample.texture = paper.sample()
		sample.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sample.custom_minimum_size = Vector2.ONE * SAMPLE
		slip.add_child(sample)
		_options.add_child(slip)
	if first + MOST_OPTIONS < papers.size():
		_options.add_child(_make_more("›"))
	_add_next({Wallpaper.PAPER: "Next paper", Wallpaper.FLOORING: "Next floor", Wallpaper.CURTAINS: "Next curtains"}[chosen.sort])
	_coin.visible = true
	_cost.text = "%s  ·  %d coins%s" % [chosen.title, chosen.cost, {Wallpaper.PAPER: " a wall", Wallpaper.FLOORING: "", Wallpaper.CURTAINS: " a window"}[chosen.sort]]
	_note.text = chosen.note


## A pot of each paint, after the finish that things come with. Those not brewed yet are pale, with what they are made of.
func _show_paints() -> void:
	_shelves.visible = false
	for paint in Builder.colors():
		var slip := PanelContainer.new()
		slip.add_theme_stylebox_override("panel", CozyTheme.painted(CozyTheme.Art.GREEN if paint == _builder.color else CozyTheme.Art.PAPER_SLIP, 7))
		var pot := TextureRect.new()
		pot.texture = ToolIcons.item(paint if paint != "" else "bare_wood", int(SAMPLE))
		pot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pot.custom_minimum_size = Vector2.ONE * SAMPLE
		pot.modulate.a = 1.0 if _builder.has_brewed(paint) or paint == _builder.color else 0.55
		slip.add_child(pot)
		if not _builder.has_brewed(paint):
			# What it still needs, in the corner.
			var need: String = PieceKind.find(paint).craft.keys()[0]
			var badge := TextureRect.new()
			badge.texture = ToolIcons.item(need, 30) if RawMaterial.find(need) else ToolIcons.plant(Species.find(need), 30)
			badge.size_flags_horizontal = Control.SIZE_SHRINK_END
			badge.size_flags_vertical = Control.SIZE_SHRINK_END
			slip.add_child(badge)
		_options.add_child(slip)
	_add_next("Next color")
	_coin.visible = false
	if _builder.color == "":
		_cost.text = "Original finish"
		_note.text = "The look it came with. Taking paint off is free too."
		return
	var chosen := PieceKind.find(_builder.color)
	if _builder.has_brewed(chosen.id):
		_cost.text = chosen.label()
		_note.text = "Free, and never runs out. New fences go up in this color too."
		return
	_cost.text = "%s  ·  not brewed yet" % chosen.label()
	_note.text = "%s  Open recipe" % Controls.button_for("menu" if Controls.is_pad else "inventory")


## The sorts of decoration there are pieces of, with the chosen one marked.
func _show_shelves(chosen: PieceKind) -> void:
	_list_shelves(_builder.shelves(), chosen.shelf, PieceKind.SHELVES)


func _list_shelves(all: Array[String], chosen: String, names: Dictionary) -> void:
	MenuParts.clear(_shelves)
	_shelves.visible = all.size() > 1
	if not _shelves.visible:
		return
	# Keep long lists of shelves within the same width as the row of pieces.
	var first := clampi(all.find(chosen) - 2, 0, maxi(0, all.size() - 5))
	if first > 0:
		_shelves.add_child(_make_more("‹"))
	for shelf in all.slice(first, first + 5):
		var label := Label.new()
		label.text = names[shelf]
		label.add_theme_font_size_override("font_size", 18)
		label.add_theme_color_override("font_color", CozyTheme.LEAF if shelf == chosen else CozyTheme.FADED_INK)
		if shelf == chosen:
			label.add_theme_font_override("font", CozyTheme.strong_font())
		_shelves.add_child(label)
	if first + 5 < all.size():
		_shelves.add_child(_make_more("›"))
	# Past the last shelf the controller button goes on to another group.
	if Controls.is_pad and all.find(chosen) == all.size() - 1:
		return
	var next := Label.new()
	next.text = "%s  Change shelf" % Controls.button_for("group_next" if Controls.is_pad else "tool_%d" % (_builder.group + 1))
	next.add_theme_font_size_override("font_size", 18)
	next.add_theme_color_override("font_color", CozyTheme.INK)
	_shelves.add_child(next)


func _make_more(sign: String) -> Label:
	var more := Label.new()
	more.text = sign
	more.add_theme_font_override("font", CozyTheme.strong_font())
	more.add_theme_font_size_override("font_size", 28)
	return more


func _make_option(text: String, is_chosen: bool) -> Control:
	var option := PanelContainer.new()
	var box := CozyTheme.painted(CozyTheme.Art.GREEN if is_chosen else CozyTheme.Art.PAPER_SLIP, 9)
	option.add_theme_stylebox_override("panel", box)
	var label := Label.new()
	label.text = text
	if is_chosen:
		label.add_theme_color_override("font_color", CozyTheme.PAPER)
	option.add_child(label)
	return option


func _make_slot(index: int) -> Control:
	var slot := PanelContainer.new()
	slot.size_flags_vertical = Control.SIZE_SHRINK_END
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.custom_minimum_size = Vector2(110.0, 0.0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", -2)
	slot.add_child(column)
	var icon := TextureRect.new()
	icon.texture = ToolIcons.building(Builder.groups[index], 52)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	column.add_child(icon)
	var label := Label.new()
	label.text = Toolbar.slot_name(index, "room" if Builder.groups[index] == Builder.WALLS else Builder.groups[index])
	Controls.changed.connect(func() -> void: label.text = Toolbar.slot_name(index, "room" if Builder.groups[index] == Builder.WALLS else Builder.groups[index]))
	label.add_theme_font_size_override("font_size", 17)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	_slots.append(slot)
	return slot
