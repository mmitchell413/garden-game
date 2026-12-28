extends Node
## The developers' gallery: everything the game is made of, in one place. Opened from the main
## menu while running from the project, or directly by running gallery.tscn. This folder is left
## out of every release (see exclude_filter in export_presets.cfg).
##
## Exhibits are built by the game's own code, so what stands here is what players see. To add
## something new, add it to the catalog of its section. Model files, icons and sounds are found
## by themselves.

const Exhibit := preload("res://tools/gallery/exhibit.gd")
const Stage := preload("res://tools/gallery/stage.gd")
const Eye := preload("res://tools/gallery/eye.gd")
const Live := preload("res://tools/gallery/live.gd")
const Sandbox := preload("res://tools/gallery/sandbox.gd")
const Ui := preload("res://tools/gallery/controls.gd")
const Creatures := preload("res://tools/gallery/creatures.gd")
const Places := preload("res://tools/gallery/plants_and_places.gd")
const Effects := preload("res://tools/gallery/effects.gd")
const ModelFiles := preload("res://tools/gallery/model_files.gd")
const Pages := preload("res://tools/gallery/pages.gd")
const DevNotes := preload("res://tools/devnotes/devnotes.gd")

enum Kind { HALL, PAGE, PARTS, LIVE, SCREENS }
## Name -> what kind of section it is, where its contents come from, and what it is for.
static var SECTIONS: Dictionary[String, Array] = {
	"Gnomes": [Kind.HALL, Creatures.gnomes, "Players and neighbors, every outfit, and each way they move."],
	"Tools": [Kind.HALL, Creatures.tools, "Tools, materials, resource nodes, honey and dishes."],
	"Plants": [Kind.HALL, Places.plants, "All plants, with sliders for growth, fruit and trouble."],
	"Wildlife": [Kind.HALL, Creatures.wildlife, "Clover, visitors, birds, insects and fish, moving."],
	"Finds": [Kind.HALL, Creatures.finds, "Morning finds and what stands in the bigger gardens."],
	"Pieces": [Kind.HALL, Places.pieces, "Everything that can be built on the lawn."],
	"Places": [Kind.HALL, Places.places, "Homes, stalls, gates, lanterns and trees."],
	"Effects": [Kind.HALL, Effects.all, "Bursts, water, glows and rings. For rain, snow and storms use the weather on the right."],
	"Model files": [Kind.HALL, ModelFiles.all, "Every .glb in the project, painted as the game paints its folder."],
	"Inventory": [Kind.PAGE, Pages.inventory, "Everything that can be owned, with its id and price."],
	"Icons": [Kind.PAGE, Pages.icons, "Every icon, sprite and picture."],
	"Sounds": [Kind.PAGE, Pages.sounds, "Click to play. Click a tune or loop again to stop it."],
	"Menu parts": [Kind.PARTS, Pages.menu_parts, "What menus are built from."],
	"Gardens": [Kind.LIVE, Callable(), "The six real gardens, with a full lawn. Nothing here is saved."],
	"Screens": [Kind.SCREENS, Callable(), "Every page and card of the game, over a full purse."],
}
const FIRST := "Gnomes"
const LEFT := 330.0
const RIGHT := 330.0
const TILE := Vector2(216.0, 0.0)
const HELP := {
	Kind.HALL: "Right-drag turn  ·  Wheel zoom  ·  WASD move  ·  R F up, down  ·  Click choose  ·  Q E previous, next  ·  Space pause  ·  H panels",
	Kind.PAGE: "Wheel scroll  ·  Search to narrow it down  ·  H hide panels",
	Kind.PARTS: "H hide panels",
	Kind.LIVE: "Right-drag turn  ·  Wheel zoom  ·  WASD move  ·  Shift faster  ·  R F up, down  ·  Space pause  ·  H hide panels",
	Kind.SCREENS: "Click a screen to open it  ·  Esc closes it again",
}
## How many of the first exhibits to look at when a section opens.
const IN_VIEW := 5

var stage := Stage.new()
var eye := Eye.new()
var section := ""
var chosen: Exhibit

