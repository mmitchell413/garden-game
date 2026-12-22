class_name JournalCard
extends PanelContainer
## Every plant in the game: what is in the seed box, what has been grown and how each one
## likes to live. Choosing a packet here puts it in hand with the trowel.

signal closed
signal chosen(species: Species)

const PAGES: Array[String] = ["Seed box", "Common", "Rare", "Exotic"]
const COLUMNS := 5
const TILE := Vector2(126.0, 104.0)
const LIST_HEIGHT := 486.0
const PREVIEW := Vector2i(348, 230)
## Room for the longest entry, so the card keeps its size from page to page.
const FACTS_HEIGHT := 128.0
const TURN_SPEED := 0.5

var _page := 0
var _species: Species
var _tabs: Array[Button] = []
var _count := CozyTheme.note()
var _grid := GridContainer.new()
var _scroll := ScrollContainer.new()
var _empty := CozyTheme.note("No seeds left. The seed seller at the market has more.")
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
		var tab := CozyTheme.button(PAGES[i], _turn_to.bind(i))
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
	_scroll.custom_minimum_size = Vector2(COLUMNS * (TILE.x + 8.0) + 14.0, LIST_HEIGHT)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(_empty)
	list.add_child(_grid)
	_scroll.add_child(list)
	pages.add_child(_scroll)

	var side := VBoxContainer.new()
	side.custom_minimum_size.x = PREVIEW.x
	side.add_theme_constant_override("separation", 6)
	pages.add_child(side)
	side.add_child(_name)
	side.add_child(_kind)
	side.add_child(_make_preview())
	_facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_facts.add_theme_font_size_override("font_size", 18)
	_facts.custom_minimum_size.y = FACTS_HEIGHT
	side.add_child(_facts)
	_record.add_theme_font_size_override("font_size", 18)
	side.add_child(_record)
	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(filler)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	_plant.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(_plant)
	buttons.add_child(CozyTheme.button("Close", close))
	side.add_child(buttons)
	visible = false
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if visible and patch.has("market"):
			_show_details())


func open(species: Species) -> void:
	_species = species
	visible = true
	Session.is_talking = true
	_turn_to(0)


func close() -> void:
	if not visible:
		return
	visible = false
	Session.is_talking = false
	closed.emit()


func _process(delta: float) -> void:
	if visible:
		_model.rotate_y(TURN_SPEED * delta)


func _turn_to(page: int) -> void:
	_page = page
	var market := Session.garden.market
	_count.text = "%d of %d kinds grown" % [market.kinds_grown(), Species.all().size()]
	for i in _tabs.size():
		_tabs[i].modulate = Color.WHITE if i == page else Color(1.0, 1.0, 1.0, 0.72)
	for old in _grid.get_children():
		_grid.remove_child(old)
		old.queue_free()
	var shown: Array[Species] = []
	for species in Species.all():
		if market.seeds.get(species.id, 0) > 0 if page == 0 else species.tier == Species.TIERS[page - 1]:
			shown.append(species)
	_empty.visible = shown.is_empty()
	for species in shown:
		_grid.add_child(_make_tile(species))
	if not _species in shown and not shown.is_empty():
		_species = shown[0]
	_show_details()
	_scroll.scroll_vertical = 0
	if shown.is_empty():
		_tabs[page].grab_focus()
	else:
		_grid.get_child(shown.find(_species)).grab_focus()


func _make_tile(species: Species) -> Button:
	var market := Session.garden.market
	var tile := CozyTheme.button("", _pick.bind(species))
	tile.custom_minimum_size = TILE
	tile.icon = ToolIcons.plant(species)
	tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	tile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tile.add_theme_font_size_override("font_size", 16)
	tile.add_theme_constant_override("line_spacing", -4)
	var paper := CozyTheme.slip()
	paper.set_content_margin_all(6)
	for state: String in ["normal", "hover", "pressed"]:
		tile.add_theme_stylebox_override(state, paper)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		tile.add_theme_color_override(state, CozyTheme.INK)
	var seeds: int = market.seeds.get(species.id, 0)
	tile.text = Species.capitalized(species.title)
	if _page == 0:
		tile.text += "  %d" % seeds
	elif market.harvested.get(species.id, 0) > 0:
		tile.text += "  ✓"
	elif not market.is_unlocked(species):
		tile.modulate.a = 0.5
	# Arrow keys leaf through the pictures without choosing anything.
	tile.focus_entered.connect(func() -> void:
		_species = species
		_show_details())
	return tile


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
	_plant.disabled = seeds == 0
	if seeds > 0:
		_plant.text = "Plant this, %d left" % seeds
	elif market.is_unlocked(species):
		_plant.text = "At the seed stall, %d coins" % species.packet_price
	else:
		_plant.text = GardenWords.unlock_text(market, species)
	var look := {"size": 1.0, "fruit": 1.0 if species.has_flowers else -1.0, "bare": false}
	_model.mesh = PlantShapes.mesh_for(species, look, 1)
	var tall := PlantShapes.height_of(species, look)
	var reach := maxf(tall * 1.05, PlantShapes.radius_of(species, look) * 1.7) + 0.3
	_camera.position = Vector3(0.0, tall * 0.5 + reach * 0.42, reach * 1.55)
	_camera.look_at_from_position(_camera.position, Vector3.UP * tall * 0.48)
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
	_viewport.add_child(_model)
	_viewport.add_child(_camera)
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
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("journal")):
		get_viewport().set_input_as_handled()
		close()
