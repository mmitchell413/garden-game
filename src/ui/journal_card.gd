class_name JournalCard
extends PanelContainer
## Every plant in the game: what is in the seed box, what has been grown and how each one
## likes to live. Choosing a packet here puts it in hand with the trowel.

signal closed
signal chosen(species: Species)

const PAGES: Array[String] = ["Seed box", "Plant now", "Common", "Rare", "Exotic"]
const COLUMNS := 5
const TILE := Vector2(126.0, 104.0)
const LIST_HEIGHT := 486.0
const PREVIEW := Vector2i(348, 188)
## Room for the longest entry, so the card keeps its size from page to page.
const FACTS_HEIGHT := 150.0
const PREVIEW_DEPTH := -500.0
const RECORD_HEIGHT := 48.0
const TURN_SPEED := 0.5

var _page := 0
var _species: Species
var _tabs: Array[Button] = []
var _count := CozyTheme.note()
var _grid := GridContainer.new()
var _scroll := ScrollContainer.new()
var _search := LineEdit.new()
var _illustration := TextureRect.new()
var _empty := CozyTheme.note()
var _preview: Control
var _browse := CozyTheme.button("Browse common plants", _turn_to.bind(2))
var _name := CozyTheme.heading("", 28)
var _kind := CozyTheme.note()
var _facts := Label.new()
var _record := CozyTheme.note()
var _plant := CozyTheme.button("", _on_plant)
var _viewport := SubViewport.new()
var _model := MeshInstance3D.new()
var _camera := Camera3D.new()


func _ready() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	column.add_child(top)
	var title := CozyTheme.heading("Garden journal", 30)
	title.custom_minimum_size.x = 240.0
	top.add_child(title)
	for i in PAGES.size():
		var tab := CozyTheme.tab(PAGES[i], _turn_to.bind(i))
		_tabs.append(tab)
		top.add_child(tab)
	_count.autowrap_mode = TextServer.AUTOWRAP_OFF
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(_count)

	var pages := HBoxContainer.new()
	pages.add_theme_constant_override("separation", 26)
	column.add_child(pages)
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.custom_minimum_size = Vector2(COLUMNS * (TILE.x + 8.0) + 14.0, LIST_HEIGHT - 60.0)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_illustration.texture = CozyTheme.art(CozyTheme.Art.ROBIN, 220)
	_illustration.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_illustration.custom_minimum_size.y = LIST_HEIGHT - 60.0
	list.add_child(_illustration)
	list.add_child(_grid)
	_scroll.add_child(list)
	var catalogue := VBoxContainer.new()
	pages.add_child(catalogue)
	_search.clear_button_enabled = true
	_search.accessibility_name = "Filter plants on this page"
	_search.text_changed.connect(func(_text: String) -> void:
		_scroll.scroll_vertical = 0
		_refresh_list(false))
	_search.text_submitted.connect(func(_text: String) -> void:
		if _grid.get_child_count():
			_grid.get_child(0).grab_focus())
	catalogue.add_child(_search)
	catalogue.add_child(_scroll)

	var side := VBoxContainer.new()
	side.custom_minimum_size.x = PREVIEW.x
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 6)
	pages.add_child(side)
	side.add_child(_empty)
	side.add_child(_browse)
	side.add_child(_name)
	side.add_child(_kind)
	_preview = _make_preview()
	_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	side.add_child(_preview)
	_facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_facts.add_theme_font_size_override("font_size", 18)
	_facts.custom_minimum_size.y = FACTS_HEIGHT
	side.add_child(_facts)
	_record.add_theme_font_size_override("font_size", 18)
	_record.custom_minimum_size.y = RECORD_HEIGHT
	side.add_child(_record)
	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(filler)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	_plant.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(_plant)
	buttons.add_child(CozyTheme.secondary(CozyTheme.button("Close", close)))
	side.add_child(buttons)
	visible = false
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if visible and patch.has("market"):
			var focused := get_viewport().gui_get_focus_owner()
			_refresh_list(focused != null and (_grid.is_ancestor_of(focused) or focused == _browse or focused == _plant)))


