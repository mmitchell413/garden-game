class_name CraftPage
extends HBoxContainer
## The four shared stores and the recipes that draw from them. Each page remembers
## its own filters, scroll position and selection. Details always describe the exact variant.

signal tool_chosen(tool: Garden.Tool)
signal decoration_chosen(kind_id: String)
signal packet_chosen(packet: String)
signal link(page: String, id: String, query: String)
signal notice(words: String)

const SEEDS := "seeds"
const HARVEST := "harvest"
const MATERIALS := "materials"
const DECORATIONS := "decorations"
## A separate selection and filters for the builder, including purchasable plans.
const BUILD := "build"
const CRAFT := "craft"
const COLUMNS := 4
const TILE := Vector2(136.0, 122.0)
const GAP := 8.0
const SIDE_WIDTH := 300.0
const PICTURE := 100
const NEED_ICON := 34

## Recipes that turned up since this player last looked at them.
static var unseen: Array[String] = []
## How well everybody knew each companion when the garden last changed.
static var _bonds: Dictionary[String, int] = {}

var catalog := preload("res://src/ui/inventory_catalog.gd").new()
var details_scroll := ScrollContainer.new()
var _page := MATERIALS
var _ids: Array[String] = []
var _positions: Dictionary[String, int] = {}
var _makeable: Dictionary[String, bool] = {}
var _confirm := ""
var _risk := ""
var _target := ""
var _query := ""
var _destination := ""
var _more := CozyTheme.secondary(CozyTheme.button("", _follow))
var _story := CozyTheme.note()
var _lesson := ""
## Or the companion who has to be a closer friend first.
var _companion := ""
var _harvest_recipes := false
var _from_build := ""
var _last_marked: Button
var _pinned := false
var _restore_request := 0
## The item looked at on each page.
var _chosen: Dictionary[String, String] = {}
var _scroll := ScrollContainer.new()
## Each recipe shelf has a heading. Finished pieces and other stores use one grid.
var _list := VBoxContainer.new()
var _tiles: Array[Button] = []
var _empty := CozyTheme.note()
var _welcome := VBoxContainer.new()
var _drawing := TextureRect.new()
var _suggestion := CozyTheme.heading("", 32)
var _begin := CozyTheme.button("", _on_act)
var _side := VBoxContainer.new()
var _in_hand := PanelContainer.new()
var _held_art := TextureRect.new()
var _held_name := CozyTheme.heading("", 19)
var _held_count := CozyTheme.heading("", 18)
var _starter := ""
var _picture := TextureRect.new()
var _name := CozyTheme.heading("", 27)
var _kind := CozyTheme.note()
var _facts := Label.new()
var _about := VBoxContainer.new()
var _turns: Array[Button] = []
var _needs := VBoxContainer.new()
var _sources: Array[Button] = []
var _flower_row := HBoxContainer.new()
var _flower_name := Label.new()
var _flower_picture := TextureRect.new()
## Recipe with a choice -> the flower or herb chosen for it.
var _filling: Dictionary[String, String] = {}
var _act := CozyTheme.button("", _on_act)
## Next to Craft, for whatever is already made.
var _place := CozyTheme.button("Place it", _on_place)
## A click only looks at an item, while Enter or a controller also goes on to its button.
var _by_mouse := false
## The piece crafted last, until another is looked at.
var _just_made := ""


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 24)
	add_child(catalog)
	catalog.custom_minimum_size.x = COLUMNS * (TILE.x + GAP) + 16.0
	catalog.add_theme_constant_override("separation", 8)
	catalog.changed.connect(_filter_changed)
	catalog.submitted.connect(_focus_chosen)
	_welcome.alignment = BoxContainer.ALIGNMENT_CENTER
	_welcome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_welcome.add_theme_constant_override("separation", 14)
	add_child(_welcome)
	_drawing.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_welcome.add_child(_drawing)
	_suggestion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_welcome.add_child(_suggestion)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_welcome.add_child(_empty)
	_begin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_welcome.add_child(_begin)
	_list.add_theme_constant_override("separation", int(GAP))
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	catalog.add_child(_scroll)

	var side := _side
	side.custom_minimum_size.x = SIDE_WIDTH
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 6)
	add_child(side)
	_make_packet_label()
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_picture.custom_minimum_size.y = PICTURE
	side.add_child(_picture)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_name)
	_kind.add_theme_font_size_override("font_size", 18)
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
	_story.add_theme_font_size_override("font_size", 17)
	_about.add_child(_story)
	# Long lists scroll at the largest text, and the buttons below stay in view.
	details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	details_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details_scroll.follow_focus = true
	# Room for the outline of the arrows, which the scroll area would cut off.
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 4)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(_about)
	details_scroll.add_child(margin)
	side.add_child(details_scroll)
	_more.add_theme_font_size_override("font_size", 17)
	side.add_child(_more)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	for button: Button in [_act, _place]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 18)
		buttons.add_child(button)
	side.add_child(buttons)
	_act.focus_exited.connect(func() -> void:
		if _confirm != "":
			_confirm = ""
			_act.text = "Use requested?")
	Session.permissions_changed.connect(func() -> void:
		if is_visible_in_tree():
			refresh())


