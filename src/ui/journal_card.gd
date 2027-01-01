class_name JournalCard
extends HBoxContainer
## The lists of the menu that have a picture and details beside them: plants, wildlife,
## fish, ribbons and record sizes. Choosing a packet here puts it in hand with the trowel.

signal chosen(packet: String)
signal naming_wanted(variety: String)
signal companions_wanted(id: String)

## The four-legged companions, and how large they stand on the page.
const PETS := {
	"zen": {
		"clue": Market.ZEN_TASK,
		"name": "Zen", "kind": "Tuxedo cat   ·   Garden cat", "scale": 0.46,
		"facts": "When Zen is following, wave with {wave} to call him over. Press {interact} beside him to pet him, even when he's staying.",
	},
	"junior": {
		"name": "Junior", "kind": "Golden retriever   ·   Garden dog", "scale": 0.41,
		"facts": "When Junior is following, wave with {wave} and he comes running. Press {interact} beside him to pet him. Pet him again for a belly rub.",
		"clue": "Somebody golden may come by the garden gate in Cottage Hollow on day 3 or later.",
	},
	"pebble": {
		"name": "Pebble", "kind": "Ornate box turtle   ·   Garden turtle", "scale": 0.92,
		"facts": "Pebble keeps her own pace, but she always turns up. Wave with {wave} to call her when she's following. Press {interact} beside her to pet her.",
		"clue": "Pick five plants in Prairie Rise, then look for a big oak leaf just outside the garden gate.",
	},
	"hazel": {
		"name": "Hazel", "kind": "Red squirrel   ·   Garden squirrel", "scale": 0.58,
		"facts": "Hazel is never still for long. Wave with {wave} to call her when she's following. Press {interact} beside her to pet her.",
		"clue": "Gather pinecones on five different days, then leave three on the old stump by the gate of Mossy Wood.",
	},
	"puddle": {
		"name": "Puddle", "kind": "Mallard hen   ·   Garden duck", "scale": 0.86,
		"facts": "Only the hens quack like this. The drakes just rasp. Wave with {wave} to call Puddle when she's following. Press {interact} beside her to pet her.",
		"clue": "Catch six kinds of fish, in any pond. Then look at the pond in Seaside Terrace.",
	},
}

const GROUPS: Array[String] = ["Visitors", "Bugs", "Birds", "Mammals", "Frogs & reptiles", "Water life", "Finds"]
enum Group { VISITORS, BUGS, BIRDS, MAMMALS, REPTILES, SWIMMERS, FINDS }
## Where the animals of fauna.gd belong.
const FAUNA_GROUPS := {Fauna.BUG: Group.BUGS, Fauna.BIRD: Group.BIRDS, Fauna.MAMMAL: Group.MAMMALS, Fauna.REPTILE: Group.REPTILES, Fauna.SWIMMER: Group.SWIMMERS}
## How tall a songbird stands in its picture.
const BIRD_TALL := 0.62
const KINDS: Array[String] = ["All", "Known", "To find", "To breed", "Yours"]
## The last of these, for the dahlias and roses that were bred here.
const OWN := 4
const PAGES: Array[String] = ["Suggested", "In season", "Common", "Rare", "Exotic", "Wildlife", "Varieties", "Ribbons", "Fish", "All", "Plant now", "Records"]
const VISITORS := preload("res://src/world/visitors.gd")
const FLIGHT := preload("res://src/world/butterfly_flight.gd")
const CLOVER := preload("res://src/world/clover.gd")
const ROD := preload("res://src/world/fishing_rod.gd")
const WILDLIFE := 5
const SAVED := 6
const AWARDS := 7
const POND := 8
const SUGGESTED := 0
const ALL := 9
const RECORDS := 11
## Page of the menu -> the filters on it, by their number in PAGES.
const FILTERS := {"plants": [SUGGESTED, 1, ALL, 2, 3, 4, SAVED]}
const FISH := Market.FISH
const RIBBONS := preload("res://src/garden/garden_ribbons.gd")
## What has not been found is drawn in this.
const SHADOW := Color("7d6a5e")
const COLUMNS := 5
const TILE := Vector2(126.0, 104.0)
## Above the picture on a tile, as much room as there is under the name.
const ICON_TOP := 18.0
const PREVIEW := Vector2i(334, 180)
## Narrower than this, the list has a column less.
const ROOMY := 1040.0
const PREVIEW_DEPTH := -500.0
const TURN_SPEED := 0.5

## The details, which can be longer than the page at the largest text.
var details_scroll := ScrollContainer.new()

var _page := 0
var _fish := 0
var _award := "first"
var _groups := HFlowContainer.new()
## Which part of the Varieties page to show, one of KINDS.
var _kinds := HBoxContainer.new()
var _shown_kind := 0
var _habitat := "bee_hotel"
var _visitor_model: Node3D
var _insect_kind := FLIGHT.Kind.BUTTERFLY
var _preview_time := 0.0
var _species: Species
var _variety: Variety = Variety.all()[0]
var _shelf := "plants"
var _queries: Dictionary[int, String] = {}
var _plant_page := SUGGESTED
var _selected_tile: Control
var _filters := HFlowContainer.new()
var _side := VBoxContainer.new()
var _grid := GridContainer.new()
var _scroll := ScrollContainer.new()
var _search := LineEdit.new()
var _rack_hint := CozyTheme.note("Find your ribbons at the entrance to the market green.")
var _illustration := TextureRect.new()
var _empty := CozyTheme.note()
var _preview: Control
var _browse := CozyTheme.button("Browse all plants", _turn_to.bind(ALL))
var _name := CozyTheme.heading("", 28)
var _kind := CozyTheme.note()
var _facts := Label.new()
var _notes := CozyTheme.secondary(CozyTheme.button("Growing notes", _toggle_notes))
var _expanded := false
var _record := CozyTheme.note()
## The three medals of a crop and the size that earns each.
var _medals := HBoxContainer.new()
var _plant := CozyTheme.button("", _on_plant)
var _companions := CozyTheme.button("Manage companions", func() -> void: companions_wanted.emit(_habitat))
var _rename := CozyTheme.secondary(CozyTheme.button("", func() -> void: naming_wanted.emit(_variety.id)))
var _viewport := SubViewport.new()
var _model := MeshInstance3D.new()
var _camera := Camera3D.new()


func _ready() -> void:
	add_theme_constant_override("separation", 26)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_illustration.texture = CozyTheme.art(CozyTheme.Art.ROBIN, 220)
	_illustration.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_illustration.custom_minimum_size.y = 260.0
	list.add_child(_illustration)
	# Room for the outline around the chosen tile.
	var edge := MarginContainer.new()
	edge.add_theme_constant_override("margin_left", 5)
	edge.add_theme_constant_override("margin_top", 5)
	edge.add_child(_grid)
	list.add_child(edge)
	_scroll.add_child(list)
	var catalogue := VBoxContainer.new()
	catalogue.add_theme_constant_override("separation", 10)
	catalogue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(catalogue)
	_search.clear_button_enabled = true
	_search.accessibility_name = "Filter plants on this page"
	_search.text_changed.connect(func(words: String) -> void:
		_queries[_page] = words
		_scroll.scroll_vertical = 0
		_refresh_list(false))
	_search.text_submitted.connect(func(_text: String) -> void:
		if _grid.get_child_count():
			_grid.get_child(0).grab_focus())
	catalogue.add_child(_search)
	_filters.add_theme_constant_override("h_separation", 7)
	catalogue.add_child(_filters)
	for group in GROUPS:
		var tab := CozyTheme.tab(group, _wildlife_group.bind(_groups.get_child_count()))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size", 17)
		_groups.add_child(tab)
	catalogue.add_child(_groups)
	for i in KINDS.size():
		var tab := CozyTheme.tab(KINDS[i], _show_kind.bind(i))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_kinds.add_child(tab)
	catalogue.add_child(_kinds)
	catalogue.add_child(_scroll)
	catalogue.add_child(_rack_hint)

	_side.custom_minimum_size.x = PREVIEW.x
	_side.add_theme_constant_override("separation", 10)
	add_child(_side)
	# At the largest text size the details may be longer than the page.
	var reading := details_scroll
	reading.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	reading.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(reading)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 8)
	reading.add_child(details)
	details.add_child(_empty)
	details.add_child(_browse)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_plant.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	details.add_child(_name)
	details.add_child(_kind)
	_preview = _make_preview()
	_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	details.add_child(_preview)
	_medals.alignment = BoxContainer.ALIGNMENT_CENTER
	_medals.add_theme_constant_override("separation", 18)
	details.add_child(_medals)
	_facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_facts.add_theme_font_size_override("font_size", 18)
	_record.add_theme_font_size_override("font_size", 18)
	details.add_child(_record)
	_side.add_child(_notes)
	details.add_child(_facts)
	_side.add_child(_rename)
	_side.add_child(_companions)
	_side.add_child(_plant)
	get_viewport().size_changed.connect(func() -> void:
		if is_visible_in_tree():
			_refresh_list(false))
	visible = false
	Session.garden_replaced.connect(func() -> void:
		if is_visible_in_tree():
			_refresh_list(true))
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if is_visible_in_tree() and patch.has("market"):
			var focused := get_viewport().gui_get_focus_owner()
			_refresh_list(focused != null and (_grid.is_ancestor_of(focused) or focused == _browse or focused == _plant)))