var _sandbox := Sandbox.new()
var _live: Live
var _screen := CanvasLayer.new()
var _panels := Control.new()
var _tabs: Dictionary[String, Button] = {}
var _about: Label
var _search := LineEdit.new()
var _everywhere: CheckBox
var _tree := Tree.new()
var _side := VBoxContainer.new()
var _details := VBoxContainer.new()
var _hall_controls := VBoxContainer.new()
var _page := ScrollContainer.new()
var _page_box := VBoxContainer.new()
var _page_back := ColorRect.new()
var _busy := Label.new()
var _hour: HSlider
var _all_alike: CheckBox
var _outline := MeshInstance3D.new()
## What each hall section holds, made once.
var _catalogs: Dictionary[String, Array] = {}
var _items: Dictionary[Exhibit, TreeItem] = {}
var _time_passes := false
var _loading := false
var _speed := 1.0
var _is_paused := false
var _wait := 0.0
var _season := 0
var _day := 14
var _help := Label.new()
var _is_framing := false
## The name of whatever the mouse points at in the hall.
var _pointer := Label.new()


func _ready() -> void:
	_sandbox.open()
	Session.clock.hour = 11.0
	_match_day()
	add_child(stage)
	add_child(eye)
	add_child(_outline)
	_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.placed.connect(_on_placed)
	add_child(_screen)
	_make_page()
	_make_panels()
	eye.make_current()
	Controls.mouse_mode = Input.MOUSE_MODE_VISIBLE
	open(FIRST)
	if get_parent() == get_tree().root:
		DevNotes.attach(get_tree())


func _exit_tree() -> void:
	Pages.hush()
	_sandbox.close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		get_tree().quit()


func leave() -> void:
	get_tree().change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))


func _process(delta: float) -> void:
	# The gallery keeps its own time. The game's clock only runs during a walk.
	Session.is_talking = not (_live and _live.is_walking() and not _live.hud.is_card_open())
	if _time_passes and Session.is_talking:
		Session.clock.hour += delta * 0.5
		if Session.clock.hour >= DayClock.DAY_END_HOUR:
			Session.clock.hour = DayClock.DAY_START_HOUR
	if not is_equal_approx(_hour.value, Session.clock.hour):
		_hour.set_value_no_signal(Session.clock.hour)
		_hour.value_changed.emit(Session.clock.hour)
	if _wait > 0.0:
		_wait -= delta / maxf(Engine.time_scale, 0.001)
		if _wait <= 0.0:
			_refill()
	_busy.text = _news()
	_draw_outline()


## What to say at the top of the screen, if anything.
func _news() -> String:
	if _loading:
		return "Growing the garden..."
	if _is_paused:
		return "Paused  ·  Space goes on"
	if SECTIONS[section][0] == Kind.HALL:
		if stage.exhibits.is_empty():
			return "Nothing here fits “%s”" % _search.text
		if not stage.is_done():
			return "Setting out %d of %d" % [stage.next, stage.exhibits.size()]
	var tune := Pages.playing()
	return "Playing %s" % tune if tune != "" else ""


# --- Sections ----------------------------------------------------------------------------

func open(name: String) -> void:
	if section == name:
		return
	section = name
	_pause(false)
	_pointer.hide()
	for other in _tabs:
		_tabs[other].set_pressed_no_signal(other == name)
	_about.text = SECTIONS[name][2]
	_search.text = ""
	_wait = 0.0
	Pages.hush()
	choose(null)
	_show_kind(SECTIONS[name][0])


func _show_kind(kind: Kind) -> void:
	var needs_garden := kind in [Kind.LIVE, Kind.SCREENS]
	var is_flat := kind in [Kind.PAGE, Kind.PARTS]
	_help.text = HELP[kind]
	_help.reset_size()
	_page.visible = is_flat
	_page_back.visible = is_flat
	_hall_controls.visible = kind == Kind.HALL
	_everywhere.visible = kind == Kind.HALL
	_tree.visible = kind != Kind.PARTS
	_search.visible = kind in [Kind.HALL, Kind.PAGE]
	stage.clear()
	if needs_garden:
		await _enter_garden()
	else:
		_leave_garden()
	_refill()