## Keep the equipped packet in view even when a filter hides its tile.
func _make_packet_label() -> void:
	_in_hand.add_theme_stylebox_override("panel", CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 9, Color("f5e9d7")))
	_side.add_child(_in_hand)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_in_hand.add_child(row)
	var title := CozyTheme.heading("In hand", 18)
	title.add_theme_color_override("font_color", CozyTheme.LEAF)
	_held_name.add_theme_font_size_override("font_size", 17)
	_held_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_held_art.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	for part: Control in [title, _held_art, _held_name, _held_count]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(part)


func _refresh_packet_label() -> void:
	var seeds := _page == SEEDS
	for label: Label in [_name, _kind, _facts]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if seeds else HORIZONTAL_ALIGNMENT_LEFT
	_act.icon = ToolIcons.tool(Garden.Tool.TROWEL, 27) if seeds else null
	_act.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if seeds else TextServer.AUTOWRAP_OFF
	_in_hand.visible = seeds and catalog.packet != ""
	if _in_hand.visible:
		var left := _count_of(catalog.packet)
		_held_art.texture = catalog.picture(catalog.packet, 35)
		_held_name.text = catalog.title(catalog.packet)
		# Center short names as a group. Let longer names borrow all the space between the art and count.
		_held_name.autowrap_mode = TextServer.AUTOWRAP_OFF
		if _held_name.get_combined_minimum_size().x > 100.0:
			_held_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_held_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		else:
			_held_name.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_held_count.text = "%d left" % left if left else "Empty"
		_held_count.add_theme_color_override("font_color", CozyTheme.LEAF if left > 1 else CozyTheme.CLAY)


## Marks these recipes as new until they are looked at.
static func announce(recipes: Array[String]) -> void:
	for id in recipes:
		if not id in unseen:
			unseen.append(id)


## Marks what a closer friendship has just opened.
static func watch_friends() -> void:
	var market := Session.garden.market
	for kind in PieceKind.all():
		if kind.friend != "" and _bonds.get(kind.friend, Market.BEST) < kind.friend_step and market.knows(kind):
			announce([kind.id] as Array[String])
	for id: String in Market.COMPANIONS:
		_bonds[id] = market.bond(id)


func reset() -> void:
	_bonds.clear()
	watch_friends()
	catalog.reset()
	_chosen.clear()
	unseen.clear()
	_positions.clear()
	_filling.clear()
	_from_build = ""
	_just_made = ""
	_ids.clear()
	_starter = ""


func target(page: String, id: String, query := "", choice := "All") -> void:
	catalog.clear_page(page, query, choice)
	_pinned = true
	if page == CRAFT and query != "":
		catalog.ingredient = id
		id = ""
	elif page == CRAFT and id != "":
		var kind := PieceKind.find(id)
		if kind.filling != "":
			_from_build = id
			_filling[kind.base] = kind.filling
		id = kind.base
	_chosen[page] = id
	_positions.erase(page)


func show_page(page: String) -> void:
	if page != _page or not _pinned:
		_positions[_page] = _scroll.scroll_vertical
	if page != _page or _pinned:
		details_scroll.scroll_vertical = 0
		_page = page
		_just_made = ""
	_confirm = ""
	catalog.show_page(page, unseen)
	refresh(false)
	# Surface new discoveries on an unfiltered first visit, without taking over
	# an explicit link or losing a recipe the player is in the middle of making.
	if page == CRAFT and not catalog.filtered() and not _pinned:
		for id in _ids:
			if id in unseen:
				_chosen[page] = id
				_show_details()
				unseen.erase(id)
				break
	_pinned = false
	_restore(_positions.get(page, 0))


func _restore(offset: int) -> void:
	_restore_request += 1
	var request := _restore_request
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_visible_in_tree() or request != _restore_request:
		return
	_scroll.scroll_vertical = offset
	_reveal()


func _reveal() -> void:
	var at := _ids.find(_chosen[_page])
	if at >= 0:
		_scroll.ensure_control_visible(_tiles[at])


func _filter_changed() -> void:
	_just_made = ""
	refresh(false)
	_restore(0)