## A new garden has its own seed box and its own suggestions.
func start_over() -> void:
	_queries.clear()
	_plant_page = SUGGESTED
	_species = null
	_expanded = false


## Follow an explicit link without changing the player's other journal filters.
func remember(packet: String, record := false) -> void:
	_species = Species.packet(packet) if packet != "" else null
	if record:
		_queries.erase(RECORDS)
		return
	_plant_page = ALL
	if Variety.in_packet(packet):
		_variety = Variety.in_packet(packet)
		_shown_kind = OWN if _variety.is_own else 0
		_plant_page = SAVED
	_queries.erase(_plant_page)


func show_own(variety: Variety) -> void:
	_queries.erase(SAVED)
	_variety = variety
	_shown_kind = OWN
	_turn_to(SAVED)


func show_shelf(shelf: String) -> void:
	_shelf = shelf
	for old in _filters.get_children():
		_filters.remove_child(old)
		old.queue_free()
	for page: int in FILTERS.get(shelf, []):
		var title := PAGES[page]
		var filter := CozyTheme.tab(title, _turn_to.bind(page))
		filter.set_meta("page", page)
		filter.add_theme_font_size_override("font_size", 18)
		_filters.add_child(filter)
	match shelf:
		"wildlife":
			_turn_to(WILDLIFE)
		"fish":
			_turn_to(POND)
		"ribbons":
			_turn_to(AWARDS)
		"records":
			_turn_to(RECORDS)
		_:
			_turn_to(_plant_page)


## Where the focus goes from the list of pages: the open tile, or the first.
func first_tile() -> Control:
	if _grid.visible and _grid.get_child_count():
		return _selected_tile if is_instance_valid(_selected_tile) and _selected_tile.get_parent() == _grid else _grid.get_child(0)
	return _browse if _browse.visible else _search


func _process(delta: float) -> void:
	if not _preview.is_visible_in_tree() or _page == AWARDS:
		return
	if not Settings.less_motion:
		_preview_time += delta
	if _page == POND:
		ROD.tail_beat(_model, _preview_time * 7.1, 0.55)
		return
	if not Settings.less_motion:
		_model.rotate_y(TURN_SPEED * delta)
	if _page != WILDLIFE or not _visitor_model:
		return
	if _visitor_model is Robin or _visitor_model is CLOVER:
		_visitor_model.model.pose(delta)
	elif _habitat == "pond":
		VISITORS.frog_pose(_visitor_model, _preview_time, 0.0)
	elif _habitat == "ladybug_logs":
		VISITORS.walk_ladybug(_visitor_model, _preview_time * 8.0, 0.5)
	elif _habitat in ["bee_hotel", "butterfly_dish"] or _habitat in Market.WINGS.IDS:
		# Hold the wings open long enough to see the field markings.
		var flutter := smoothstep(0.65, 0.96, sin(_preview_time * 1.75))
		FLIGHT.pose(_visitor_model, _insect_kind, _preview_time, flutter)


func _turn_to(page: int) -> void:
	_page = page
	if page in FILTERS.plants:
		_plant_page = page
	_search.text = _queries.get(page, "")
	_search.placeholder_text = "Search %s" % ("varieties" if page == SAVED else _shelf)
	_refresh_list(true)


func _refresh_list(move_focus: bool) -> void:
	_grid.add_theme_constant_override("v_separation", 8)
	var page := _page
	var columns := COLUMNS if size.x >= ROOMY or size.x == 0.0 else COLUMNS - 1
	var query := _search.text.strip_edges()
	var market := Session.garden.market
	for filter: Button in _filters.get_children():
		filter.set_pressed_no_signal(filter.get_meta("page") == page)
	_filters.visible = _filters.get_child_count() > 0
	for old in _grid.get_children():
		_grid.remove_child(old)
		old.queue_free()
	_search.visible = _shelf in FILTERS or page == RECORDS
	_medals.visible = page == RECORDS
	_notes.hide()
	_preview.custom_minimum_size = Vector2(PREVIEW) * (0.75 if page in FILTERS.plants and page != SAVED and get_viewport_rect().size.y < 790 else 1.0)
	_expanded = false
	details_scroll.scroll_vertical = 0
	_groups.visible = page == WILDLIFE
	_kinds.visible = page == SAVED and _shelf == "plants"
	_rename.hide()
	_companions.hide()
	_rack_hint.visible = page == AWARDS
	_model.material_override = null
	_model.set_instance_shader_parameter("fish_tail", Vector2.ZERO)
	if _visitor_model:
		_visitor_model.queue_free()
		_visitor_model = null
	if page == RECORDS:
		_show_records(move_focus, query, columns)
		return
	if page == POND:
		_show_fish(move_focus)
		return
	if page == AWARDS:
		_show_ribbons(move_focus)
		return
	if page == SAVED:
		_show_varieties(move_focus, query)
		return
	if page == WILDLIFE:
		_show_visitors(move_focus)
		return
	var shown: Array[Species] = []
	for species in Species.all():
		if _belongs(species, page) and (query.is_empty() or species.title.containsn(query)):
			shown.append(species)
	if page == SUGGESTED:
		shown.sort_custom(func(a: Species, b: Species) -> bool:
			return market.seeds.get(a.id, 0) > 0 and market.seeds.get(b.id, 0) == 0)
	var is_bare := shown.is_empty()
	_empty.visible = is_bare
	_browse.visible = is_bare and query.is_empty()
	_illustration.visible = is_bare
	_grid.visible = not is_bare
	for detail: Control in [_name, _kind, _preview, _facts, _record, _plant]:
		detail.visible = not is_bare
	if not query.is_empty():
		_empty.text = "No matches here. Clear the search or try another filter."
	else:
		_empty.text = "Nothing suits the season here just now. Browse the journal to plan ahead."
	_grid.columns = columns
	for species in shown:
		_grid.add_child(_make_tile(species))
	if not shown.is_empty():
		if not _species in shown:
			_species = shown[0]
		_selected_tile = _grid.get_child(shown.find(_species))
		_show_details()
	if not move_focus:
		return
	_scroll.scroll_vertical = 0
	if is_bare:
		_browse.grab_focus() if _browse.visible else _search.grab_focus()
	else:
		_grid.get_child(shown.find(_species)).grab_focus()


