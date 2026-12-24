class_name InventoryCard
extends PanelContainer
## Everything the garden party carries: seeds, the harvest, materials and decorations. Also
## where materials are made into decorations.

signal closed
signal seeds_chosen(species: Species, saved: bool)
signal tool_chosen(tool: Garden.Tool)
signal decoration_chosen(kind_id: String)

enum Page { SEEDS, HARVEST, MATERIALS, DECORATIONS, CRAFT }
enum Filter { ALL, PLANT_NOW, SAVED }

const PAGES: Array[String] = ["Seeds", "Harvest", "Materials", "Decorations", "Craft"]
const FILTERS: Array[String] = ["All", "Plant now", "Saved varieties"]
const EMPTY: Array[String] = [
	"The seed box is empty. The seed stall at the market sells more.",
	"The basket is empty. Whatever you pick waits here until you sell or share it.",
	"",
	"Nothing is waiting to be placed. Craft a decoration, and it goes in here.",
	"",
]
const COLUMNS := 4
const TILE := Vector2(140.0, 124.0)
const GAP := 8.0
const LIST_HEIGHT := 470.0
const SIDE_WIDTH := 360.0
const PICTURE := 132
const NEED_ICON := 34

var _page := Page.SEEDS
var _filter := Filter.ALL
## The item looked at on each page.
var _chosen: Array[String] = ["", "", "", "", ""]
## The pages and their tabs are apart, so the tabs can move without the pages.
var _tabs := HBoxContainer.new()
var _filters := HBoxContainer.new()
var _scroll := ScrollContainer.new()
var _grid := GridContainer.new()
var _empty := CozyTheme.note()
var _picture := TextureRect.new()
var _name := CozyTheme.heading("", 28)
var _kind := CozyTheme.note()
var _facts := Label.new()
var _needs := VBoxContainer.new()
var _act := CozyTheme.button("", _on_act)
## Next to Craft, for whatever is already made.
var _place := CozyTheme.button("Place it", func() -> void: _place_piece(_chosen[_page]))
var _done := CozyTheme.secondary(CozyTheme.button("Close", close))
## A click only looks at an item, while Enter or a controller also goes on to its button.
var _by_mouse := false
## The piece crafted last, until another is looked at.
var _just_made := ""


func _ready() -> void:
	hide()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	column.add_child(top)
	var title := CozyTheme.heading("Inventory", 34)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_tabs.add_theme_constant_override("separation", 8)
	top.add_child(_tabs)
	for i in PAGES.size():
		_tabs.add_child(CozyTheme.tab(PAGES[i], _turn_to.bind(i)))
	column.add_child(_make_pages())
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if visible and (patch.has("market") or patch.has("nodes")):
			_refresh())
	Session.garden_replaced.connect(func() -> void:
		if visible:
			_refresh())
	Session.permissions_changed.connect(func() -> void:
		if visible:
			_refresh())


func _make_pages() -> Control:
	var pages := HBoxContainer.new()
	pages.add_theme_constant_override("separation", 24)
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(COLUMNS * (TILE.x + GAP) + 16.0, LIST_HEIGHT)
	pages.add_child(list)
	for i in FILTERS.size():
		_filters.add_child(CozyTheme.tab(FILTERS[i], _sift.bind(i)))
	list.add_theme_constant_override("separation", 10)
	list.add_child(_filters)
	_empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(_empty)
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", int(GAP))
	_grid.add_theme_constant_override("v_separation", int(GAP))
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_grid)
	list.add_child(_scroll)

	var side := VBoxContainer.new()
	side.custom_minimum_size.x = SIDE_WIDTH
	side.add_theme_constant_override("separation", 6)
	pages.add_child(side)
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_picture.custom_minimum_size.y = PICTURE
	side.add_child(_picture)
	side.add_child(_name)
	side.add_child(_kind)
	_facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_facts.add_theme_font_size_override("font_size", 18)
	side.add_child(_facts)
	_needs.add_theme_constant_override("separation", 2)
	side.add_child(_needs)
	side.add_spacer(false)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	_act.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_child(_act)
	buttons.add_child(_place)
	buttons.add_child(_done)
	side.add_child(buttons)
	return pages