## How many materials or decorations there are, for the list of pages.
static func total(tally: Dictionary[String, int]) -> int:
	var sum := 0
	for id in tally:
		sum += tally[id]
	return sum


## The flowers or herbs in the basket that can fill this, with those that nobody has asked for
## first, and then those in one already made.
static func fillings(kind: PieceKind) -> Array[String]:
	var market := Session.garden.market
	var found: Array[String] = []
	if not kind or not kind.has_choice():
		return found
	for species_id: String in market.stores:
		if market.count_of(species_id) > 0 and kind.takes(Species.find(species_id)):
			found.append(species_id)
	found.sort_custom(func(a: String, b: String) -> bool:
		return market.spare(a) > market.spare(b) if market.spare(a) != market.spare(b) else a < b)
	for made: String in market.crafted:
		var variant := PieceKind.find(made)
		if variant.base == kind.id and variant.filling != "" and not variant.filling in found:
			found.append(variant.filling)
	return found


## Keeps what was chosen for each, as long as there is some of it.
func _choices_for(id: String) -> Array[String]:
	var choices := fillings(PieceKind.find(id))
	if _from_build.begins_with(id + "/"):
		var wanted := PieceKind.find(_from_build).filling
		if wanted not in choices:
			choices.append(wanted)
	return choices


func _filling_of(id: String) -> String:
	var choices := _choices_for(id)
	if not _filling.get(id, "") in choices:
		_filling[id] = "" if choices.is_empty() else choices[0]
		# A few spare flowers may be too few for this particular recipe.
		for choice in choices:
			if Session.garden.market.can_craft(PieceKind.find(id + "/" + choice)):
				_filling[id] = choice
				break
	return _filling[id]


func _step_filling(step: int) -> void:
	var id := _chosen[_page]
	var all := _choices_for(id)
	if all.is_empty():
		return
	all.sort()
	_confirm = ""
	_filling[id] = all[posmod(all.find(_filling_of(id)) + step, all.size())]
	_just_made = ""
	_show_details()


## What the button makes: a recipe with any flower or herb needs one chosen first.
func _to_craft(id: String) -> String:
	return "%s/%s" % [id, _filling_of(id)] if PieceKind.find(id).has_choice() and _filling_of(id) != "" else id


func refresh(live := true) -> void:
	var focused := get_viewport().gui_get_focus_owner()
	var was_in_grid := focused != null and _list.is_ancestor_of(focused)
	var acting := focused in [_act, _place, _more] or focused in _turns
	var source := _sources.find(focused) if focused is Button else -1
	var previous: String = _chosen.get(_page, "")
	var at := _ids.find(previous)
	var old_offset := _scroll.scroll_vertical
	var stock := catalog.stock()
	_last_marked = null
	catalog.update_shelves(stock)
	_confirm = ""
	_makeable.clear()
	_ids.clear()
	for id in stock:
		if _page == CRAFT:
			_makeable[id] = _can_make_any(id)
		if catalog.matches(id, _makeable.get(id, false)):
			_ids.append(id)
	# After making the last affordable one, keep Place it available beside the result.
	if live and previous == _just_made and previous in stock and previous not in _ids and _ready_count(previous) > 0:
		_ids.insert(clampi(at, 0, _ids.size()), previous)
	if _page == CRAFT and _pinned and Species.find(catalog.ingredient):
		for id in _ids:
			if PieceKind.find(id).takes(Species.find(catalog.ingredient)):
				_filling[id] = catalog.ingredient
	if _page == CRAFT and previous == "" and not _pinned and not catalog.filtered() and not _ids.is_empty():
		_starter = _first_project()
		previous = _starter
		_chosen[CRAFT] = previous
	if previous not in _ids:
		_chosen[_page] = "" if _ids.is_empty() else _ids[clampi(at, 0, _ids.size() - 1)]
		details_scroll.scroll_vertical = 0
		if live and at >= 0:
			notice.emit("%s is no longer available here." % catalog.title(previous))
	elif live and _page == CRAFT and PieceKind.find(previous).has_choice():
		var old: String = _filling.get(previous, "")
		if old != "" and old != _filling_of(previous):
			notice.emit("The last %s was used. Check the new filling." % Species.find(old).item)
	MenuParts.clear(_list)
	_tiles.clear()
	if _page == CRAFT:
		for shelf in PieceKind.SHELVES:
			var group := _ids.filter(func(id: String) -> bool: return PieceKind.find(id).shelf == shelf)
			if group:
				_list.add_child(CozyTheme.heading(PieceKind.SHELVES[shelf], 21))
				_add_grid(group)
	elif _ids:
		_add_grid(_ids)
	_scroll.visible = not _ids.is_empty()
	_welcome.visible = _ids.is_empty()
	catalog.visible = not stock.is_empty()
	_side.visible = not _ids.is_empty()
	_refresh_packet_label()
	_summary(stock)
	_show_details()
	if source >= 0 and not _sources.is_empty() and previous == _chosen[_page]:
		_sources[mini(source, _sources.size() - 1)].grab_focus()
	elif was_in_grid or source >= 0 or (acting and previous != _chosen[_page]):
		_focus_chosen()
	elif acting and focused.is_visible_in_tree() and not focused.disabled:
		focused.grab_focus()
	elif acting:
		if _place.visible and not _place.disabled:
			_place.grab_focus()
		else:
			_focus_chosen()
	if live:
		_restore(old_offset)