## The biggest of every fruit and vegetable, and its medal.
func _show_records(move_focus: bool, query: String, columns: int) -> void:
	var shown := Species.measured().filter(func(species: Species) -> bool: return query.is_empty() or species.title.containsn(query))
	_empty.visible = shown.is_empty()
	_empty.text = "No matches here. Clear the search."
	_browse.hide()
	_illustration.visible = shown.is_empty()
	_plant.hide()
	for detail: Control in [_grid, _name, _kind, _preview, _medals, _facts, _record]:
		detail.visible = not shown.is_empty()
	if shown.is_empty():
		if move_focus:
			_search.grab_focus()
		return
	if not _species in shown:
		_species = shown[0]
	_grid.columns = columns
	for species: Species in shown:
		_grid.add_child(_make_tile(species))
	_selected_tile = _grid.get_child(shown.find(_species))
	_show_details()
	if move_focus:
		_scroll.scroll_vertical = 0
		_grid.get_child(shown.find(_species)).grab_focus()


func _show_record_details(species: Species) -> void:
	var market := Session.garden.market
	var tier := market.size_tier(species)
	_facts.text = "Good care, room to grow and a little luck make big ones."
	for old in _medals.get_children():
		_medals.remove_child(old)
		old.queue_free()
	for step: CropSize.Tier in [CropSize.Tier.BRONZE, CropSize.Tier.SILVER, CropSize.Tier.GOLD]:
		var column := VBoxContainer.new()
		var medal := TextureRect.new()
		medal.texture = ToolIcons.medal(step if tier >= step else CropSize.Tier.NONE, 52)
		medal.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		column.add_child(medal)
		var words := CozyTheme.note("%s\n%s" % [CropSize.TIER_NAMES[step], CropSize.text(species, CropSize.least(species, step))])
		words.autowrap_mode = TextServer.AUTOWRAP_OFF
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.add_theme_font_size_override("font_size", 17)
		column.add_child(words)
		_medals.add_child(column)
	if not market.sizes.has(species.id):
		_kind.text = "Not measured yet"
		_record.text = "Pick one to start its record."
		return
	_kind.text = "Biggest %s   ·   %s" % [species.size_of, CropSize.text(species, market.sizes[species.id])]
	_record.text = "The top medal is ours!" if tier == CropSize.Tier.GOLD else "Next medal: %s, from %s." % [
		CropSize.TIER_NAMES[tier + 1].to_lower(), CropSize.text(species, CropSize.least(species, (tier + 1) as CropSize.Tier))]


func _show_fish(move_focus: bool) -> void:
	var records := Session.garden.market.fish_records
	_empty.hide()
	_browse.hide()
	_illustration.hide()
	_plant.hide()
	for detail: Control in [_grid, _name, _kind, _preview, _facts, _record]:
		detail.show()
	_grid.columns = 2
	for i in FISH.IDS.size():
		var cm: int = records.get(FISH.IDS[i], 0)
		var status := "%d cm" % cm if cm else FISH.whereabouts(i, Session.garden.market.gardens)
		var tile := CozyTheme.button("%s\n%s" % [FISH.NAMES[i], status], _select_fish.bind(i))
		tile.custom_minimum_size = Vector2(266, 118)
		tile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_font_size_override("font_size", 18)
		if cm:
			tile.icon = ToolIcons.fish(i)
		_mark(tile, cm > 0)
		tile.focus_entered.connect(_select_fish.bind(i))
		_grid.add_child(tile)
		if move_focus and _fish == i:
			tile.grab_focus()
	_select_fish(_fish)


func _select_fish(index: int) -> void:
	_fish = index
	var cm: int = Session.garden.market.fish_records.get(FISH.IDS[index], 0)
	_name.text = FISH.NAMES[index]
	_kind.text = "In season here" if FISH.available(index, Session.clock.day) else FISH.whereabouts(index, Session.garden.market.gardens)
	_facts.text = FISH.GUIDE.FISH_SCIENTIFIC[index] + "\n\n" + Controls.fill("Lives in %s. " % FISH.HOMES.homes_of(FISH.NAMES[index]) + "Look for bubbles in a ripple ring. Face them and press {right_tool} for your rod. Press {use_tool} to cast, then {use_tool} again when the cork dips.")
	_record.text = "Garden record   ·   %d cm" % cm if cm else "Waiting for a first catch"
	_model.mesh = GardenKit.mesh(FISH.MODELS[index])
	_model.material_override = GardenKit.painted(GardenKit.Finish.WILDLIFE, Color.WHITE)
	_model.rotation.y = -0.23
	_camera.position = Vector3(0.045, 0.14, 1.18)
	_camera.rotation.x = -atan2(_camera.position.y - 0.08, _camera.position.z)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


func _show_ribbons(move_focus: bool) -> void:
	var progress := RIBBONS.progress(Session.garden.market)
	_empty.hide()
	_browse.hide()
	_illustration.hide()
	_plant.hide()
	for detail: Control in [_grid, _name, _kind, _preview, _facts, _record]:
		detail.show()
	_grid.columns = 2
	for id: String in RIBBONS.GOALS:
		var goal: Array = RIBBONS.GOALS[id]
		var done: bool = progress[id] >= goal[1]
		var status := "Earned" if done else "%d of %d" % [progress[id], goal[1]]
		var tile := CozyTheme.button("%s\n%s" % [goal[0], status], _show_ribbon.bind(id))
		tile.custom_minimum_size = Vector2(268, 92)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_font_size_override("font_size", 19)
		tile.icon = ToolIcons.ribbon(goal[4] if done else "a08865")
		_mark(tile, done)
		tile.focus_entered.connect(_show_ribbon.bind(id))
		_grid.add_child(tile)
		if move_focus and id == _award:
			tile.grab_focus()
	_show_ribbon(_award)


func _show_ribbon(id: String) -> void:
	var goal: Array = RIBBONS.GOALS[id]
	var market := Session.garden.market
	var amount: int = RIBBONS.progress(market)[id]
	var done: bool = amount >= goal[1]
	_name.text = goal[0]
	_kind.text = "Earned by our garden" if done else "%d of %d" % [amount, goal[1]]
	_facts.text = "%s\n\n%s" % [goal[2], goal[3]]
	_record.text = "On display at the market green." if done else RIBBONS.remaining(market, id)
	if _visitor_model and id == _award:
		return
	if _visitor_model:
		_visitor_model.queue_free()
	_award = id
	_model.mesh = null
	_model.rotation.y = -0.18
	_visitor_model = GardenKit.part(_model, MarketGreen.ROSETTES[id], GardenKit.Finish.WOOL, Color.WHITE)
	_visitor_model.position.y = 0.06
	_camera.position = Vector3(0, 0.07, 0.79)
	_camera.rotation.x = -atan2(_camera.position.y, _camera.position.z)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


