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

## Recipes that turned up since this player last looked at them.
static var unseen: Array[String] = []

var _page := MATERIALS
## The item looked at on each page.
var _chosen: Dictionary[String, String] = {}
var _scroll := ScrollContainer.new()
## A heading and a grid of tiles for each sort of decoration, or one grid of materials.
var _list := VBoxContainer.new()
var _tiles: Array[Button] = []
var _empty := CozyTheme.note("Nothing is waiting to be placed. Craft a decoration, and it goes in here.")
var _picture := TextureRect.new()
var _name := CozyTheme.heading("", 28)
var _kind := CozyTheme.note()
var _facts := Label.new()
var _about := VBoxContainer.new()
var _turns: Array[Button] = []
var _needs := VBoxContainer.new()
var _flower_row := HBoxContainer.new()
var _flower_name := Label.new()
var _flower_picture := TextureRect.new()
## Recipe with a choice -> the flower or herb chosen for it.
var _filling: Dictionary[String, String] = {}
var _act := CozyTheme.button("", _on_act)
## Next to Craft, for whatever is already made.
var _place := CozyTheme.button("Place it", func() -> void: decoration_chosen.emit(_to_craft(_chosen[_page])))
## A click only looks at an item, while Enter or a controller also goes on to its button.
var _by_mouse := false
## The piece crafted last, until another is looked at.
var _just_made := ""


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 24)
	_empty.custom_minimum_size.x = COLUMNS * (TILE.x + GAP) + 16.0
	add_child(_empty)
	_list.add_theme_constant_override("separation", int(GAP))
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.custom_minimum_size.x = COLUMNS * (TILE.x + GAP) + 16.0
	_scroll.add_child(_list)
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
	_facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_about.add_theme_constant_override("separation", 6)
	_about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_about.add_child(_facts)
	_flower_row.add_theme_constant_override("separation", 8)
	for step: int in [-1, 1]:
		var turn := CozyTheme.secondary(CozyTheme.button("‹" if step < 0 else "›", _step_filling.bind(step)))
		turn.accessibility_name = "Another kind"
		turn.custom_minimum_size.x = 44.0
		_flower_row.add_child(turn)
		_turns.append(turn)
	_flower_row.add_child(_flower_picture)
	_flower_row.move_child(_flower_picture, 1)
	_flower_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flower_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_flower_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_flower_row.add_child(_flower_name)
	_flower_row.move_child(_flower_name, 2)
	_about.add_child(_flower_row)
	_needs.add_theme_constant_override("separation", 2)
	_about.add_child(_needs)
	# Long lists scroll at the largest text, and the buttons below stay in view.
	var reading := ScrollContainer.new()
	reading.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	reading.size_flags_vertical = Control.SIZE_EXPAND_FILL
	reading.follow_focus = true
	# Room for the outline of the arrows, which the scroll area would cut off.
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 4)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(_about)
	reading.add_child(margin)
	side.add_child(reading)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	for button: Button in [_act, _place]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_child(button)
	side.add_child(buttons)
	Session.permissions_changed.connect(func() -> void:
		if is_visible_in_tree():
			refresh())


## Marks these recipes as new until they are looked at.
static func announce(recipes: Array[String]) -> void:
	for id in recipes:
		if not id in unseen:
			unseen.append(id)


func show_page(page: String) -> void:
	if page != _page:
		_page = page
		_just_made = ""
		_scroll.scroll_vertical = 0
	var fresh := unseen.filter(func(id: String) -> bool: return id in _items()) if _page == CRAFT else []
	if fresh.is_empty():
		refresh()
		return
	# Start at the first of the new ones, in the order of the shelves.
	fresh.sort_custom(func(a: String, b: String) -> bool: return _items().find(a) < _items().find(b))
	_chosen[CRAFT] = fresh[0]
	refresh()
	# Its ribbon stays for now, and the next visit starts at another.
	unseen.erase(fresh[0])
	await get_tree().process_frame
	await get_tree().process_frame
	var at := _items().find(fresh[0])
	if _page == CRAFT and at >= 0 and at < _tiles.size():
		_scroll.ensure_control_visible(_tiles[at])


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
	for shelf in PieceKind.SHELVES:
		ids.append_array(_on_shelf(shelf))
	return ids


## What to show of one sort of decoration.
func _on_shelf(shelf: String) -> Array[String]:
	var ids: Array[String] = []
	for kind in PieceKind.all():
		if kind.shelf == shelf and _page == CRAFT and not kind.craft.is_empty() and Session.garden.market.is_discovered(kind):
			ids.append(kind.id)
	if _page == DECORATIONS:
		var crafted := Session.garden.market.crafted
		for kind in PieceKind.all():
			if kind.shelf != shelf:
				continue
			if crafted.has(kind.id):
				ids.append(kind.id)
			var variants := crafted.keys().filter(func(made: String) -> bool: return made != kind.id and PieceKind.find(made).base == kind.id)
			variants.sort()
			ids.append_array(variants)
	return ids