func _summary(stock: Array[String]) -> void:
	var count := 0
	if _page != CRAFT:
		for id in stock:
			count += _count_of(id)
	var noun := "seed" if _page == SEEDS else "decoration"
	var summary := "%d %s · %d %s" % [count, noun if count == 1 else noun + "s", stock.size(), "kind" if stock.size() == 1 else "kinds"]
	match _page:
		BUILD:
			summary = "%d of %d kinds · Choose a piece to preview" % [_ids.size(), stock.size()]
		HARVEST:
			summary = GardenWords.stores_text(Session.garden)
		MATERIALS:
			summary = "%d gathered · %d kinds" % [count, stock.size()]
		CRAFT:
			summary = "%d recipes · %d ready to make" % [stock.size(), _makeable.values().count(true)]
	if _page != BUILD and catalog.filtered():
		summary = "%d shown · " % _ids.size() + summary
	catalog.summary.text = ("Shared · " if _page not in [CRAFT, BUILD] else "") + summary
	if not _welcome.visible:
		return
	if not stock.is_empty():
		_suggestion.text = "No matches here"
		_empty.text = "Try another search or see everything on this page."
		_begin.text = "Clear filters"
		_drawing.texture = CozyTheme.art(CozyTheme.Art.ROBIN, 86)
	elif _page == SEEDS:
		_suggestion.text = "A little room in the seed box"
		_empty.text = "Visit Pip at the market for fresh packets."
		_begin.text = "Find Pip"
		_drawing.texture = ToolIcons.plant(Species.find("calendula"), 106)
	elif _page == HARVEST:
		_suggestion.text = "A basket for your first picking" if Session.garden.market.harvested.is_empty() else "Room for another picking"
		_empty.text = "Pick a ripe crop or bottle some honey and it’ll be here."
		_begin.text = "See our seeds" if Session.mode != Session.Mode.SOLO else "See my seeds"
		_drawing.texture = CozyTheme.art(CozyTheme.Art.BASKET, 112)
	else:
		_suggestion.text = "A spot for something handmade"
		_empty.text = "Craft a decoration and it’ll wait here until you find a place for it."
		_begin.text = "Go to Craft"
		_drawing.texture = ToolIcons.item("flower_vase", 112)


## Prefer something ready now, then the simplest local recipe with a Find link.
func _first_project() -> String:
	var best := _ids[0]
	var fewest := INF
	for id in _ids:
		if _makeable[id]:
			return id
		var kind := PieceKind.find(id)
		if not Session.garden.market.knows(kind) or kind.has_choice():
			continue
		var missing := 0
		for ingredient in kind.craft:
			var raw := RawMaterial.find(ingredient)
			if not raw or raw.garden not in ["", Place.here.id]:
				missing += 1000
			missing += maxi(0, kind.craft[ingredient] - Session.garden.market.count_to_craft(ingredient))
		if missing < fewest:
			fewest = missing
			best = id
	return best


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
	var chosen := _ids.find(_chosen[_page])
	if _welcome.visible:
		_begin.grab_focus()
	elif chosen >= 0:
		_tiles[chosen].grab_focus()
	elif _act.visible and not _act.disabled:
		_act.grab_focus()
	else:
		catalog.filters.get_child(0).grab_focus()