func open(species: Species) -> void:
	_species = species
	visible = true
	CozyTheme.reveal(self)
	Session.is_talking = true
	_turn_to(0)


func close() -> void:
	if not visible:
		return
	visible = false
	Session.is_talking = false
	closed.emit()


func _process(delta: float) -> void:
	if visible and _preview.visible and not Settings.less_motion:
		_model.rotate_y(TURN_SPEED * delta)


func _turn_to(page: int) -> void:
	_page = page
	_search.text = ""
	_search.placeholder_text = "Search %s" % PAGES[page].to_lower()
	_refresh_list(true)


func _refresh_list(move_focus: bool) -> void:
	var page := _page
	var query := _search.text.strip_edges()
	var market := Session.garden.market
	_count.text = "%d of %d kinds grown" % [market.kinds_grown(), Species.all().size()]
	for i in _tabs.size():
		_tabs[i].button_pressed = i == page
	for old in _grid.get_children():
		_grid.remove_child(old)
		old.queue_free()
	var shown: Array[Species] = []
	for species in Species.all():
		if _belongs(species, page) and (query.is_empty() or species.title.containsn(query)):
			shown.append(species)
	_empty.visible = shown.is_empty()
	_browse.visible = shown.is_empty() and query.is_empty()
	_illustration.visible = shown.is_empty()
	_grid.visible = not shown.is_empty()
	for detail: Control in [_name, _kind, _preview, _facts, _record, _plant]:
		detail.visible = not shown.is_empty()
	if not query.is_empty():
		_empty.text = "No matches on this page. Clear the search or try another tab."
	elif page == 0:
		_empty.text = "Your seed box is empty. Visit the seed stall at the market to stock up."
	else:
		_empty.text = "Nothing suits the season here just now. Browse the journal to plan ahead."
	var few := page == 0 and market.seeds.size() <= 4
	_grid.columns = 2 if few else COLUMNS
	_scroll.custom_minimum_size.x = 400 if few else COLUMNS * (TILE.x + 8.0) + 14.0
	for species in shown:
		var tile := _make_tile(species)
		if few:
			tile.custom_minimum_size = Vector2(180, 214)
			tile.icon = ToolIcons.plant(species, 128)
			tile.add_theme_font_size_override("font_size", 22)
			tile.add_theme_stylebox_override("normal", CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 20, Color("f4e9d7")))
			tile.add_theme_stylebox_override("hover", CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 20))
			tile.add_theme_stylebox_override("pressed", CozyTheme.painted(CozyTheme.Art.STITCH, 20))
		_grid.add_child(tile)
	if not _species in shown and not shown.is_empty():
		_species = shown[0]
	if not shown.is_empty():
		_show_details()
	if not move_focus:
		return
	_scroll.scroll_vertical = 0
	if shown.is_empty():
		_tabs[page].grab_focus()
	else:
		_grid.get_child(shown.find(_species)).grab_focus()


func _belongs(species: Species, page: int) -> bool:
	var market := Session.garden.market
	match page:
		0:
			return market.seeds.get(species.id, 0) > 0
		1:
			return market.is_unlocked(species) and not Climate.here().needs_glass(species) and GardenWords.is_worth_planting(species, Session.clock.day)
	return species.tier == Species.TIERS[page - 2]