## The flowers or herbs in the basket that can fill this, with those that nobody has asked for
## first, and then those in one already made.
static func fillings(kind: PieceKind) -> Array[String]:
	var market := Session.garden.market
	var found: Array[String] = []
	if not kind or not kind.has_choice():
		return found
	for species_id: String in market.stores:
		if kind.takes(Species.find(species_id)):
			found.append(species_id)
	found.sort_custom(func(a: String, b: String) -> bool:
		return market.spare(a) > market.spare(b) if market.spare(a) != market.spare(b) else a < b)
	for made: String in market.crafted:
		var variant := PieceKind.find(made)
		if variant.base == kind.id and not variant.filling in found:
			found.append(variant.filling)
	return found


## Keeps what was chosen for each, as long as there is some of it.
func _filling_of(id: String) -> String:
	var choices := fillings(PieceKind.find(id))
	if not _filling.get(id, "") in choices:
		_filling[id] = "" if choices.is_empty() else choices[0]
	return _filling[id]


func _step_filling(step: int) -> void:
	var id := _chosen[_page]
	var all := fillings(PieceKind.find(id))
	if all.is_empty():
		return
	all.sort()
	_filling[id] = all[posmod(all.find(_filling_of(id)) + step, all.size())]
	_just_made = ""
	_show_details()


## What the button makes: a recipe with any flower or herb needs one chosen first.
func _to_craft(id: String) -> String:
	return "%s/%s" % [id, _filling_of(id)] if PieceKind.find(id).has_choice() and _filling_of(id) != "" else id


func refresh() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	var was_in_grid := focused != null and _list.is_ancestor_of(focused)
	var was_acting := focused == _act
	MenuParts.clear(_list)
	_tiles.clear()
	var ids := _items()
	if _page == MATERIALS:
		_add_grid(ids)
	else:
		for shelf in PieceKind.SHELVES:
			var on_shelf := _on_shelf(shelf)
			if not on_shelf.is_empty():
				_list.add_child(CozyTheme.heading(PieceKind.SHELVES[shelf], 21))
				_add_grid(on_shelf)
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


func _add_grid(ids: Array[String]) -> void:
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", int(GAP))
	grid.add_theme_constant_override("v_separation", int(GAP))
	for id in ids:
		var tile := _make_tile(id)
		_tiles.append(tile)
		grid.add_child(tile)
	_list.add_child(grid)


func _focus_chosen() -> void:
	var chosen := _items().find(_chosen[_page])
	if chosen >= 0:
		_tiles[chosen].grab_focus()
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
	elif _page == CRAFT and not Session.garden.market.knows(PieceKind.find(id)):
		var lesson := Label.new()
		lesson.text = "Ask %s" % Neighbor.find(PieceKind.find(id).teacher).title
		lesson.add_theme_font_size_override("font_size", 15)
		lesson.add_theme_color_override("font_color", CozyTheme.INK)
		lesson.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lesson.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lesson.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		lesson.grow_vertical = Control.GROW_DIRECTION_BEGIN
		lesson.offset_bottom = -4.0
		tile.add_child(lesson)
	if _page == CRAFT and id in unseen:
		var ribbon := Label.new()
		ribbon.name = "New"
		ribbon.text = "New"
		ribbon.add_theme_font_override("font", CozyTheme.strong_font())
		ribbon.add_theme_font_size_override("font_size", 16)
		ribbon.add_theme_color_override("font_color", Palette.CREAM)
		var cloth := StyleBoxFlat.new()
		cloth.bg_color = CozyTheme.LEAF
		cloth.set_corner_radius_all(7)
		cloth.content_margin_left = 7.0
		cloth.content_margin_right = 7.0
		ribbon.add_theme_stylebox_override("normal", cloth)
		ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ribbon.position = Vector2(7.0, 7.0)
		tile.add_child(ribbon)
	# Arrow keys look through the items without using any.
	tile.focus_entered.connect(_look_at.bind(id))
	tile.focus_entered.connect(_show_heading.bind(tile))
	return tile


func _pick(id: String) -> void:
	_look_at(id)
	var next := _next_button()
	if next and not _by_mouse:
		next.grab_focus()
	elif _flower_row.visible and not _by_mouse:
		_turns[0].grab_focus()