func _make_tile(id: String) -> Button:
	var count := _count_of(id)
	var tile := CozyTheme.secondary(CozyTheme.button(catalog.title(id), _pick.bind(id)))
	tile.custom_minimum_size = TILE
	tile.icon = catalog.picture(id, 54)
	var tag := catalog.tag(id, _makeable.get(id, false))
	if tag != "":
		# Only the location fits under a decoration. Keep the full tag in the details and accessible name.
		var status := CozyTheme.heading(tag.get_slice(" · ", 0) if _page in [DECORATIONS, BUILD] else tag, 15)
		status.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status.add_theme_color_override("font_color", CozyTheme.LEAF if not tag.begins_with("Ask ") else CozyTheme.FADED_INK)
		status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		status.grow_vertical = Control.GROW_DIRECTION_BEGIN
		status.offset_bottom = -11
		if _page == SEEDS and id == catalog.packet:
			status.add_theme_stylebox_override("normal", CozyTheme.painted(CozyTheme.Art.GREEN, 3))
			status.add_theme_color_override("font_color", CozyTheme.PAPER)
			status.offset_left = 8
			status.offset_right = -8
			status.offset_bottom = -7
		elif _page == SEEDS and not catalog.advice(id).ready:
			status.add_theme_color_override("font_color", CozyTheme.CLAY)
		tile.add_child(status)
		tile.set_meta("tag", tag)
	_set_paper(tile, false)
	tile.add_theme_color_override("font_pressed_color", CozyTheme.INK)
	tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	tile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tile.add_theme_font_size_override("font_size", 16 if _page == SEEDS and tile.text.length() > 18 else 17)
	tile.add_theme_constant_override("line_spacing", -4)
	tile.accessibility_name = "%s, %d %s" % [catalog.title(id), count, tag]
	if _page == SEEDS:
		tile.accessibility_name = "%s, %d %s" % [catalog.title(id), count, GardenWords.packet_unit(id, count)]
		if id == catalog.packet:
			tile.accessibility_name += ", in hand"
		if catalog.advice(id).tag != "":
			tile.accessibility_name += ", " + catalog.advice(id).tag
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_corner_radius_all(13)
	focus.set_border_width_all(3)
	focus.border_color = CozyTheme.INK
	# Drawn inside the tile, because the list would cut off a wider outline.
	tile.add_theme_stylebox_override("focus", focus)
	if count == 0 and _page != BUILD and not _makeable.get(id, false):
		for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			tile.add_theme_color_override(state, Color(1.0, 1.0, 1.0, 0.5))
	if _page == BUILD and count == 0:
		var kind := PieceKind.find(id)
		var price := CozyTheme.heading(str(kind.cost) if kind.cost else "Gift", 16)
		var badge := HBoxContainer.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		badge.position += Vector2(-9, 7)
		badge.add_theme_constant_override("separation", 1)
		if kind.cost:
			var coin := TextureRect.new()
			coin.texture = ToolIcons.coin(16)
			coin.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.add_child(coin)
		price.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(price)
		tile.add_child(badge)
		tile.accessibility_name = "%s, %s, %s" % [kind.label(), kind.cost_text(), tag]
	elif (count > 0 and not (_page == CRAFT and PieceKind.find(id).is_paint())) or _page == MATERIALS:
		var corner := Label.new()
		corner.text = str(count)
		corner.add_theme_font_override("font", CozyTheme.strong_font())
		corner.add_theme_font_size_override("font_size", 20)
		corner.add_theme_color_override("font_color", CozyTheme.LEAF if count else CozyTheme.FADED_INK)
		corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		corner.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		corner.offset_left = -70
		corner.offset_right = -14
		corner.offset_top = 9
		tile.add_child(corner)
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


func in_details() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	return visible and _side.visible and focus != null and _side.is_ancestor_of(focus)


func step_back() -> bool:
	if not in_details():
		return false
	if confirming():
		_confirm = ""
		_act.text = "Use requested?"
	else:
		_focus_chosen()
	return true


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
	if _place.visible and not _place.disabled:
		return _place
	if _more.visible:
		return _more
	return _sources[0] if _sources else null


func _set_paper(tile: Button, selected: bool) -> void:
	var paper := CozyTheme.painted(CozyTheme.Art.STITCH, 12) if selected else CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 12, Color("f1e1cb"))
	# Hovering a preview must not cover its stitched border.
	var hover := paper if selected else CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 12)
	if tile.has_meta("tag"):
		paper.content_margin_bottom = 31
		hover.content_margin_bottom = 31
	tile.add_theme_stylebox_override("normal", paper)
	tile.add_theme_stylebox_override("hover", hover)
	tile.add_theme_stylebox_override("pressed", hover)


