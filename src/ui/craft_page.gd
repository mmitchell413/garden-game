class_name CraftPage
extends HBoxContainer
## The materials everyone gathered, what they can be made into, and the decorations that are
## waiting to be placed: three pages of the inventory with a list and the chosen item beside it.

signal tool_chosen(tool: Garden.Tool)
signal decoration_chosen(kind_id: String)
## There is nothing to place yet, so the way to change that is on another page.
signal crafting_wanted

const MATERIALS := "materials"
const DECORATIONS := "decorations"
const CRAFT := "craft"
const COLUMNS := 4
const TILE := Vector2(136.0, 122.0)
const GAP := 8.0
const SIDE_WIDTH := 300.0
const PICTURE := 132
const NEED_ICON := 34

var _page := MATERIALS
## The item looked at on each page.
var _chosen: Dictionary[String, String] = {}
var _scroll := ScrollContainer.new()
var _grid := GridContainer.new()
var _empty := CozyTheme.note("Nothing is waiting to be placed. Craft a decoration, and it goes in here.")
var _picture := TextureRect.new()
var _name := CozyTheme.heading("", 28)
var _kind := CozyTheme.note()
var _facts := Label.new()
var _needs := VBoxContainer.new()
var _act := CozyTheme.button("", _on_act)
## Next to Craft, for whatever is already made.
var _place := CozyTheme.button("Place it", func() -> void: decoration_chosen.emit(_chosen[_page]))
## A click only looks at an item, while Enter or a controller also goes on to its button.
var _by_mouse := false
## The piece crafted last, until another is looked at.
var _just_made := ""


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 24)
	_empty.custom_minimum_size.x = COLUMNS * (TILE.x + GAP) + 16.0
	add_child(_empty)
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", int(GAP))
	_grid.add_theme_constant_override("v_separation", int(GAP))
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.custom_minimum_size.x = COLUMNS * (TILE.x + GAP) + 16.0
	_scroll.add_child(_grid)
	add_child(_scroll)

	var side := VBoxContainer.new()
	side.custom_minimum_size.x = SIDE_WIDTH
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 6)
	add_child(side)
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
	for button: Button in [_act, _place]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_child(button)
	side.add_child(buttons)
	Session.permissions_changed.connect(func() -> void:
		if is_visible_in_tree():
			refresh())


func show_page(page: String) -> void:
	if page != _page:
		_page = page
		_just_made = ""
		_scroll.scroll_vertical = 0
	refresh()


## How many materials or decorations there are, for the list of pages.
static func total(tally: Dictionary[String, int]) -> int:
	var sum := 0
	for id in tally:
		sum += tally[id]
	return sum


## The ids on the open page.
func _items() -> Array[String]:
	var ids: Array[String] = []
	if _page == MATERIALS:
		for material in RawMaterial.all():
			ids.append(material.id)
		return ids
	for kind in PieceKind.all():
		if not kind.craft.is_empty() if _page == CRAFT else _count_of(kind.id) > 0:
			ids.append(kind.id)
	return ids


func refresh() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	var was_in_grid := focused != null and _grid.is_ancestor_of(focused)
	var was_acting := focused == _act
	MenuParts.clear(_grid)
	var ids := _items()
	for id in ids:
		_grid.add_child(_make_tile(id))
	_scroll.visible = not ids.is_empty()
	_empty.visible = ids.is_empty()
	if not _chosen.get(_page, "") in ids:
		_chosen[_page] = "" if ids.is_empty() else ids[0]
	_show_details()
	if was_in_grid:
		_focus_chosen()
	elif was_acting and (_act.disabled or not _act.visible):
		if _place.visible:
			_place.grab_focus()
		else:
			_focus_chosen()


func _focus_chosen() -> void:
	var chosen := _items().find(_chosen[_page])
	if chosen >= 0:
		_grid.get_child(chosen).grab_focus()
	else:
		_act.grab_focus()


func _make_tile(id: String) -> Button:
	var count := _count_of(id)
	var tile := CozyTheme.secondary(CozyTheme.button(_title_of(id), _pick.bind(id)))
	tile.custom_minimum_size = TILE
	tile.icon = ToolIcons.item(id, 72)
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
	if count == 0 and not (_page == CRAFT and _can_craft(id)):
		for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			tile.add_theme_color_override(state, Color(1.0, 1.0, 1.0, 0.5))
	if count > 0 or _page == MATERIALS:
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
	if next and not _by_mouse:
		next.grab_focus()