func open() -> void:
	Session.is_talking = true
	show()
	CozyTheme.reveal(self)
	_turn_to(_page)


func close() -> void:
	if not visible:
		return
	hide()
	Session.is_talking = false
	closed.emit()


## Gives a controller somewhere to start from.
func focus_card() -> void:
	var tiles := _grid.get_children()
	if tiles.is_empty():
		_tabs.get_child(_page).grab_focus()
		return
	tiles[maxi(_items().find(_chosen[_page]), 0)].grab_focus()


func _turn_to(page: Page) -> void:
	_page = page
	_scroll.scroll_vertical = 0
	_refresh()
	focus_card()


func _sift(filter: Filter) -> void:
	_filter = filter
	_scroll.scroll_vertical = 0
	_refresh()


## The ids on the open page: packets, species, materials or pieces.
func _items() -> Array[String]:
	var market := Session.garden.market
	var ids: Array[String] = []
	match _page:
		Page.SEEDS:
			for species in Species.all():
				for prefix: String in ["", Species.SAVED]:
					if market.seeds.get(prefix + species.id, 0) <= 0:
						continue
					if _filter == Filter.SAVED and prefix == "":
						continue
					if _filter == Filter.PLANT_NOW and (Climate.here().needs_glass(species)
							or not GardenWords.is_worth_planting(species, Session.clock.day)):
						continue
					ids.append(prefix + species.id)
		Page.HARVEST:
			for species in Species.all():
				if market.count_of(species.id) > 0:
					ids.append(species.id)
		Page.MATERIALS:
			for material in RawMaterial.all():
				ids.append(material.id)
		Page.DECORATIONS:
			for kind in PieceKind.all():
				if market.crafted.get(kind.id, 0) > 0:
					ids.append(kind.id)
		Page.CRAFT:
			for kind in PieceKind.all():
				if not kind.craft.is_empty():
					ids.append(kind.id)
	return ids


func _refresh() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	var was_in_grid := focused != null and _grid.is_ancestor_of(focused)
	var was_acting := focused == _act
	for i in PAGES.size():
		(_tabs.get_child(i) as Button).button_pressed = i == _page
	for i in FILTERS.size():
		(_filters.get_child(i) as Button).button_pressed = i == _filter
	_filters.visible = _page == Page.SEEDS
	for old in _grid.get_children():
		_grid.remove_child(old)
		old.queue_free()
	var ids := _items()
	for id in ids:
		_grid.add_child(_make_tile(id))
	_scroll.visible = not ids.is_empty()
	_empty.visible = ids.is_empty()
	_empty.text = "No packets here just now. Try All." if _page == Page.SEEDS and _filter != Filter.ALL else EMPTY[_page]
	if not _chosen[_page] in ids:
		_chosen[_page] = "" if ids.is_empty() else ids[0]
	_show_details()
	if was_in_grid:
		focus_card()
	elif was_acting and (_act.disabled or not _act.visible):
		if _place.visible:
			_place.grab_focus()
		else:
			focus_card()


func _make_tile(id: String) -> Button:
	var count := _count_of(id)
	var tile := CozyTheme.secondary(CozyTheme.button(_title_of(id), _pick.bind(id)))
	tile.custom_minimum_size = TILE
	tile.icon = _picture_of(id, 72)
	tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	tile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tile.add_theme_font_size_override("font_size", 17)
	tile.add_theme_constant_override("line_spacing", -4)
	tile.accessibility_name = "%s, %d" % [_title_of(id), count]
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_corner_radius_all(13)
	focus.set_border_width_all(3)
	focus.border_color = CozyTheme.INK
	# Drawn inside the tile, because the list would cut off a wider outline.
	tile.add_theme_stylebox_override("focus", focus)
	var is_out := count == 0 if _page == Page.MATERIALS else _page == Page.CRAFT and count == 0 and not _can_craft(id)
	if is_out:
		for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			tile.add_theme_color_override(state, Color(1.0, 1.0, 1.0, 0.5))
	if count > 0 or _page == Page.MATERIALS:
		var corner := Label.new()
		corner.text = str(count)
		corner.add_theme_font_override("font", CozyTheme.strong_font())
		corner.add_theme_font_size_override("font_size", 20)
		corner.add_theme_color_override("font_color", CozyTheme.LEAF if count else CozyTheme.FADED_INK)
		corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		corner.offset_right = -12.0
		corner.offset_top = 6.0
		tile.add_child(corner)
	# Arrow keys look through the items without using any.
	tile.focus_entered.connect(_look_at.bind(id))
	return tile