## Marks the item whose details are shown, and leads from the end of each row to its button.
func _mark_tiles() -> void:
	var tiles := _tiles
	var chosen := _ids.find(_chosen[_page])
	var next := _next_button()
	for i in tiles.size():
		var tile := tiles[i] as Button
		if i == chosen and tile != _last_marked:
			if _last_marked:
				_set_paper(_last_marked, false)
			_set_paper(tile, true)
			_last_marked = tile
		var place := tile.get_index()
		if place % COLUMNS == COLUMNS - 1 or place == tile.get_parent().get_child_count() - 1:
			tile.focus_neighbor_right = tile.get_path_to(next if next else tile)
	for button: Button in [_act, _place, _more] + _turns:
		for side: String in ["left", "right", "top", "bottom"]:
			button.set("focus_neighbor_" + side, NodePath())
	if chosen < 0:
		return
	var tile := tiles[chosen]
	if next:
		next.focus_neighbor_left = next.get_path_to(tile)
	if _more.visible:
		_more.focus_neighbor_left = _more.get_path_to(tile)
		if next != _more and next:
			_more.focus_neighbor_bottom = _more.get_path_to(next)
			next.focus_neighbor_top = next.get_path_to(_more)
	for button in _sources:
		button.focus_neighbor_left = button.get_path_to(tile)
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
	if id != _chosen.get(_page, ""):
		_confirm = ""
		details_scroll.scroll_vertical = 0
	if id != _just_made:
		_just_made = ""
	# What was looked at until now is no longer new.
	if _page == CRAFT and _chosen.get(CRAFT, "") != id:
		_mark_seen(_chosen.get(CRAFT, ""))
	_chosen[_page] = id
	_show_details()


func _mark_seen(id: String) -> void:
	unseen.erase(id)
	var at := _ids.find(id)
	if at >= 0 and at < _tiles.size() and _tiles[at].has_node("New"):
		_tiles[at].get_node("New").queue_free()


func _count_of(id: String) -> int:
	var market := Session.garden.market
	if _page == CRAFT and PieceKind.find(id).is_paint():
		return int(id in market.paints)
	if _page == SEEDS:
		return market.seeds.get(id, 0)
	if _page == HARVEST:
		return market.jars.get(id.trim_prefix(HarvestPage.JAR), 0) if id.begins_with(HarvestPage.JAR) else market.count_of(id)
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


func _can_make_any(id: String) -> bool:
	var kind := PieceKind.find(id)
	var market := Session.garden.market
	if kind.has_choice():
		for crop in fillings(kind):
			if market.can_craft(PieceKind.find(id + "/" + crop)):
				return true
		return false
	return market.can_craft(kind)


func _show_details() -> void:
	_describe(_chosen[_page])
	_mark_tiles()


func _describe(id: String) -> void:
	for part: Control in [_picture, _name, _kind, _facts]:
		part.visible = id != ""
	_sources.clear()
	_needs.visible = _page == CRAFT and id != ""
	_flower_row.visible = _page == CRAFT and id != "" and _to_craft(id) != id
	_act.disabled = false
	_act.show()
	_more.hide()
	_story.hide()
	_risk = ""
	_lesson = ""
	_companion = ""
	_place.visible = id != "" and _page == CRAFT and _ready_count(id) > 0
	if id == "":
		_act.text = _begin.text
		return
	_picture.texture = catalog.picture(_to_craft(id) if _page == CRAFT else id, PICTURE)
	_name.text = catalog.title(id)
	var count := _ready_count(id)
	match _page:
		SEEDS:
			_show_packet(id, count)
		HARVEST:
			_show_harvest(id, count)
		MATERIALS:
			_show_material(RawMaterial.find(id), count)
			_offer_recipes(id)
		DECORATIONS, BUILD:
			var piece := PieceKind.find(id)
			var problem := catalog.placement_problem(piece)
			_kind.text = "%d owned · %s" % [count, catalog.location(piece)]
			_facts.text = piece.note
			_act.disabled = problem != ""
			_act.text = problem if problem != "" else "Place it"
			if _page == BUILD:
				if not count:
					_kind.text = "%s · %s" % [piece.cost_text(), catalog.location(piece)]
				elif piece.cost:
					_kind.text += " · Then " + piece.cost_text()
				_act.text = problem if problem != "" else "Preview in Build"
			if not piece.craft.is_empty():
				_offer("Make another" if count else "See recipe", CRAFT, id)
		CRAFT:
			_show_recipe(PieceKind.find(id), count)
			var problem := catalog.placement_problem(PieceKind.find(_to_craft(id)))
			_place.disabled = problem != ""
			if _place.visible and problem != "":
				_kind.text = problem + ("" if PieceKind.find(id).is_paint() else " · %d owned" % count)


func _show_packet(id: String, count: int) -> void:
	var species := Species.packet(id)
	var advice := catalog.advice(id)
	_kind.text = "%d %s   ·   %s apart" % [count, GardenWords.packet_unit(id, count), species.spacing_text()]
	_facts.text = advice.note
	if not advice.ready:
		_facts.text = advice.tag + "\n" + _facts.text
	elif advice.tag == "":
		_facts.text += "\n" + GardenWords.planting_time(species) + "."
	var cross := Cross.in_packet(id)
	if cross:
		_facts.text += "\nFrom %s. Grow one to discover it." % cross.title
	elif Variety.in_packet(id):
		_facts.text = species.label() + "\n" + _facts.text
	_act.text = ("Use " if id == catalog.packet else "Take ") + GardenWords.packet_title(id, count)
	_offer("Growing guide", "plants", id)