func _enter_garden() -> void:
	if _live:
		return
	if stage.is_inside_tree():
		remove_child(stage)
	_loading = true
	await get_tree().process_frame
	await get_tree().process_frame
	# Somebody may have clicked on by then.
	if not SECTIONS[section][0] in [Kind.LIVE, Kind.SCREENS] or _live:
		_loading = false
		return
	_live = Live.new()
	add_child(_live)
	_live.build(_screen)
	_live.walk_ended.connect(_on_walk_ended)
	_loading = false
	eye.make_current()
	_go_to(Vector3.ZERO)


func _leave_garden() -> void:
	if _live:
		_live.stop_walking()
		_live.queue_free()
		remove_child(_live)
		_live = null
	if not stage.is_inside_tree():
		add_child(stage)
	_loading = false
	eye.make_current()


func catalog(name: String) -> Array[Exhibit]:
	if not _catalogs.has(name):
		_catalogs[name] = SECTIONS[name][1].call()
	return _catalogs[name]


## Everything that fits the words in the search field, in this section or in all of them.
func _matching() -> Array[Exhibit]:
	var words := _search.text.strip_edges().to_lower()
	var found: Array[Exhibit] = []
	if not (_everywhere.button_pressed and words != ""):
		found.assign(catalog(section).filter(func(exhibit: Exhibit) -> bool: return exhibit.matches(words)))
		return found
	for name in SECTIONS:
		if SECTIONS[name][0] == Kind.HALL:
			for exhibit: Exhibit in catalog(name):
				if exhibit.matches(words):
					found.append(exhibit)
	return found


## Sets out this section again, after a search or a change that moves everything.
func _refill() -> void:
	_tree.clear()
	_items.clear()
	choose(null)
	match SECTIONS[section][0]:
		Kind.HALL:
			var found := _matching()
			stage.is_mixed = _search.text.strip_edges() != ""
			stage.show_section(found)
			_list_exhibits(found)
			_look_at_start()
		Kind.PAGE:
			_fill_page()
		Kind.PARTS:
			MenuParts.clear(_page_box)
			_page_box.add_child(SECTIONS[section][1].call())
		Kind.LIVE:
			_list_gardens()
		Kind.SCREENS:
			_list_screens()


func _look_at_start() -> void:
	_is_framing = true
	eye.turn = 0.0
	eye.tilt = 0.5


## Steps back just far enough to see the first few exhibits, whatever their size.
func _frame_first() -> void:
	var all := Stage.outline(stage.exhibits[0])
	for exhibit in stage.exhibits.slice(0, IN_VIEW):
		if exhibit.holder and (stage.is_mixed or exhibit.group == stage.exhibits[0].group):
			all = all.merge(Stage.outline(exhibit))
	# Leaves room for the name of the group, on the left.
	if not stage.is_mixed:
		all = all.expand(Vector3(-1.2 - stage.exhibits[0].group.length() * 0.24, 0.0, all.end.z))
	eye.focus = Vector3(all.get_center().x, all.size.y * 0.35, all.get_center().z if stage.is_mixed else all.end.z)
	eye.distance = clampf(maxf(all.size.x + 0.5, all.size.y * 1.3) / 0.8, 4.0, 60.0)
	eye.snap()


func _root() -> TreeItem:
	return _tree.get_root() if _tree.get_root() else _tree.create_item()


func _branch(title: String) -> TreeItem:
	var item := _tree.create_item(_root())
	item.set_text(0, title)
	item.set_custom_font(0, CozyTheme.strong_font())
	return item


## A line in the list that does something when it is clicked.
func _leaf(parent: TreeItem, title: String, action: Callable) -> TreeItem:
	var item := _tree.create_item(parent)
	item.set_text(0, title)
	item.set_metadata(0, action)
	return item


func _list_exhibits(exhibits: Array[Exhibit]) -> void:
	var groups: Dictionary[String, TreeItem] = {}
	for exhibit in exhibits:
		if not groups.has(exhibit.group):
			groups[exhibit.group] = _branch(exhibit.group)
		_items[exhibit] = _leaf(groups[exhibit.group], exhibit.title, func() -> void:
			choose(exhibit)
			look_at(exhibit))
	for group in groups:
		groups[group].set_text(0, "%s (%d)" % [group, groups[group].get_child_count()])
		groups[group].collapsed = exhibits.size() > 40


func _list_gardens() -> void:
	if not _live:
		return
	var gardens := _branch("Gardens")
	for place in Place.all():
		_leaf(gardens, place.title, _travel.bind(place))
	var spots := _branch("Go to, in %s" % Place.here.title)
	for spot in _live.bookmarks():
		_leaf(spots, spot[0], _go_to.bind(spot[1]))