## Every variety there is. Those not found yet are only shadows, with the plant to look among.
func _show_varieties(move_focus: bool, query: String) -> void:
	var market := Session.garden.market
	var growing := Session.garden.growing_varieties()
	var here := Variety.all()
	var own := Variety.own_in(market)
	for id in growing:
		if OwnBloom.is_own(id) and not Variety.find(id) in own:
			own.append(Variety.find(id))
	if _kinds.visible:
		var sorted: Array[Array] = [here, [], [], [], own]
		for variety: Variety in here:
			sorted[1 if variety.is_known(market) or variety.id in growing else 3 if variety.is_cross else 2].append(variety)
		for i in KINDS.size():
			_kinds.get_child(i).text = "%s  %d" % [KINDS[i], sorted[i].size()]
			_kinds.get_child(i).set_pressed_no_signal(i == _shown_kind)
		here = sorted[_shown_kind]
	var shown := here.filter(func(variety: Variety) -> bool:
		return query.is_empty() or variety.species.title.containsn(query) or ((variety.is_known(market) or variety.id in growing) and variety.title.containsn(query)))
	shown.sort_custom(func(one: Variety, other: Variety) -> bool:
		if one.is_own and other.is_own and one.species == other.species:
			return own.find(one) < own.find(other)
		if one.is_own != other.is_own:
			return other.is_own
		if one.species == other.species:
			return Variety.all().find(one) < Variety.all().find(other)
		return Species.all().find(one.species) < Species.all().find(other.species))
	_empty.visible = shown.is_empty()
	_empty.text = "No matches here. Clear the search or try another filter." if here else "No special seeds yet. Journal, Plants, Varieties shows what there is to find."
	if _kinds.visible and here.is_empty():
		_empty.text = "Nothing bred here yet. Grow two dahlias or two roses close together, and brush both when they flower. No two of their seedlings are alike, and you can name the ones you like." if _shown_kind == OWN \
			else "None yet. Look closely at your young plants." if _shown_kind == 1 else "None left. You know them all!"
	_browse.hide()
	_illustration.visible = shown.is_empty()
	for detail: Control in [_grid, _name, _kind, _preview, _facts, _record, _plant]:
		detail.visible = not shown.is_empty()
	if shown.is_empty():
		if move_focus:
			_search.grab_focus()
		return
	if not _variety in shown:
		_variety = shown[0]
	_grid.columns = 2
	for variety: Variety in shown:
		var is_known := variety.is_known(market)
		var plant := Species.capitalized(variety.species.title)
		var is_seen := is_known or variety.id in growing or variety.is_own
		var words := "%s\n%s" % [plant, _short_hint(Cross.that_makes(variety)) if variety.is_cross else "Not found yet"]
		if is_seen:
			words = "%s\n%s  ·  %s" % [variety.title, plant, _seeds_text(variety, market) if is_known or market.seeds.get(variety.packet, 0) > 0 else "growing"]
		var tile := _wide_tile(words, ToolIcons.variety(variety.id, 54) if is_seen else ToolIcons.shadow(variety.id, SHADOW, 54), _pick_variety.bind(variety))
		if variety.is_own:
			tile.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_mark(tile, is_known)
		_grid.add_child(tile)
	if move_focus:
		_scroll.scroll_vertical = 0
		_grid.get_child(shown.find(_variety)).grab_focus()
	_show_variety()


func _wide_tile(words: String, picture: Texture2D, on_pick: Callable) -> Button:
	var tile := CozyTheme.button(words, on_pick)
	tile.custom_minimum_size = Vector2(266, 65)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_font_size_override("font_size", 17)
	tile.icon = picture
	tile.focus_entered.connect(on_pick)
	return tile


static func _seeds_text(variety: Variety, market: Market) -> String:
	var left: int = market.seeds.get(variety.packet, 0)
	return "%d %s" % [left, variety.starts_noun(left)] if left else "none left"


func _pick_variety(variety: Variety) -> void:
	_selected_tile = get_viewport().gui_get_focus_owner()
	_variety = variety
	_show_variety()


func _show_variety() -> void:
	var market := Session.garden.market
	var species := _variety.species
	var left: int = market.seeds.get(_variety.packet, 0)
	var is_known := _variety.is_known(market)
	var growing := Session.garden.growing_varieties()
	var is_seen := is_known or _variety.id in growing or _variety.is_own
	var cross := Cross.that_makes(_variety)
	_name.text = _variety.title if is_seen else "Not bred yet" if cross else "Not found yet"
	_kind.text = "A variety of %s" % species.title
	_plant.disabled = left == 0
	_rename.visible = _variety.is_own
	if _variety.is_own:
		_name.text = _variety.title
		_kind.text = "A %s of your own" % species.title
		_rename.text = "Change its name" if is_known else "Give it a name"
		_facts.text = _variety.marks + "\n\n" + ("Every %s grows into the same flower. The first harvest of each plant saves two more." % _variety.starts_noun(1) if is_known
			else "There is no other like it. Name it to take two %s and keep it for good." % _variety.starts_noun(2))
		_record.text = GardenWords.planting_fit(species, Session.clock.day)
		_plant.text = "Equip %s" % _variety.title if left else "At the seed stall, %d coins" % _variety.packet_price if is_known else "Growing in the garden now"
	elif is_known:
		_facts.text = _variety.marks + "\n\nThe first harvest of each plant saves two %s that grow true." % species.starts_noun(2)
		_record.text = GardenWords.planting_fit(species, Session.clock.day)
		_plant.text = "Equip %s" % _variety.title if left else "At the seed stall, %d coins" % _variety.packet_price
		if cross:
			_facts.text += "\n\nFrom %s." % ("two plants of " + Cross.parent_title(cross.parents[0]) if cross.parents[0] == cross.parents[1] else cross.title)
	elif is_seen:
		_facts.text = _variety.marks + "\n\nGrowing in the garden now. Pick it to save its %s." % species.starts_noun(2)
		_record.text = GardenWords.planting_fit(species, Session.clock.day)
		_plant.text = "No %s yet" % species.starts_noun(2)
	elif cross:
		_facts.text = "This one is bred, not found. Cross %s." % _cross_hint(cross)
		_record.text = "Plant them near each other and let the wind do it." if cross.by_wind \
			else "%s, and brush both when they flower. Bees from a bee hotel may do it too." % ("Leave both unpicked for about %d days once they are ready, a few steps apart" % species.bolts_after if species.bolts() else "Grow them within a few steps")
		_plant.text = "No %s yet" % species.starts_noun(2)
	else:
		_facts.text = "Look among the young plants you grow from ordinary %s. Every one has a small chance to be special." % species.starts_noun(2)
		var has_other := Variety.of(species).any(func(other: Variety) -> bool: return not other.is_cross and (other.is_known(market) or other.id in growing))
		var raised: int = market.variety_wait.get(species.id, 0)
		var number: String = {3: "third", 8: "eighth"}[_variety.sure_by]
		_record.text = "%s is sure to turn up by the %s plant%s." % ["Another" if has_other else "The first", number, " after the last find" if has_other else ""]
		if raised:
			_record.text += " You have raised %d so far." % raised
		_plant.text = "No %s yet" % species.starts_noun(2)
	_model.material_override = null if is_seen else _shadow_paint()
	_model.rotation.y = -0.28
	if _variety.id == "marigold":
		_model.mesh = PlantShapes.cutting(species)
		_camera.position = Vector3(0, 1.25, 0.76)
		_camera.rotation.x = -atan2(0.83, 0.76)
	elif _variety.id in ["pea", "tomato"]:
		_model.mesh = PlantShapes.cutting(species)
		_look_at_model(1.0, 1.12)
	# The outline of a root alone could be anything.
	elif _variety.looks.is_empty() or (_variety.looks.has("root") and not is_seen) or not (_variety.looks.has("bloom") or _variety.looks.has("fruit") or _variety.looks.has("root")):
		var look := {"variety": _variety.id, "size": 1.0, "fruit": -1.0, "bare": false}
		_model.mesh = PlantShapes.mesh_for(species, look, 1)
		_look_at_plant(species, look)
		if _variety.looks.has("topset"):
			var tall := _model.mesh.get_aabb().end.y
			_look_at_model(tall, tall * 1.05 + 0.3)
	else:
		_model.mesh = PlantShapes.posy(species, _variety.id) if species.picture == "flower" else PlantShapes.sample(species, _variety.id)
		# Close up, whatever its size.
		var box := _model.mesh.get_aabb()
		var middle := box.get_center()
		var away := maxf(box.size.y, box.size.x * 0.6) * 1.75
		_camera.position = middle + Vector3(0.0, away * 0.32, away)
		_camera.rotation = Vector3(-atan2(0.32, 1.0), 0.0, 0.0)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


func _show_kind(kind: int) -> void:
	_shown_kind = kind
	_scroll.scroll_vertical = 0
	_refresh_list(false)


## What to do for a cross. A variety the group does not have yet is not named.
func _cross_hint(cross: Cross) -> String:
	var one := _parent_hint(cross.parents[0])
	var other := _parent_hint(cross.parents[1])
	if cross.parents[0] == cross.parents[1]:
		return "two plants of %s" % one
	if one == other:
		return "two special kinds of %s" % cross.species.title
	return "%s with %s" % [one, other]