func _make_tile(species: Species) -> Button:
	var market := Session.garden.market
	var tile := CozyTheme.button("", _pick.bind(species))
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_corner_radius_all(13)
	focus.set_border_width_all(3)
	focus.border_color = CozyTheme.INK
	tile.add_theme_stylebox_override("focus", focus)
	tile.custom_minimum_size = TILE
	tile.icon = ToolIcons.plant(species)
	tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	tile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tile.add_theme_font_size_override("font_size", 16)
	tile.add_theme_constant_override("line_spacing", -4)
	var paper := CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 6, Color("f4e9d7"))
	tile.add_theme_stylebox_override("hover", CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 6))
	for state: String in ["normal", "pressed"]:
		tile.add_theme_stylebox_override(state, paper)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		tile.add_theme_color_override(state, CozyTheme.INK)
	var seeds: int = market.seeds.get(species.id, 0)
	tile.text = Species.capitalized(species.title)
	if not market.is_unlocked(species) and seeds == 0:
		for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			tile.add_theme_color_override(state, Color(1.0, 1.0, 1.0, 0.6))
		var lock := TextureRect.new()
		lock.texture = ToolIcons.lock()
		_put_in_corner(tile, lock)
	elif _page < 2 or market.harvested.get(species.id, 0) > 0:
		var corner := Label.new()
		corner.text = str(seeds) if _page < 2 else "✓"
		corner.add_theme_font_size_override("font_size", 16)
		corner.add_theme_color_override("font_color", CozyTheme.LEAF)
		_put_in_corner(tile, corner)
	# Arrow keys leaf through the pictures without choosing anything.
	tile.focus_entered.connect(func() -> void:
		_species = species
		_show_details())
	return tile


static func _put_in_corner(tile: Button, mark: Control) -> void:
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	mark.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	mark.offset_right = -10.0
	mark.offset_top = 5.0
	tile.add_child(mark)


func _pick(species: Species) -> void:
	_species = species
	_show_details()


func _show_details() -> void:
	var market := Session.garden.market
	var species := _species
	_name.text = Species.capitalized(species.title)
	_kind.text = "%s, grown from %s" % [species.tier.capitalize(), "seed" if species.start == "seed" else species.starts_noun(2)]
	_facts.text = GardenWords.facts(species)
	var grown: int = market.harvested.get(species.id, 0)
	_record.text = "Not grown yet." if grown == 0 else "%d harvested so far. Your best was %s." % [grown, GardenWords.quality_word(market.best.get(species.id, 0.5))]
	var seeds: int = market.seeds.get(species.id, 0)
	if _page == 1:
		_kind.text = GardenWords.planting_fit(species, Session.clock.day)
	_plant.disabled = seeds == 0
	if seeds > 0:
		_plant.text = "Equip %s" % species.starts_name()
		_record.text = "%d left  ·  %s" % [seeds, _record.text]
	elif market.is_unlocked(species):
		_plant.text = "At the seed stall, %d coins" % species.packet_price
	else:
		_plant.text = "Not for sale yet"
		_record.text = GardenWords.unlock_text(market, species)
	var look := {"size": 1.0, "fruit": 1.0 if species.has_flowers else -1.0, "bare": false}
	_model.mesh = PlantShapes.mesh_for(species, look, 1)
	var tall := PlantShapes.height_of(species, look)
	var reach := maxf(tall * 1.05, PlantShapes.radius_of(species, look) * 1.7) + 0.3
	_camera.position = Vector3(0.0, tall * 0.5 + reach * 0.42, reach * 1.55)
	_camera.rotation = Vector3(-atan2(_camera.position.y - tall * 0.48, _camera.position.z), 0.0, 0.0)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


func _on_plant() -> void:
	chosen.emit(_species)
	close()


func _make_preview() -> Control:
	var frame := SubViewportContainer.new()
	frame.custom_minimum_size = Vector2(PREVIEW)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.size = PREVIEW
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	frame.add_child(_viewport)
	# Far below the garden, where the plant shader lets no snow settle.
	var stand := Node3D.new()
	stand.position.y = PREVIEW_DEPTH
	_viewport.add_child(stand)
	stand.add_child(_model)
	stand.add_child(_camera)
	_camera.fov = 40.0
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 38.0, 0.0)
	_viewport.add_child(sun)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(CozyTheme.PAPER, 0.0)
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("c4bfd2")
	air.environment.ambient_light_energy = 0.7
	_viewport.add_child(air)
	return frame


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or (event.is_action_pressed("journal") and not Controls.is_pad)):
		get_viewport().set_input_as_handled()
		close()