## The first button beside the list that does something, or null.
func _next_button() -> Button:
	if _act.visible and not _act.disabled:
		return _act
	return _place if _place.visible else null


## Marks the item whose details are shown, and leads from the end of each row to its button.
func _mark_tiles() -> void:
	var tiles := _tiles
	var chosen := _items().find(_chosen[_page])
	var next := _next_button()
	for i in tiles.size():
		var tile := tiles[i] as Button
		tile.add_theme_stylebox_override("normal", CozyTheme.painted(CozyTheme.Art.STITCH, 12) if i == chosen
			else CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 12, Color("f1e1cb")))
		var place := tile.get_index()
		if place % COLUMNS == COLUMNS - 1 or place == tile.get_parent().get_child_count() - 1:
			tile.focus_neighbor_right = tile.get_path_to(next if next else tile)
	for button: Button in [_act, _place] + _turns:
		for side: String in ["left", "right", "top", "bottom"]:
			button.set("focus_neighbor_" + side, NodePath())
	if chosen < 0:
		return
	var tile := tiles[chosen]
	if next:
		next.focus_neighbor_left = next.get_path_to(tile)
	if not _flower_row.visible:
		return
	# The arrows that choose a flower lie between the list and the buttons.
	if tile.get_index() % COLUMNS == COLUMNS - 1 or tile.get_index() == tile.get_parent().get_child_count() - 1:
		tile.focus_neighbor_right = tile.get_path_to(_turns[0])
	_turns[0].focus_neighbor_left = _turns[0].get_path_to(tile)
	_turns[0].focus_neighbor_right = _turns[0].get_path_to(_turns[1])
	_turns[1].focus_neighbor_left = _turns[1].get_path_to(_turns[0])
	for turn in _turns:
		turn.focus_neighbor_bottom = turn.get_path_to(next if next else turn)
	for button: Button in [_act, _place]:
		button.focus_neighbor_top = button.get_path_to(_turns[0])


## The name of the shelf comes into view along with its first row.
func _show_heading(tile: Button) -> void:
	await get_tree().process_frame
	if is_instance_valid(tile) and tile.has_focus() and tile.get_index() < COLUMNS and tile.get_parent().get_index() > 0:
		_scroll.ensure_control_visible(_list.get_child(tile.get_parent().get_index() - 1))


func _look_at(id: String) -> void:
	if id != _just_made:
		_just_made = ""
	# What was looked at until now is no longer new.
	if _page == CRAFT and _chosen.get(CRAFT, "") != id:
		_mark_seen(_chosen.get(CRAFT, ""))
	_chosen[_page] = id
	_show_details()


func _mark_seen(id: String) -> void:
	unseen.erase(id)
	var at := _items().find(id)
	if at >= 0 and at < _tiles.size() and _tiles[at].has_node("New"):
		_tiles[at].get_node("New").queue_free()


func _title_of(id: String) -> String:
	return RawMaterial.find(id).title.capitalize() if _page == MATERIALS else PieceKind.find(id).label()


func _count_of(id: String) -> int:
	var market := Session.garden.market
	if _page != CRAFT or not PieceKind.find(id).has_choice():
		return (market.materials if _page == MATERIALS else market.crafted).get(id, 0)
	# Every flower counts on the tile of the plain vase.
	var count := 0
	for made: String in market.crafted:
		if PieceKind.find(made).base == id:
			count += market.crafted[made]
	return count


## How many there are of exactly what is shown, so of a vase with the chosen flower.
func _ready_count(id: String) -> int:
	if _page == CRAFT and _to_craft(id) != id:
		return Session.garden.market.crafted.get(_to_craft(id), 0)
	return _count_of(id)


func _can_craft(id: String) -> bool:
	return Session.garden.market.can_craft(PieceKind.find(_to_craft(id)))


func _show_details() -> void:
	_describe(_chosen[_page])
	_mark_tiles()