func _parent_hint(packet: String) -> String:
	var variety := Variety.in_packet(packet)
	if variety == null or variety.is_known(Session.garden.market):
		return Cross.parent_title(packet)
	return ("a %s you have yet to breed" if variety.is_cross else "a special %s you have yet to find") % variety.species.title


## The same in a few words, to tell the crosses of one plant apart.
func _short_hint(cross: Cross) -> String:
	if cross.parents[0] == cross.parents[1]:
		return "Cross two alike"
	var special := cross.parents.filter(func(parent: String) -> bool: return Variety.in_packet(parent) != null)
	if special.size() == 2:
		return "Cross two special ones"
	return "Cross with %s" % ("a special one" if special else Cross.parent_title(cross.other_parent(cross.species.id)))


func _shadow_paint() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = SHADOW
	return paint


## Flying insects use the root mesh for the body and child meshes for the wings.
func _shadow_visitor() -> void:
	var paint := _shadow_paint()
	if _visitor_model is MeshInstance3D:
		_visitor_model.material_override = paint
	for part: MeshInstance3D in _visitor_model.find_children("*", "MeshInstance3D", true, false):
		part.material_override = paint


func _wildlife_group(group: int) -> void:
	match group:
		Group.VISITORS:
			_habitat = "bee_hotel"
		Group.FINDS:
			_habitat = "find_" + _first_find()
		_:
			_habitat = _animals(group)[0]
	_scroll.scroll_vertical = 0
	_refresh_list(true)


## The finds open on today's, or on the first one of this garden.
func _first_find() -> String:
	var finds := Market.LOCAL
	var today := finds.on(Place.here.id, Session.clock.day, Session.garden.market.nights)
	return today if today != "" else finds.FINDS.keys()[0]


static func _bits(mask: int) -> int:
	var count := 0
	while mask:
		count += mask & 1
		mask >>= 1
	return count


func _show_visitors(move_focus: bool) -> void:
	var portraits := Session.garden.market.portraits
	_empty.hide()
	_browse.hide()
	_illustration.hide()
	_plant.hide()
	for detail: Control in [_grid, _name, _kind, _preview, _facts, _record]:
		detail.show()
	_grid.columns = 2
	_grid.add_theme_constant_override("v_separation", 4)
	var group := _group_of(_habitat)
	var market := Session.garden.market
	var counts: Array[int] = [portraits.size(), _bits(market.butterflies), _bits(market.birds), 0, 0, 0, Market.LOCAL.FINDS.keys().filter(func(id: String) -> bool: return market.finds.has(id)).size()]
	var totals: Array[int] = [Market.VISITOR_GIFTS.size(), Market.WINGS.NAMES.size(), Market.WINGS.GUIDE.BIRD_NAMES.size(), 0, 0, 0, Market.LOCAL.FINDS.size()]
	for id: String in Fauna.KINDS:
		totals[FAUNA_GROUPS[Fauna.KINDS[id]["group"]]] += 1
		counts[FAUNA_GROUPS[Fauna.KINDS[id]["group"]]] += int(market.finds.has(id))
	for i in _groups.get_child_count():
		var button: Button = _groups.get_child(i)
		button.text = "%s\n%d / %d" % [GROUPS[i], counts[i], totals[i]]
		button.set_pressed_no_signal(i == group)
	if group == Group.FINDS:
		_show_finds(move_focus)
		return
	if group != Group.VISITORS:
		_show_animals(move_focus, group)
		return
	var companion := CozyTheme.button("Clover\nGarden companion", _show_visitor.bind("clover"))
	companion.custom_minimum_size = Vector2(266, 65)
	companion.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	companion.add_theme_font_size_override("font_size", 17)
	companion.icon = ToolIcons.visitor("clover", 42)
	_mark(companion, Session.garden.market.clover_days > 0)
	companion.focus_entered.connect(_show_visitor.bind("clover"))
	_grid.add_child(companion)
	if move_focus and _habitat == "clover":
		companion.grab_focus()
	for id: String in PETS:
		var pet := CozyTheme.button(PETS[id].name + "\nGarden companion", _show_visitor.bind(id))
		pet.custom_minimum_size = companion.custom_minimum_size
		pet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pet.add_theme_font_size_override("font_size", 17)
		pet.icon = ToolIcons.visitor(id, 42)
		_mark(pet, Session.garden.market.has_companion(id))
		pet.focus_entered.connect(_show_visitor.bind(id))
		_grid.add_child(pet)
		if move_focus and _habitat == id:
			pet.grab_focus()
	for habitat: String in Market.VISITOR_GIFTS:
		var guest: String = Market.VISITOR_NAMES[habitat]
		var status := "Recorded" if portraits.has(habitat) else "How to photograph"
		var tile := CozyTheme.button("%s\n%s" % [guest, status], _show_visitor.bind(habitat))
		tile.custom_minimum_size = Vector2(266, 65)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_font_size_override("font_size", 17)
		tile.icon = ToolIcons.visitor(habitat, 42)
		if not portraits.has(habitat):
			tile.icon = ToolIcons.silhouette(tile.icon, SHADOW)
		_mark(tile, portraits.has(habitat))
		tile.focus_entered.connect(_show_visitor.bind(habitat))
		_grid.add_child(tile)
		if move_focus and habitat == _habitat:
			tile.grab_focus()
	_show_visitor(_habitat)


static func _group_of(habitat: String) -> Group:
	if habitat.begins_with("find_"):
		return Group.FINDS
	if habitat.begins_with("wild_"):
		return FAUNA_GROUPS[Fauna.KINDS[habitat.trim_prefix("wild_")]["group"]]
	if habitat.begins_with("bird_"):
		return Group.BIRDS
	return Group.BUGS if habitat in Market.WINGS.IDS else Group.VISITORS


## All the animals of a group. First come those of this garden, with those that are about today in
## front, then the songbirds or the butterflies and bees, then those of other gardens.
static func _animals(group: Group) -> Array[String]:
	var listed: Array[String] = []
	var ids := Fauna.KINDS.keys().filter(func(id: String) -> bool: return FAUNA_GROUPS[Fauna.KINDS[id]["group"]] == group)
	var here := ids.filter(func(id: String) -> bool: return Place.here.id in Fauna.places(id))
	var today := _wild_today()
	for is_about: bool in [true, false]:
		for id: String in here:
			if (id in today) == is_about:
				listed.append("wild_" + id)
	if group == Group.BIRDS:
		for i in Market.WINGS.GUIDE.BIRD_NAMES.size():
			listed.append("bird_%d" % i)
	elif group == Group.BUGS:
		listed.append_array(Market.WINGS.IDS)
	for id: String in ids:
		if not id in here:
			listed.append("wild_" + id)
	return listed


static func _wild_today() -> Array[String]:
	return Fauna.today(Place.here.id, Session.clock.day, Session.garden.market, Session.today().kind == DayWeather.Kind.STORM)


func _show_animals(move_focus: bool, group: Group) -> void:
	var market := Session.garden.market
	var today := _wild_today()
	for habitat in _animals(group):
		var words := ""
		var picture: Texture2D
		var seen := false
		if habitat.begins_with("wild_"):
			var id := habitat.trim_prefix("wild_")
			seen = market.finds.has(id)
			words = "%s\n%s%s" % [Fauna.KINDS[id]["name"] if seen else "Not photographed yet", Fauna.rarity(id), "  ·  " + ("About today" if id in today else Place.here.title if Place.here.id in Fauna.places(id) else Place.find(Fauna.places(id)[0]).title)]
			picture = ToolIcons.fauna(id)
		else:
			var birds := group == Group.BIRDS
			var i := int(habitat.trim_prefix("bird_")) if birds else Market.WINGS.IDS.find(habitat)
			seen = ((market.birds if birds else market.butterflies) & (1 << i)) != 0
			words = "%s\n%s" % [(Market.WINGS.GUIDE.BIRD_NAMES if birds else Market.WINGS.NAMES)[i], "Recorded" if seen else Market.WINGS.next_visit(i, Session.clock.day, Session.clock.hour, birds, market.gardens)]
			picture = ToolIcons.songbird(i) if birds else ToolIcons.insect(i)
		if not seen:
			picture = ToolIcons.silhouette(picture, SHADOW)
		var tile := _wide_tile(words, picture, _show_visitor.bind(habitat))
		tile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_mark(tile, seen)
		_grid.add_child(tile)
		if habitat == _habitat:
			if move_focus:
				tile.grab_focus()
			else:
				_scroll.ensure_control_visible.call_deferred(tile)
	_show_visitor(_habitat)