func _travel(place: Place) -> void:
	_loading = true
	await get_tree().process_frame
	await get_tree().process_frame
	_sandbox.travel(place)
	# The world builds the new land at the end of this frame.
	await get_tree().process_frame
	_loading = false
	if _live:
		_go_to(Vector3.ZERO)
		_refill()


func _go_to(at: Vector3) -> void:
	var is_inside := at.y < -10.0
	if is_inside:
		_live.furnish_rooms()
	eye.focus = at + Vector3.UP * (0.0 if is_inside else 1.0)
	eye.distance = 3.0 if is_inside else 13.0
	eye.tilt = 0.25 if is_inside else 0.4
	eye.turn = 0.0
	eye.snap()


func _list_screens() -> void:
	if not _live:
		return
	for id: String in GardenMenu.SECTIONS:
		var branch := _branch(GardenMenu.SECTIONS[id][0])
		for page: String in GardenMenu.SECTIONS[id][2]:
			_leaf(branch, GardenMenu.SECTIONS[id][2][page], _show_card.bind(func(hud: Hud) -> void: hud.open_menu(id, page)))
	var stalls := _branch("At the stalls")
	for neighbor in Neighbor.all():
		_leaf(stalls, "Talking to " + neighbor.title, _show_card.bind(func(hud: Hud) -> void: hud._open_talk(neighbor.id)))
		_leaf(stalls, neighbor.title, _show_card.bind(func(hud: Hud) -> void: hud._open_stall(neighbor.id)))
	var others := _branch("In the garden")
	_leaf(others, "Mailbox", _show_card.bind(func(hud: Hud) -> void: hud._open_mail()))
	_leaf(others, "Mole Road", _show_card.bind(func(hud: Hud) -> void: hud._open_travel()))
	_leaf(others, "Playing, with the HUD", _walk)
	_leaf(others, "Build mode", func() -> void:
		_walk()
		_live.world.own_gnome().builder.open_with("bench"))
	_leaf(others, "Camera", func() -> void:
		_walk()
		_live.take_photos())


func _show_card(open_it: Callable) -> void:
	_pause(false)
	_panels.visible = false
	_live.show_card(open_it)


func _walk() -> void:
	_pause(false)
	_panels.visible = false
	_live.walk()


func _on_walk_ended() -> void:
	_panels.visible = true
	eye.make_current()
	_tree.deselect_all()


# --- One exhibit -------------------------------------------------------------------------

func _on_placed(exhibit: Exhibit) -> void:
	if _is_framing:
		_frame_first()
		_is_framing = stage.next < IN_VIEW - 1
	# It was chosen from the list before it had been built.
	if exhibit == chosen:
		look_at(exhibit)


func choose(exhibit: Exhibit) -> void:
	chosen = exhibit
	stage.watched = exhibit
	if exhibit:
		_is_framing = false
	MenuParts.clear(_details)
	if not exhibit:
		return
	Ui.title(_details, exhibit.title)
	Ui.note(_details, "%s\n%s" % [exhibit.group, exhibit.note])
	var buttons := HFlowContainer.new()
	_details.add_child(buttons)
	for action in exhibit.actions:
		Ui.button(buttons, action[0], func() -> void:
			for one in _alike(exhibit):
				for its in one.actions:
					if its[0] == action[0]:
						its[1].call(one.node))
	for i in exhibit.choices.size():
		var choice := exhibit.choices[i]
		Ui.options(_details, choice[0], choice[1], choice[2], func(index: int) -> void:
			_change(exhibit, "choices", choice[0], 2, 3, index, choice[1].size() - 1))
	for i in exhibit.sliders.size():
		var line := exhibit.sliders[i]
		Ui.slider(_details, line[0], line[1], line[2], line[3], func(value: float) -> void:
			_change(exhibit, "sliders", line[0], 3, 4, value, INF))
	if exhibit.actions.size() + exhibit.choices.size() + exhibit.sliders.size() > 0:
		_all_alike = Ui.check(_details, "Change all that are shown", _all_alike and _all_alike.button_pressed, func(_on: bool) -> void: pass)
	if _items.has(exhibit) and _tree.get_selected() != _items[exhibit]:
		_items[exhibit].uncollapse_tree()
		_items[exhibit].select(0)
		_tree.scroll_to_item(_items[exhibit])