func _offer(words: String, page: String, id := "", query := "") -> void:
	_more.text = words
	_more.show()
	_destination = page
	_target = id
	_query = query


func _follow() -> void:
	link.emit(_destination, _target, _query)


func _offer_recipes(id: String) -> void:
	for kind in PieceKind.all() + PieceKind.paints():
		if catalog.uses(kind, id) and Session.garden.market.is_discovered(kind):
			var raw := RawMaterial.find(id)
			var query := raw.title if raw else Species.find(id).title
			_offer("See recipes", CRAFT, id, query)
			return


func _show_harvest(id: String, count: int) -> void:
	var market := Session.garden.market
	_harvest_recipes = false
	if id.begins_with(HarvestPage.JAR):
		var honey: Dictionary = Market.HONEY[id.trim_prefix(HarvestPage.JAR)]
		_kind.text = "%d %s · %d coins a jar" % [count, "jar" if count == 1 else "jars", honey.price]
		_facts.text = "Sell separately at Bramble’s stall. Selling spare crops keeps your honey."
		_act.text = "See Bramble"
		return
	var crop := Species.find(id)
	_kind.text = "%s · %s" % [crop.count_text(count), GardenWords.quality_word(market.quality_of(id))]
	_facts.text = HarvestPage.spare_text(id, market)
	_offer_recipes(id)
	var requests := HarvestPage.requests_for(id, market)
	if requests:
		_facts.text = HarvestPage.wishes(id, market) + "\n" + _facts.text + "\nHand over at the neighbor’s stall."
		_act.text = "See " + Neighbor.find(requests[0]).title
	elif _more.visible:
		_harvest_recipes = true
		_act.text = "See recipes"
		_offer("See Bramble", "neighbors", "bramble")
	else:
		_act.text = "See Bramble"
	var picnic := HarvestPage.picnic_uses(id)
	if picnic != "":
		_facts.text += "\n\n" + picnic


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
	_kind.text = "%s · %d owned" % [catalog.location(kind), count]
	if kind.is_paint():
		_kind.text = catalog.location(kind) + (" · Never runs out" if count else " · Brew it once")
	if kind.id == _starter and count == 0:
		_kind.text = "Try this first · " + _kind.text
	if _just_made == kind.id and count > 0:
		_kind.text = "Made! " + _kind.text
	_facts.text = ""
	_facts.hide()
	_story.text = kind.note
	_story.show()
	if not kind.is_craft_only():
		_story.text += "\nAlso sold for %s in Build." % kind.cost_text()
	MenuParts.clear(_needs)
	var market := Session.garden.market
	var asked_for := ""
	var missing := ""
	if kind.has_choice() and _filling_of(kind.id) != "":
		kind = PieceKind.find(_to_craft(kind.id))
		var filling := Species.find(kind.filling)
		var words := filling.title if filling.id in PieceKind.HERBS or kind.craft[filling.id] == 1 else filling.plural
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
		if material_id == PieceKind.ANY_FLOWER and need == 1:
			title = "One flower"
		if RawMaterial.find(material_id):
			title = RawMaterial.find(material_id).title.capitalize()
		elif crop:
			var ingredient := crop.title if need == 1 else crop.plural
			title = ingredient[0].to_upper() + ingredient.substr(1)
			var wanted := market.wanted(material_id)
			if wanted and have >= need and have - need < wanted:
				asked_for = "%s %s. Use %d, leave %d." % [HarvestPage.wishes(material_id, market), crop.item if wanted == 1 else crop.plural, need, have - need]
		if have < need and (missing == "" or not RawMaterial.find(missing)):
			missing = material_id
		line.text = "%s × %d   ·   Have %d" % [title, need, have]
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_size_override("font_size", 18)
		line.add_theme_color_override("font_color", CozyTheme.LEAF if have >= need else CozyTheme.INK)
		row.add_child(line)
		if have < need:
			var raw := RawMaterial.find(material_id)
			var destination := MATERIALS if raw else "plants"
			var target_id := material_id if raw or crop else ""
			var source := CozyTheme.secondary(CozyTheme.button("Find" if raw else "Guide", link.emit.bind(destination, target_id, "")))
			source.accessibility_name = "Find " + title
			source.add_theme_font_size_override("font_size", 16)
			_sources.append(source)
			row.add_child(source)
		_needs.add_child(row)
		var origin := RawMaterial.find(material_id).origin() if RawMaterial.find(material_id) else ""
		if have < need and origin != "":
			var way := CozyTheme.note(origin)
			way.add_theme_font_size_override("font_size", 16)
			_needs.add_child(way)
	if asked_for != "":
		_risk = asked_for
		_facts.text = asked_for
		_facts.show()
	_act.text = "Craft another" if count else "Craft it"
	_place.text = "Place it"
	if kind.is_paint():
		_act.text = "Brew it"
		_act.visible = count == 0
		_place.text = "Paint with it"
		_needs.visible = count == 0
		if count:
			return
	if not market.knows(kind) and kind.friend != "":
		_companion = kind.friend
		_kind.text = "Opens at friendship step %d with %s · now %d" % [kind.friend_step, Market.COMPANIONS[kind.friend], market.bond(kind.friend)]
		_facts.text = catalog.location(kind)
		_facts.show()
		_act.text = "See " + Market.COMPANIONS[kind.friend]
		return
	if not market.knows(kind):
		_lesson = kind.teacher
		var teacher := Neighbor.find(kind.teacher)
		var done: int = market.friendship(teacher.id)
		_kind.text = "%s teaches this · %d of %d shared moments" % [teacher.title, done, Neighbor.FRIEND_AFTER]
		_facts.text = catalog.location(kind)
		_facts.show()
		_act.text = "See " + teacher.title
		return
	if not market.can_craft(kind):
		_act.disabled = true
		if RawMaterial.find(missing):
			_act.text = "Bottle honey first" if missing == "beeswax" else "Gather more"
		else:
			_act.text = "Harvest more"
	elif _risk != "":
		_act.text = "Use anyway" if _confirm == _risk else "Use requested?"
	if not Session.may_build(Session.own_id()):
		_act.disabled = true
		_act.text = "Host only"