## The grounds of this garden where an animal lives, any of which will do.
static func _gates(id: String) -> String:
	var names := PackedStringArray()
	for home: String in Fauna.KINDS[id]["homes"][Place.here.id]:
		var title: String = Place.here.land["grounds"][Fauna.GATED[home]]["name"]
		if not title in names:
			names.append(title)
	return " or ".join(names)


func _show_wild(id: String) -> void:
	var kind: Dictionary = Fauna.KINDS[id]
	var times: int = Session.garden.market.finds.get(id, 0)
	var homes := " and ".join(Fauna.places(id).map(func(place_id: String) -> String: return Place.find(place_id).title))
	_name.text = kind["name"] if times else "Not photographed yet"
	_kind.text = "%s   ·   %s" % [Fauna.rarity(id), homes]
	var seasons := Fauna.seasons_text(id)
	var when := "%s, %s." % [seasons, Fauna.hours_text(id)]
	var open := Session.garden.market.grounds
	var shut := ""
	if Place.here.id in Fauna.places(id) and Fauna.haunts(id, Place.here.id, open).is_empty():
		shut = "To meet it, open %s first.\n\n" % _gates(id)
	if times:
		_facts.text = "%s\n\n%s%s\n\n%s. %s" % [kind["latin"], kind["fact"], " " + kind["more"] if times > 1 else " Meet it on another day to learn more.", kind["where"], when]
	else:
		_facts.text = Controls.fill("%s\n\n%s. %s\n\n%sPress {camera}, get within %d m and center it. Then press {use_tool}." % [Fauna.sentence(kind["clue"]), kind["where"], when, shut, roundi(Fauna.photo_range(id))])
	var is_near := id in _wild_today()
	_record.text = ("Still to photograph" if not times else "Met on 1 day" if times == 1 else "Met on %d days" % times) + ("   ·   About today" if is_near else "")
	_model.mesh = null
	_model.rotation.y = 0.0
	_visitor_model = Node3D.new()
	_model.add_child(_visitor_model)
	var animal := FaunaModel.of(id)
	animal.act = &"look"
	_visitor_model.add_child(animal)
	animal.snap()
	if not times:
		_shadow_visitor()
	var box := animal.bounds()
	var size := 1.0 / maxf(box.size.y, maxf(box.size.x, box.size.z) * 0.75)
	animal.scale = Vector3.ONE * size
	animal.rotation.y = PI - 0.7
	animal.position = -(Basis(Vector3.UP, PI - 0.7) * box.get_center()) * size
	_camera.position = Vector3(0, 0.6, 1.75)
	_camera.rotation.x = -atan2(_camera.position.y, _camera.position.z)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


## What each garden beyond Cottage Hollow has shown so far. See local_finds.gd.
func _show_finds(move_focus: bool) -> void:
	var market := Session.garden.market
	# This garden's own finds come first.
	var ids := Market.LOCAL.FINDS.keys()
	var here := ids.filter(func(id: String) -> bool: return Market.LOCAL.FINDS[id]["place"] == Place.here.id)
	for id: String in here + ids.filter(func(id: String) -> bool: return not id in here):
		var find: Dictionary = Market.LOCAL.FINDS[id]
		var seen := market.finds.has(id)
		var place := Place.find(find["place"])
		var tile := CozyTheme.button("%s\n%s  ·  %s" % [find["name"] if seen else "Not found yet", place.title, _find_time(id)], _show_visitor.bind("find_" + id))
		tile.custom_minimum_size = Vector2(266, 65)
		tile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_font_size_override("font_size", 17)
		tile.icon = ToolIcons.lens(true) if seen else ToolIcons.silhouette(ToolIcons.lens(false), SHADOW)
		_mark(tile, seen)
		tile.focus_entered.connect(_show_visitor.bind("find_" + id))
		_grid.add_child(tile)
		if move_focus and "find_" + id == _habitat:
			tile.grab_focus()
	_show_visitor(_habitat)


static func _find_time(id: String) -> String:
	var find: Dictionary = Market.LOCAL.FINDS[id]
	if not find.has("when"):
		return GardenCalendar.span(find["seasons"])
	return find["when"] + ("" if find["seasons"].is_empty() else ", " + GardenCalendar.span(find["seasons"]).to_lower())


func _show_find(id: String) -> void:
	var find: Dictionary = Market.LOCAL.FINDS[id]
	var place := Place.find(find["place"])
	var times: int = Session.garden.market.finds.get(id, 0)
	_name.text = find["name"] if times else "Not found yet"
	_kind.text = "%s   ·   %s" % [place.title, _find_time(id)]
	_facts.text = find["fact"] + ("\n\n" + Market.LOCAL.MORE[id] if times > 1 else "") if times else "%s.\n\n%s" % [find["clue"], find.get("how", "Every garden beyond Cottage Hollow has one thing to find each morning. Once you have been there, the Mole Road shares its news.")]
	_record.text = "Still to discover" if not times else ("Found once" if times == 1 else "Found %d times" % times)
	_model.mesh = null
	_model.rotation.y = 0.0
	_visitor_model = Node3D.new()
	_model.add_child(_visitor_model)
	if times:
		_visitor_model.add_child(preload("res://src/world/find_model.gd").build(id))
		_visitor_model.position.y = -0.3
	else:
		var lens := Sprite3D.new()
		lens.texture = ToolIcons.silhouette(ToolIcons.lens(false), SHADOW)
		lens.pixel_size = 0.011
		_visitor_model.add_child(lens)
	# Pool animals are small beside their pool, so look at them from nearer by.
	var is_near: bool = times > 0 and find.get("where") == "pool"
	if is_near:
		_visitor_model.position.y = -0.12
	_camera.position = Vector3(0, 0.8, 1.2) if is_near else Vector3(0, 0.85, 1.95)
	_camera.rotation.x = -atan2(_camera.position.y, _camera.position.z)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


func _show_clover() -> void:
	var market := Session.garden.market
	_name.text = "Clover"
	_kind.text = "Bluebird   ·   " + Market.BOND_NAMES[market.bond()]
	_facts.text = "Plant, water, prune or pick something to meet Clover." if market.clover_days == 0 else "Clover can follow the last gardener to tend a bed or wait on her perch."
	_facts.text += " She finds seeds every third gardening day. Best friends get an extra seed."
	var days := market.clover_days
	var next := 3 - days % 3
	_record.text = "%d %s together. Next find in %d gardening %s." % [
		days, "day" if days == 1 else "days", next, "day" if next == 1 else "days"]
	_model.mesh = null
	_model.rotation.y = -0.48
	_visitor_model = CLOVER.new()
	_model.add_child(_visitor_model)
	_visitor_model.position.y = -0.32
	_camera.position = Vector3(0, 0.29, 1.05)
	_camera.rotation.x = -atan2(_camera.position.y, _camera.position.z)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