## The chosen exhibit, or everything in the hall when changes are for all.
func _alike(exhibit: Exhibit) -> Array[Exhibit]:
	var found: Array[Exhibit] = []
	for one in stage.exhibits:
		if one.node and (one == exhibit or _all_alike.button_pressed):
			found.append(one)
	return found


func _change(exhibit: Exhibit, list: String, label: String, value_at: int, call_at: int, value: Variant, last: float) -> void:
	for one in _alike(exhibit):
		for line: Array in one.get(list):
			if line[0] != label or (last < INF and line[1].size() - 1 < last and value > line[1].size() - 1):
				continue
			line[value_at] = value
			line[call_at].call(one.node, value)


func look_at(exhibit: Exhibit) -> void:
	if not exhibit.holder:
		return
	var middle := exhibit.holder.position + exhibit.box.get_center()
	var size := maxf(exhibit.box.size[exhibit.box.size.max_axis_index()], exhibit.reach * 1.3)
	eye.look_at_thing(middle, size)
	eye.turn = 0.0
	eye.tilt = clampf(eye.tilt, 0.1, 0.4)


func _step(by: int) -> void:
	if stage.exhibits.is_empty():
		return
	var at := stage.exhibits.find(chosen)
	var next := stage.exhibits[posmod(at + by, stage.exhibits.size()) if at >= 0 else 0]
	choose(next)
	look_at(next)


func _draw_outline() -> void:
	var is_on := chosen != null and chosen.holder != null and stage.is_inside_tree() and _panels.visible
	_outline.visible = is_on
	if not is_on:
		return
	var box := Stage.outline(chosen)
	if not _outline.mesh:
		var frame := ImmediateMesh.new()
		var ink := StandardMaterial3D.new()
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.albedo_color = Palette.MUSTARD
		frame.surface_begin(Mesh.PRIMITIVE_LINES, ink)
		for i in 8:
			for axis in 3:
				if not i & (1 << axis):
					for end: int in [i, i | (1 << axis)]:
						frame.surface_add_vertex(Vector3(end & 1, (end >> 1) & 1, (end >> 2) & 1))
		frame.surface_end()
		_outline.mesh = frame
	_outline.position = box.position
	_outline.scale = box.size.max(Vector3.ONE * 0.001)


# --- Flat pages --------------------------------------------------------------------------

func _make_page() -> void:
	_page_back.color = Color("cfe0c4")
	_page_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_page_back)
	_page.theme = Ui.theme()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.offset_left = LEFT + 36.0
	_page.offset_right = -RIGHT - 36.0
	_page.offset_top = 14.0
	_page.offset_bottom = -52.0
	_page.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_box.add_theme_constant_override("separation", 8)
	_page.add_child(_page_box)
	_screen.add_child(_page)


func _fill_page() -> void:
	MenuParts.clear(_page_box)
	_page.scroll_vertical = 0
	var words := _search.text.strip_edges().to_lower()
	var flow: HFlowContainer
	var group := ""
	var count := 0
	for tile: Dictionary in SECTIONS[section][1].call():
		if words != "" and not words in ("%s %s %s" % [tile.title, tile.group, tile.note]).to_lower():
			continue
		if tile.group != group:
			group = tile.group
			var heading := Ui.title(_page_box, group)
			_leaf(_root(), group, func() -> void: _page.scroll_vertical = int(heading.position.y))
			flow = HFlowContainer.new()
			_page_box.add_child(flow)
		flow.add_child(_make_tile(tile))
		count += 1
	if count == 0:
		Ui.note(_page_box, "Nothing here fits “%s”." % _search.text)


func _make_tile(tile: Dictionary) -> Control:
	var paper := PanelContainer.new()
	paper.custom_minimum_size = TILE
	paper.size_flags_vertical = Control.SIZE_FILL
	var rows := VBoxContainer.new()
	paper.add_child(rows)
	if tile.picture:
		var picture := TextureRect.new()
		picture.texture = tile.picture
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(0.0, clampf(tile.picture.get_height(), 40.0, 120.0))
		rows.add_child(picture)
	if tile.action.is_valid():
		Ui.button(rows, tile.title, tile.action)
	else:
		Ui.title(rows, tile.title).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.note(rows, tile.note).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return paper