func confirming() -> bool:
	return _confirm != ""


func _on_place() -> void:
	var id := _chosen[_page]
	if _page == CRAFT:
		id = _to_craft(id)
	var kind := PieceKind.find(id)
	var plan := _page == BUILD and not kind.is_craft_only() and Session.garden.market.has_plan(id)
	if (plan or Session.garden.market.crafted.get(id, 0) > 0 or id in Session.garden.market.paints) and catalog.placement_problem(kind) == "":
		decoration_chosen.emit(id)


func _on_act() -> void:
	if _act.disabled and not _welcome.visible:
		return
	var id := _chosen[_page]
	if id == "":
		if catalog.visible:
			target(_page, "")
			show_page(_page)
			_focus_chosen()
		elif _page == DECORATIONS:
			link.emit(CRAFT, "", "")
		elif _page == HARVEST:
			link.emit(SEEDS, "", "")
		else:
			link.emit("neighbors", "pip", "")
		return
	match _page:
		SEEDS:
			if _count_of(id) == 0:
				refresh()
				return
			packet_chosen.emit(id)
		HARVEST:
			var requests := HarvestPage.requests_for(id, Session.garden.market)
			if requests:
				link.emit("neighbors", requests[0], "")
			elif _harvest_recipes:
				_offer_recipes(id)
				_follow()
			else:
				link.emit("neighbors", "bramble", "")
		MATERIALS:
			tool_chosen.emit(RawMaterial.find(id).tool)
		DECORATIONS, BUILD:
			_on_place()
		CRAFT:
			if _lesson != "":
				link.emit("neighbors", _lesson, "")
				return
			if _companion != "":
				link.emit("companions", _companion, "")
				return
			if _risk != "" and _confirm != _risk:
				_confirm = _risk
				_act.text = "Use anyway"
				details_scroll.scroll_vertical = 0
				return
			_confirm = ""
			_just_made = id
			Sounds.play("knock", -4.0)
			Session.craft(_to_craft(id), _risk != "")


## Page Up and Page Down go from one sort of decoration to the next.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.shift_pressed:
		return
	var step := int(event.is_action_pressed("ui_page_down")) - int(event.is_action_pressed("ui_page_up"))
	if step == 0 or _page != CRAFT or not is_visible_in_tree() or _tiles.is_empty():
		return
	var firsts := _tiles.filter(func(tile: Control) -> bool: return tile.get_index() == 0)
	var grid := _tiles[maxi(_ids.find(_chosen[_page]), 0)].get_parent()
	var here := firsts.find(grid.get_child(0))
	var next: Control = firsts[clampi(here + step, 0, firsts.size() - 1)]
	next.grab_focus()
	# Its heading goes to the top, so that all of the sort can be seen.
	var heading := next.get_parent().get_parent().get_child(maxi(next.get_parent().get_index() - 1, 0)) as Control
	_scroll.scroll_vertical += roundi(heading.global_position.y - _scroll.global_position.y)
	get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton:
		_by_mouse = event is InputEventMouseButton