func _show_pet(id: String) -> void:
	var pet: Dictionary = PETS[id]
	_name.text = pet.name
	_kind.text = pet.kind
	_facts.text = Controls.fill(pet.facts)
	var step := Session.garden.market.bond(id)
	_record.text = "%s   ·   Friendship %d of %d" % [Market.BOND_NAMES[step], step, Market.BEST]
	if not Session.garden.market.has_companion(id):
		_facts.text = Session.garden.market.where_the_duck_is() if id == "puddle" and Session.garden.market.is_duck_waiting() else pet.clue
		_record.text = "Still to meet"
	_model.mesh = null
	_model.rotation.y = PI - 0.42
	var animal: PetModel = JuniorModel.new() if id == "junior" else TurtleModel.new() if id == "pebble" else HazelModel.new() if id == "hazel" else DuckModel.new() if id == "puddle" else ZenModel.new()
	_visitor_model = animal
	animal.pose = PetModel.Pose.SIT
	_model.add_child(animal)
	animal.snap()
	animal.scale = Vector3.ONE * float(pet.scale)
	animal.position.y = -0.32
	_camera.position = Vector3(0, 0.29, 1.35)
	_camera.rotation.x = -atan2(_camera.position.y, _camera.position.z)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


func _show_butterfly(index: int) -> void:
	var visit := Market.WINGS.next_visit(index, Session.clock.day, Session.clock.hour, false, Session.garden.market.gardens)
	_name.text = Market.WINGS.NAMES[index]
	_kind.text = "%s   ·   7 AM to 6 PM" % visit
	_facts.text = Market.WINGS.GUIDE.BUG_SCIENTIFIC[index] + "\n\n" + _where_to_look(index, false) + " Your first bug photo unlocks a free sanctuary."
	var seen := (Session.garden.market.butterflies & (1 << index)) != 0
	_record.text = "In your journal" if seen else "Still to discover"
	_model.mesh = null
	_model.rotation.y = 1.32 if Market.WINGS.is_bee(index) else PI
	_insect_kind = FLIGHT.kind_of(index)
	_visitor_model = FLIGHT.butterfly(_model, index)
	if not seen:
		_shadow_visitor()
	_camera.position = Vector3(0, 0.21, 0.31) if Market.WINGS.is_bee(index) else Vector3(0, 0.62, 0.40)
	_camera.rotation.x = -atan2(_camera.position.y, _camera.position.z)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


func _where_to_look(index: int, is_bird: bool) -> String:
	var title: String = Market.WINGS.GUIDE.BIRD_NAMES[index] if is_bird else Market.WINGS.NAMES[index]
	var where := "on low branches and rocks" if is_bird else "among wildflowers and blooming beds"
	return Controls.fill("Lives in %s. Look %s. Use {camera} and center it within %d m. Press {use_tool} to take a photo." % [
		Market.WINGS.HOMES.homes_of(title), where, Market.WINGS.photo_range(is_bird)])


func _show_bird(index: int) -> void:
	_name.text = Market.WINGS.GUIDE.BIRD_NAMES[index]
	_kind.text = "%s   ·   6–7 AM or 6–9 PM" % Market.WINGS.next_visit(index, Session.clock.day, Session.clock.hour, true, Session.garden.market.gardens)
	_facts.text = Market.WINGS.GUIDE.BIRD_SCIENTIFIC[index] + "\n\n" + _where_to_look(index, true)
	var seen := (Session.garden.market.birds & (1 << index)) != 0
	_record.text = "In your journal" if seen else "Still to discover"
	_model.mesh = null
	_model.rotation.y = 2.48
	var bird := Robin.new()
	bird.species = index
	_model.add_child(bird)
	_visitor_model = bird
	_seat_bird(bird)
	if not seen:
		_shadow_visitor()
	_camera.position = Vector3(0, 0.36, 1.26)
	_camera.rotation.x = -atan2(_camera.position.y, _camera.position.z)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


## A jay is twice as tall as a wren, and both fill the picture.
func _seat_bird(bird: Robin) -> void:
	bird.position.y = -0.32
	bird.scale = Vector3.ONE * BIRD_TALL / bird.model.tall()


func _show_visitor(habitat: String) -> void:
	if _visitor_model and habitat == _habitat:
		return
	if _visitor_model:
		_visitor_model.queue_free()
	_habitat = habitat
	_companions.visible = habitat in Market.COMPANIONS
	if habitat.begins_with("bird_"):
		_show_bird(habitat.trim_prefix("bird_").to_int())
		return
	if habitat.begins_with("wild_"):
		_show_wild(habitat.trim_prefix("wild_"))
		return
	if habitat.begins_with("find_"):
		_show_find(habitat.trim_prefix("find_"))
		return
	var index := Market.WINGS.IDS.find(habitat)
	if index >= 0:
		_show_butterfly(index)
		return
	if habitat == "clover":
		_show_clover()
		return
	if habitat in PETS:
		_show_pet(habitat)
		return
	var bee := habitat == "bee_hotel"
	var seen := Session.garden.market.visits.has(habitat)
	_name.text = Market.VISITOR_NAMES[habitat]
	_kind.text = "In your journal" if Session.garden.market.portraits.has(habitat) else Controls.fill("{camera}   Photograph within %d m" % Market.WINGS.photo_range(habitat == "birdhouse"))
	match habitat:
		"bee_hotel":
			_facts.text = "Build a bee hotel. Bees set one extra fruit on uncovered crops like cucumbers. With two kinds of flower in bloom close by, fruit can grow bigger too."
		"butterfly_dish":
			_facts.text = "Butterflies sip minerals from damp sand. Build a butterfly dish and keep a plant in bloom."
		"ladybug_logs":
			_facts.text = "Ladybugs tuck themselves into bark. Build ladybug logs and look for a spotted back on the top log."
		"pond":
			_facts.text = "Build a lily pond from the Beds group. Leave it uncovered and look on the stones above 50°F, even in the rain."
		"birdhouse":
			_facts.text = "Build a birdhouse. Watch the perch from a few steps away in daylight, even in winter."
	if habitat in ["bee_hotel", "butterfly_dish", "ladybug_logs"]:
		_facts.text += "\n\nLook on a dry, calm day above 55°F."
	else:
		_facts.text += "\n\nStay in during storms and hail."
	var gift := Species.find(Market.VISITOR_GIFTS[habitat])
	_record.text = ("Pip sent %s." if seen else "First visit earns %s.") % gift.starts_text(gift.packet_seeds)
	_model.mesh = null
	_model.rotation.y = 2.45
	if bee:
		var jars := Session.garden.market.jars
		var varieties := PackedStringArray()
		for flavor: String in Market.HONEY:
			if jars.has(flavor):
				varieties.append(Market.HONEY[flavor].name.trim_suffix(" honey"))
		_facts.text += "\n\nA beehive's bees help crops too, and make seasonal honey."
		if not varieties.is_empty():
			_record.text = "Bottled %d/4   ·   %s" % [varieties.size(), ", ".join(varieties)]
	match habitat:
		"birdhouse":
			_visitor_model = Robin.new()
			_model.add_child(_visitor_model)
			_seat_bird(_visitor_model)
			_camera.position = Vector3(0, 0.36, 1.26)
		"pond", "ladybug_logs":
			var frog := habitat == "pond"
			_visitor_model = GardenKit.part(_model, VISITORS.FROG if frog else VISITORS.LADYBUG, GardenKit.Finish.WILDLIFE, Color.WHITE)
			_visitor_model.position.y = -0.24 if frog else -0.08
			_model.rotation.y = -0.5
			_camera.position = Vector3(0, 0.35, 1.08) if frog else Vector3(0, 0.42, 0.45)
		_:
			_insect_kind = FLIGHT.Kind.BEE if bee else FLIGHT.Kind.BUTTERFLY
			_visitor_model = VISITORS.flier(_model, bee)
			_camera.position = Vector3(0, 0.19, 0.39) if bee else Vector3(0, 0.38, 0.43)
	if not Session.garden.market.portraits.has(habitat):
		_shadow_visitor()
	_camera.rotation.x = -atan2(_camera.position.y, _camera.position.z)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