func _pick(id: String) -> void:
	_look_at(id)
	var next := _next_button()
	if not _by_mouse and next != _done:
		next.grab_focus()


## The first button beside the list that does something.
func _next_button() -> Button:
	if _act.visible and not _act.disabled:
		return _act
	return _place if _place.visible else _done


## Marks the item whose details are shown, and leads from the end of each row to its buttons.
func _mark_tiles() -> void:
	var tiles := _grid.get_children()
	var chosen := _items().find(_chosen[_page])
	for i in tiles.size():
		var tile := tiles[i] as Button
		tile.add_theme_stylebox_override("normal", CozyTheme.painted(CozyTheme.Art.STITCH, 12) if i == chosen
			else CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 12, Color("f1e1cb")))
		if i % COLUMNS == COLUMNS - 1 or i == tiles.size() - 1:
			tile.focus_neighbor_right = tile.get_path_to(_next_button())
	for button: Button in [_act, _place, _done]:
		button.focus_neighbor_left = NodePath()
	if chosen >= 0:
		_next_button().focus_neighbor_left = _next_button().get_path_to(tiles[chosen])


func _look_at(id: String) -> void:
	if id != _just_made:
		_just_made = ""
	_chosen[_page] = id
	_show_details()


func _species_of(id: String) -> Species:
	return Species.find(id.trim_prefix(Species.SAVED))


func _title_of(id: String) -> String:
	match _page:
		Page.SEEDS:
			var species := _species_of(id)
			return Species.VARIETIES[species.id] if id.begins_with(Species.SAVED) else Species.capitalized(species.title)
		Page.HARVEST:
			return Species.capitalized(_species_of(id).title)
		Page.MATERIALS:
			return RawMaterial.find(id).title.capitalize()
	return PieceKind.find(id).label()


func _picture_of(id: String, size: int) -> Texture2D:
	match _page:
		Page.SEEDS when id.begins_with(Species.SAVED):
			return ToolIcons.variety(_species_of(id).id, size)
		Page.SEEDS, Page.HARVEST:
			return ToolIcons.plant(_species_of(id), size)
	return ToolIcons.item(id, size)


func _count_of(id: String) -> int:
	var market := Session.garden.market
	match _page:
		Page.SEEDS:
			return market.seeds.get(id, 0)
		Page.HARVEST:
			return market.count_of(id)
		Page.MATERIALS:
			return market.materials.get(id, 0)
	return market.crafted.get(id, 0)


func _can_craft(id: String) -> bool:
	return Session.garden.market.can_craft(PieceKind.find(id))


func _show_details() -> void:
	_describe(_chosen[_page])
	_mark_tiles()