## The first button beside the list that does something, or null.
func _next_button() -> Button:
	if _act.visible and not _act.disabled:
		return _act
	return _place if _place.visible else null


## Marks the item whose details are shown, and leads from the end of each row to its button.
func _mark_tiles() -> void:
	var tiles := _grid.get_children()
	var chosen := _items().find(_chosen[_page])
	var next := _next_button()
	for i in tiles.size():
		var tile := tiles[i] as Button
		tile.add_theme_stylebox_override("normal", CozyTheme.painted(CozyTheme.Art.STITCH, 12) if i == chosen
			else CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 12, Color("f1e1cb")))
		if i % COLUMNS == COLUMNS - 1 or i == tiles.size() - 1:
			tile.focus_neighbor_right = tile.get_path_to(next if next else tile)
	for button: Button in [_act, _place]:
		button.focus_neighbor_left = NodePath()
	if next and chosen >= 0:
		next.focus_neighbor_left = next.get_path_to(tiles[chosen])


func _look_at(id: String) -> void:
	if id != _just_made:
		_just_made = ""
	_chosen[_page] = id
	_show_details()


func _title_of(id: String) -> String:
	return RawMaterial.find(id).title.capitalize() if _page == MATERIALS else PieceKind.find(id).label()


func _count_of(id: String) -> int:
	var market := Session.garden.market
	return (market.materials if _page == MATERIALS else market.crafted).get(id, 0)


func _can_craft(id: String) -> bool:
	return Session.garden.market.can_craft(PieceKind.find(id))


func _show_details() -> void:
	_describe(_chosen[_page])
	_mark_tiles()


func _describe(id: String) -> void:
	for part: Control in [_picture, _name, _kind, _facts]:
		part.visible = id != ""
	_needs.visible = _page == CRAFT
	_act.disabled = false
	_place.visible = _page == CRAFT and _count_of(id) > 0 and Session.may_build(Session.own_id())
	if id == "":
		_act.text = "Go to Craft"
		return
	_picture.texture = ToolIcons.item(id, PICTURE)
	_name.text = _title_of(id)
	var count := _count_of(id)
	match _page:
		MATERIALS:
			_show_material(RawMaterial.find(id), count)
		DECORATIONS:
			_kind.text = "%d ready to place" % count
			_facts.text = PieceKind.find(id).note
			_act.text = "Place it"
			_ask_the_host("Only the host can build")
		CRAFT:
			_show_recipe(PieceKind.find(id), count)


func _show_material(material: RawMaterial, count: int) -> void:
	_kind.text = "%d gathered" % count
	var today := Session.garden.wilds.count_of(material.id)
	var found := "All of today's are gathered. More turn up tomorrow morning." if today == 0 else \
		"%d %s in this garden today." % [today, material.node if today == 1 else material.nodes]
	_facts.text = "%s\n\n%s Use the %s." % [material.note, found, Garden.TOOL_NAMES[material.tool]]
	_act.text = "Take the %s" % Garden.TOOL_NAMES[material.tool]


func _show_recipe(kind: PieceKind, count: int) -> void:
	_kind.text = "%d ready to place" % count if count else "Not made yet"
	if _just_made == kind.id:
		_kind.text = "Made! " + _kind.text
	_facts.text = kind.note
	if not kind.is_craft_only():
		_facts.text += "\nAlso sold for %s in Build." % kind.cost_text()
	MenuParts.clear(_needs)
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
	_ask_the_host("Only the host can craft")


func _ask_the_host(words: String) -> void:
	if not Session.may_build(Session.own_id()):
		_act.disabled = true
		_act.text = words


func _on_act() -> void:
	var id := _chosen[_page]
	match _page:
		MATERIALS:
			tool_chosen.emit(RawMaterial.find(id).tool)
		DECORATIONS when id == "":
			crafting_wanted.emit()
		DECORATIONS:
			decoration_chosen.emit(id)
		CRAFT:
			_just_made = id
			Sounds.play("knock", -4.0)
			Session.craft(id)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton:
		_by_mouse = event is InputEventMouseButton