func _belongs(species: Species, page: int) -> bool:
	var market := Session.garden.market
	match page:
		SUGGESTED:
			return market.seeds.get(species.id, 0) > 0 or _belongs(species, 1)
		ALL:
			return true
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
	var picture := TextureRect.new()
	picture.texture = ToolIcons.plant(species)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	picture.grow_horizontal = Control.GROW_DIRECTION_BOTH
	# Records have a second line under the name, so their pictures sit higher.
	picture.offset_top = 6.0 if _page == RECORDS else ICON_TOP
	tile.add_child(picture)
	tile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tile.add_theme_font_size_override("font_size", 16)
	tile.add_theme_constant_override("line_spacing", -4)
	var paper := CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 6, Color("f4e9d7"))
	var lit := CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 6)
	# The name keeps to the room under the picture.
	for box: StyleBoxTexture in [paper, lit]:
		box.content_margin_top = 49.0
	tile.add_theme_stylebox_override("hover", lit)
	tile.set_meta("paper", paper)
	for state: String in ["normal", "pressed"]:
		tile.add_theme_stylebox_override(state, paper)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		tile.add_theme_color_override(state, CozyTheme.INK)
	var seeds: int = market.seeds.get(species.id, 0)
	tile.text = Species.capitalized(species.title)
	var tier := market.size_tier(species)
	if _page == RECORDS:
		tile.text += "\n" + (CropSize.text(species, market.sizes[species.id]) if market.sizes.has(species.id) else "–")
	if tier != CropSize.Tier.NONE:
		var medal := TextureRect.new()
		medal.texture = ToolIcons.medal(tier, 30)
		_put_in_corner(tile, medal)
	elif _page == RECORDS:
		pass
	elif _page == SUGGESTED and seeds > 0:
		var count := CozyTheme.heading(str(seeds), 18)
		count.add_theme_color_override("font_color", CozyTheme.LEAF)
		_put_in_corner(tile, count)
	elif not market.is_unlocked(species) and seeds == 0:
		picture.modulate.a = 0.6
		var lock := TextureRect.new()
		lock.texture = ToolIcons.lock()
		_put_in_corner(tile, lock)
	elif market.harvested.get(species.id, 0) > 0:
		var corner := Label.new()
		corner.text = "✓"
		corner.add_theme_font_size_override("font_size", 16)
		corner.add_theme_color_override("font_color", CozyTheme.LEAF)
		_put_in_corner(tile, corner)
	# Arrow keys leaf through the pictures without choosing anything.
	tile.focus_entered.connect(_pick.bind(species))
	return tile


## Green is for buttons and open pages. What was found gets a tick instead.
static func _mark(tile: Button, is_found: bool) -> void:
	CozyTheme.secondary(tile)
	tile.add_theme_stylebox_override("pressed", CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 12))
	tile.add_theme_color_override("font_pressed_color", CozyTheme.INK)
	if is_found:
		var tick := Label.new()
		tick.text = "✓"
		tick.add_theme_font_size_override("font_size", 18)
		tick.add_theme_color_override("font_color", CozyTheme.LEAF)
		_put_in_corner(tile, tick)


static func _put_in_corner(tile: Button, mark: Control) -> void:
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	mark.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	mark.offset_right = -10.0
	mark.offset_top = 5.0
	tile.add_child(mark)


func _toggle_notes() -> void:
	_expanded = not _expanded
	_show_notes()
	details_scroll.scroll_vertical = 0


func fold_notes() -> bool:
	if not visible or not _expanded or not _notes.visible:
		return false
	_toggle_notes()
	_notes.grab_focus()
	return true


func _show_notes() -> void:
	_notes.visible = _page != RECORDS
	_notes.text = "Fold growing notes" if _expanded else "Growing notes"
	_facts.visible = _expanded or _page == RECORDS
	_preview.visible = not _expanded


func _pick(species: Species) -> void:
	if is_instance_valid(_selected_tile) and _selected_tile.has_meta("paper"):
		_selected_tile.add_theme_stylebox_override("normal", _selected_tile.get_meta("paper"))
	if _species != species:
		_expanded = false
		details_scroll.scroll_vertical = 0
	_selected_tile = get_viewport().gui_get_focus_owner()
	_species = species
	_show_details()


func _show_details() -> void:
	var market := Session.garden.market
	var species := _species
	_show_notes()
	if is_instance_valid(_selected_tile) and _selected_tile.has_meta("paper"):
		var marked := CozyTheme.painted(CozyTheme.Art.STITCH, 6, Color("e5edca"))
		marked.content_margin_top = 49
		_selected_tile.add_theme_stylebox_override("normal", marked)
		_reveal_tile.call_deferred(_selected_tile)
	_name.text = Species.capitalized(species.title)
	_kind.text = "%s, grown from %s" % [species.tier.capitalize(), "seed" if species.start == "seed" else species.starts_noun(2)]
	_facts.text = GardenWords.facts(species)
	var grown: int = market.harvested.get(species.id, 0)
	_record.text = "Not grown yet." if grown == 0 else "%d harvested so far. Your best was %s." % [grown, GardenWords.quality_word(market.best.get(species.id, 0.5))]
	if market.sizes.has(species.id):
		_record.text += " The biggest %s: %s." % [species.size_of, CropSize.text(species, market.sizes[species.id])]
	var seeds: int = market.seeds.get(species.id, 0)
	if _page != RECORDS:
		_facts.text = _kind.text + "\n" + _facts.text
		var season := "Grow under heated glass" if Climate.here().needs_glass(species) else GardenWords.planting_time(species)
		_kind.text = "%s · %s apart" % [season, species.spacing_text()]
		if _page == SUGGESTED:
			_kind.text = ("In your seed box" if seeds else "In season at Pip’s") + " · %s apart\n%s" % [species.spacing_text(), season]
	_plant.disabled = seeds == 0
	if seeds > 0:
		_plant.text = "Equip %s" % species.starts_name()
		_record.text = "%d left  ·  %s" % [seeds, _record.text]
	elif market.is_unlocked(species):
		_plant.text = "At the seed stall, %d coins" % species.packet_price
	else:
		_plant.text = "Not for sale yet"
		_record.text = GardenWords.unlock_text(market, species) + (" " + _record.text if grown else "")
	if _page == RECORDS:
		_show_record_details(species)
	var look := {"size": 1.0, "fruit": 1.0 if species.has_flowers else -1.0, "bare": false}
	_model.mesh = PlantShapes.mesh_for(species, look, 1)
	_look_at_plant(species, look)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


func _reveal_tile(tile: Control) -> void:
	if is_instance_valid(tile) and tile.is_visible_in_tree() and tile == _selected_tile:
		_scroll.ensure_control_visible(tile)


func _look_at_plant(species: Species, look: Dictionary) -> void:
	var tall := PlantShapes.height_of(species, look)
	_look_at_model(tall, maxf(tall * 1.05, PlantShapes.radius_of(species, look) * 1.7) + 0.3)


func _look_at_model(tall: float, reach: float) -> void:
	_camera.position = Vector3(0.0, tall * 0.5 + reach * 0.42, reach * 1.55)
	_camera.rotation = Vector3(-atan2(_camera.position.y - tall * 0.48, _camera.position.z), 0.0, 0.0)


func _on_plant() -> void:
	chosen.emit(_variety.packet if _page == SAVED else _species.id)


func _match_screen() -> void:
	var scale := maxf(get_viewport().get_final_transform().get_scale().x, 1.0)
	var pixels := Vector2i((Vector2(PREVIEW) * scale).round())
	if _viewport.size != pixels:
		_viewport.size = pixels


func _make_preview() -> Control:
	var frame := TextureRect.new()
	frame.custom_minimum_size = Vector2(PREVIEW)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.size = PREVIEW
	# The page is drawn larger on big screens, so the picture is drawn with as many pixels.
	frame.draw.connect(_match_screen)
	get_viewport().size_changed.connect(_match_screen)
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	frame.add_child(_viewport)
	frame.texture = _viewport.get_texture()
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