# --- Panels ------------------------------------------------------------------------------

func _make_panels() -> void:
	_panels.theme = Ui.theme()
	_panels.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_panels)
	CozyTheme.float_text(_pointer, 20)
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.hide()
	_panels.add_child(_pointer)
	_make_left(_add_panel(Control.PRESET_LEFT_WIDE, LEFT))
	_make_right(_add_panel(Control.PRESET_RIGHT_WIDE, RIGHT))
	_help.add_theme_font_size_override("font_size", 16)
	_help.add_theme_stylebox_override("normal", Ui.strip())
	_help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_help.offset_bottom = -12.0
	_panels.add_child(_help)
	CozyTheme.float_text(_busy, 22)
	_busy.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_busy.offset_top = 14.0
	_busy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panels.add_child(_busy)


func _add_panel(side: Control.LayoutPreset, width: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	_panels.add_child(panel)
	panel.set_anchors_and_offsets_preset(side)
	panel.offset_top = 12.0
	panel.offset_bottom = -12.0
	if side == Control.PRESET_LEFT_WIDE:
		panel.offset_left = 12.0
		panel.offset_right = 12.0 + width
	else:
		panel.offset_left = -12.0 - width
		panel.offset_right = -12.0
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	return column


func _make_left(column: VBoxContainer) -> void:
	var top := HBoxContainer.new()
	column.add_child(top)
	var name := CozyTheme.heading("Gallery", 28)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name)
	Ui.button(top, "Leave", leave).focus_mode = Control.FOCUS_CLICK
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	column.add_child(grid)
	for id in SECTIONS:
		var tab := CozyTheme.tab(id, open.bind(id))
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var box := tab.get_theme_stylebox(state).duplicate() as StyleBox
			box.set_content_margin_all(4.0)
			tab.add_theme_stylebox_override(state, box)
		tab.add_theme_font_size_override("font_size", 16)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.focus_mode = Control.FOCUS_CLICK
		# A second click on the open section must not lift its tab.
		tab.toggled.connect(func(_on: bool) -> void: tab.set_pressed_no_signal(id == section))
		grid.add_child(tab)
		_tabs[id] = tab
	_about = Ui.note(column, "")
	_search.placeholder_text = "Search"
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_text: String) -> void: _wait = 0.3)
	_search.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			_search.release_focus()
			_search.accept_event())
	_search.text_submitted.connect(func(_text: String) -> void: _search.release_focus())
	column.add_child(_search)
	_everywhere = Ui.check(column, "Search every 3D section", false, func(_on: bool) -> void:
		if _search.text != "":
			_refill())
	_tree.hide_root = true
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.focus_mode = Control.FOCUS_CLICK
	_tree.item_mouse_selected.connect(func(_at: Vector2, button: int) -> void:
		if button == MOUSE_BUTTON_LEFT:
			_on_line_clicked.call_deferred(_tree.get_selected()))
	column.add_child(_tree)


func _on_line_clicked(item: TreeItem) -> void:
	if not is_instance_valid(item):
		return
	if item.get_metadata(0) is Callable:
		item.get_metadata(0).call()
	else:
		item.collapsed = not item.collapsed
		item.deselect(0)