func _describe(id: String) -> void:
	for part: Control in [_picture, _name, _kind, _facts]:
		part.visible = id != ""
	_needs.visible = id != "" and _page == Page.CRAFT
	_act.visible = id != "" and _page != Page.HARVEST
	_act.disabled = false
	_place.visible = _page == Page.CRAFT and _count_of(id) > 0 and Session.may_build(Session.own_id())
	if id == "":
		_act.visible = _page == Page.DECORATIONS
		_act.text = "Go to Craft"
		return
	_picture.texture = _picture_of(id, PICTURE)
	_name.text = _title_of(id)
	var count := _count_of(id)
	match _page:
		Page.SEEDS:
			var species := _species_of(id)
			_kind.text = "%d left" % count
			_facts.text = GardenWords.seed_note(species, Session.clock.day)
			_act.text = "Plant these"
		Page.HARVEST:
			var market := Session.garden.market
			_kind.text = "%d in the basket  ·  %s" % [count, GardenWords.quality_word(market.quality_of(id))]
			_facts.text = "Sells for %d coins at the market today." % market.quote(id, 1)
			if market.wanted(id) > 0:
				_facts.text += "\n\nA neighbor is hoping for %d of these." % market.wanted(id)
		Page.MATERIALS:
			_show_material(RawMaterial.find(id), count)
		Page.DECORATIONS:
			_kind.text = "%d ready to place" % count
			_facts.text = PieceKind.find(id).note
			_act.text = "Place it"
			_ask_the_host("Only the host can build now")
		Page.CRAFT:
			_show_recipe(PieceKind.find(id), count)


func _show_material(material: RawMaterial, count: int) -> void:
	_kind.text = "%d gathered" % count
	var today := Session.garden.wilds.count_of(material.id)
	var found := "All of today's are gathered. More turn up tomorrow morning." if today == 0 else \
		"%d %s in this garden today." % [today, material.node if today == 1 else material.nodes]
	_facts.text = "%s\n\n%s Use the %s." % [material.note, found, Garden.TOOL_NAMES[material.tool]]
	_act.text = "Take the %s" % Garden.TOOL_NAMES[material.tool]


func _show_recipe(kind: PieceKind, count: int) -> void:
	_kind.text = ("%d ready to place" % count if count else "Not made yet") if _just_made != kind.id else "Made! %d ready to place" % count
	_facts.text = kind.note
	if not kind.is_craft_only():
		_facts.text += "\nAlso sold for %s in Build." % kind.cost_text()
	for old in _needs.get_children():
		_needs.remove_child(old)
		old.queue_free()
	for material_id in kind.craft:
		var have: int = Session.garden.market.materials.get(material_id, 0)
		var need := kind.craft[material_id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var icon := TextureRect.new()
		icon.texture = ToolIcons.item(material_id, NEED_ICON)
		row.add_child(icon)
		var words := Label.new()
		words.text = "%s   %d of %d" % [RawMaterial.find(material_id).title.capitalize(), mini(have, need), need]
		words.add_theme_color_override("font_color", CozyTheme.LEAF if have >= need else CozyTheme.INK)
		row.add_child(words)
		_needs.add_child(row)
	_act.text = "Craft it"
	if not Session.garden.market.can_craft(kind):
		_act.disabled = true
		_act.text = "Gather more"
	_ask_the_host("Only the host can craft now")


func _ask_the_host(words: String) -> void:
	if not Session.may_build(Session.own_id()):
		_act.disabled = true
		_act.text = words


func _on_act() -> void:
	var id := _chosen[_page]
	match _page:
		Page.SEEDS:
			close()
			seeds_chosen.emit(_species_of(id), id.begins_with(Species.SAVED))
		Page.MATERIALS:
			close()
			tool_chosen.emit(RawMaterial.find(id).tool)
		Page.DECORATIONS when id == "":
			_turn_to(Page.CRAFT)
		Page.DECORATIONS:
			_place_piece(id)
		Page.CRAFT:
			Sounds.play("knock", -4.0)
			_just_made = id
			Session.craft(id)


func _place_piece(id: String) -> void:
	close()
	decoration_chosen.emit(id)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton:
		_by_mouse = event is InputEventMouseButton


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# The D-pad button that opens this also walks through it, so only the key closes it again.
	var is_key := event.is_action_pressed("inventory") and event is InputEventKey
	if is_key or event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif event is InputEventJoypadButton:
		for step: int in [-1, 1]:
			if event.is_action_pressed("tool_next" if step > 0 else "tool_previous"):
				get_viewport().set_input_as_handled()
				_turn_to(posmod(_page + step, PAGES.size()) as Page)