func _describe(id: String) -> void:
	for part: Control in [_picture, _name, _kind, _facts]:
		part.visible = id != ""
	_needs.visible = _page == CRAFT
	# Hiding it even for a moment would take the focus off its arrows.
	_flower_row.visible = _page == CRAFT and id != "" and _to_craft(id) != id
	_act.disabled = false
	_place.visible = _page == CRAFT and _ready_count(id) > 0 and Session.may_build(Session.own_id())
	if id == "":
		_act.text = "Go to Craft"
		return
	_picture.texture = ToolIcons.item(_to_craft(id) if _page == CRAFT else id, PICTURE)
	_name.text = _title_of(id)
	var count := _ready_count(id)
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
	if material.is_from_hive:
		_facts.text = "%s\n\nPlace a beehive near flowers, and bottle the honey when it is ready." % material.note
		_act.text = "Comes with honey"
		_act.disabled = true
		return
	if material.garden not in ["", Place.here.id]:
		_facts.text = "%s\n\nFound only at %s. Bring the %s." % [material.note, Place.find(material.garden).title, Garden.TOOL_NAMES[material.tool]]
		_act.text = "Not in this garden"
		_act.disabled = true
		return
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
	var market := Session.garden.market
	var asked_for := ""
	if kind.has_choice() and _filling_of(kind.id) != "":
		kind = PieceKind.find(_to_craft(kind.id))
		var filling := Species.find(kind.filling)
		var words := filling.title if filling.id in PieceKind.HERBS else filling.plural
		_flower_name.text = words[0].to_upper() + words.substr(1)
		_flower_picture.texture = ToolIcons.plant(Species.find(kind.filling), NEED_ICON)
	for material_id in kind.craft:
		var have := market.count_to_craft(material_id)
		var need := kind.craft[material_id]
		var crop := Species.find(material_id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var icon := TextureRect.new()
		if RawMaterial.find(material_id):
			icon.texture = ToolIcons.item(material_id, NEED_ICON)
		elif crop:
			icon.texture = ToolIcons.plant(crop, NEED_ICON)
		else:
			icon.texture = CozyTheme.art(CozyTheme.Art.BASKET, NEED_ICON)
		row.add_child(icon)
		var line := Label.new()
		var title := "One herb, such as mint" if material_id == PieceKind.ANY_HERB else "Flowers of one kind"
		if RawMaterial.find(material_id):
			title = RawMaterial.find(material_id).title.capitalize()
		elif crop:
			title = crop.plural[0].to_upper() + crop.plural.substr(1)
			var wanted := market.wanted(material_id)
			if wanted and have >= need and have - need < wanted:
				var words := crop.count_text(wanted)
				asked_for = "%s asked for %s. This leaves you %d." % [_who_wants(material_id), words[0].to_lower() + words.substr(1), have - need]
		line.text = "%s   %d of %d" % [title, mini(have, need), need]
		line.add_theme_color_override("font_color", CozyTheme.LEAF if have >= need else CozyTheme.INK)
		row.add_child(line)
		_needs.add_child(row)
		var origin := RawMaterial.find(material_id).origin() if RawMaterial.find(material_id) else ""
		if have < need and origin != "":
			var way := CozyTheme.note(origin)
			way.add_theme_font_size_override("font_size", 16)
			_needs.add_child(way)
	if asked_for != "":
		_needs.add_child(CozyTheme.note(asked_for))
	_act.text = "Craft it"
	if not market.can_craft(kind):
		_act.disabled = true
		var lacks_crop := kind.craft.keys().any(func(item: String) -> bool: return not RawMaterial.find(item) and market.count_to_craft(item) < kind.craft[item])
		var lacks_wax := kind.craft.has("beeswax") and market.count_to_craft("beeswax") < kind.craft["beeswax"]
		_act.text = "Harvest more" if lacks_crop else "Bottle honey first" if lacks_wax else "Gather more"
	if not market.knows(kind):
		var teacher := Neighbor.find(kind.teacher)
		var done: int = market.favors.get(teacher.id, 0)
		_kind.text = "Not learned yet"
		_facts.text += "\n\n%s shows this to friends. Hand over what they ask for at their stall: %d of %d favors so far. The neighbors take turns asking." % [
			teacher.title, done, Neighbor.FRIEND_AFTER]
		_act.text = "Not learned yet"
	_ask_the_host("Only the host can craft")


## The neighbors who hope for this crop.
static func _who_wants(species_id: String) -> String:
	var names := PackedStringArray()
	for neighbor in Session.garden.market.requests:
		if Session.garden.market.requests[neighbor]["species"] == species_id:
			names.append(Neighbor.find(neighbor).title)
	return " and ".join(names)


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
			Session.craft(_to_craft(id))


## Page Up and Page Down go from one sort of decoration to the next.
func _unhandled_input(event: InputEvent) -> void:
	var step := int(event.is_action_pressed("ui_page_down")) - int(event.is_action_pressed("ui_page_up"))
	if step == 0 or not is_visible_in_tree() or _tiles.is_empty():
		return
	var firsts := _tiles.filter(func(tile: Control) -> bool: return tile.get_index() == 0)
	var grid := (_tiles[maxi(_items().find(_chosen[_page]), 0)] as Control).get_parent()
	var here := firsts.find(grid.get_child(0))
	(firsts[clampi(here + step, 0, firsts.size() - 1)] as Control).grab_focus()
	get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton:
		_by_mouse = event is InputEventMouseButton