func _make_right(column: VBoxContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	column.add_child(scroll)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 5)
	scroll.add_child(_side)
	_side.add_child(_details)
	Ui.title(_side, "Time and weather")
	_hour = Ui.slider(_side, "Time", DayClock.DAY_START_HOUR, DayClock.DAY_END_HOUR - 0.01, Session.clock.hour,
		func(value: float) -> void: Session.clock.hour = value, func(_value: float) -> String: return Session.clock.time_label())
	Ui.check(_side, "Let time pass", false, func(on: bool) -> void: _time_passes = on)
	Ui.options(_side, "Season", GardenCalendar.SEASON_NAMES, 0, func(index: int) -> void:
		_season = index
		_match_day())
	Ui.slider(_side, "Day", 1.0, GardenCalendar.DAYS_PER_SEASON, _day, func(value: float) -> void:
		_day = int(value)
		_match_day(), func(value: float) -> String: return str(int(value)), 1.0)
	Ui.options(_side, "Weather", DayWeather.NAMES, 0, func(index: int) -> void:
		_sandbox.weather.choose(index as DayWeather.Kind, _sandbox.weather.has_frost, _sandbox.weather.snow))
	Ui.slider(_side, "Snow on the ground", 0.0, 1.0, 0.0, func(value: float) -> void:
		_sandbox.weather.choose(_sandbox.weather.kind, _sandbox.weather.has_frost, value))
	Ui.check(_side, "Frost in the morning", false, func(on: bool) -> void:
		_sandbox.weather.choose(_sandbox.weather.kind, on, _sandbox.weather.snow))
	Ui.title(_side, "View")
	Ui.slider(_side, "Speed", 0.05, 2.0, 1.0, func(value: float) -> void:
		_speed = value
		_match_speed(), func(value: float) -> String: return "%d%%" % roundi(value * 100.0))
	_hall_controls.add_theme_constant_override("separation", 5)
	_side.add_child(_hall_controls)
	Ui.check(_hall_controls, "Turn everything around", false, func(on: bool) -> void: stage.turns = on)
	Ui.check(_hall_controls, "Names", true, func(on: bool) -> void: stage.show_names = on)
	Ui.check(_hall_controls, "Real sizes", false, func(on: bool) -> void:
		stage.real_size = on
		_refill())
	Ui.options(_hall_controls, "Floor", ["Lawn and grid", "Lawn", "Plain gray", "None"], 0, func(index: int) -> void: stage.set_floor(index))
	Ui.check(_side, "Less motion", Settings.less_motion, func(on: bool) -> void:
		Settings.less_motion = on
		Settings.changed.emit())
	Ui.check(_side, "Lighter drawing", Settings.light_detail, func(on: bool) -> void:
		Settings.light_detail = on
		Settings.changed.emit())


func _match_day() -> void:
	Session.clock.day = _season * GardenCalendar.DAYS_PER_SEASON + _day
	Session.garden.current_day = Session.clock.day


func _match_speed() -> void:
	Engine.time_scale = 0.0 if _is_paused else _speed


func _pause(on: bool) -> void:
	_is_paused = on
	_match_speed()


# --- Mouse and keys ----------------------------------------------------------------------

func _is_walking() -> bool:
	return _live != null and _live.is_walking()


## Space comes here first, or the control that was clicked last would take it.
func _input(event: InputEvent) -> void:
	if _is_walking() or get_viewport().gui_get_focus_owner() is LineEdit or SECTIONS[section][0] in [Kind.PAGE, Kind.PARTS]:
		return
	if event is InputEventKey and event.physical_keycode == KEY_SPACE:
		if event.pressed and not event.echo:
			_pause(not _is_paused)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _is_walking():
		return
	var kind: Kind = SECTIONS[section][0]
	if not kind in [Kind.PAGE, Kind.PARTS] and eye.handle(event):
		_pointer.hide()
		return
	if event is InputEventMouseMotion and kind == Kind.HALL:
		_point_at(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_search.release_focus()
		if kind == Kind.HALL:
			choose(_under(event.position))
	elif event is InputEventKey and event.pressed and not event.echo:
		_press(event)


func _under(mouse: Vector2) -> Exhibit:
	return stage.pick(eye.project_ray_origin(mouse), eye.project_ray_normal(mouse))


func _point_at(mouse: Vector2) -> void:
	var found := _under(mouse)
	_pointer.visible = found != null
	if found:
		_pointer.text = found.title
		_pointer.reset_size()
		_pointer.position = mouse + Vector2(16.0, -34.0)


func _press(event: InputEventKey) -> void:
	match event.physical_keycode:
		KEY_ESCAPE:
			_step_back()
		KEY_H:
			_panels.visible = not _panels.visible
		KEY_Q:
			_step(-1)
		KEY_E:
			_step(1)
		_:
			return
	get_viewport().set_input_as_handled()


## Escape undoes one thing at a time. Only the Leave button leaves, so nothing is lost by accident.
func _step_back() -> void:
	if not _panels.visible:
		_panels.visible = true
	elif _search.text != "":
		_search.text = ""
		_refill()
	elif chosen:
		choose(null)
		_tree.deselect_all()
