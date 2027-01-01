class_name GardenMenu
extends Control
## The one menu of the garden: sections along the top, their pages down the left, and the page
## itself beside them. Time waits behind it when you are gardening alone.
##
## A new page needs a line in SECTIONS, a view in _make_views() and a case in _fill().

signal opened
signal closed
## The player chose to leave the garden.
signal left
signal camera_requested
signal packet_chosen(packet: String)
signal naming_wanted(variety: String)
signal tool_chosen(tool: Garden.Tool)
signal decoration_chosen(kind_id: String)

const SHADE := Color("38264466")
const CARD := Vector2(1340.0, 790.0)
const MARGIN := Vector2(50.0, 40.0)
const RAIL_WIDTH := 214.0
## How fast a stick or a press of Page Down moves a long page.
const SCROLL_SPEED := 900.0
const NEWS_SECONDS := 5.0
const SETTINGS_PAGES: Array[String] = ["sound", "view", "comfort", "controls"]
## Section -> its name, its picture, and its pages by id.
const SECTIONS := {
	"today": ["Today", CozyTheme.Art.SUN, {"overview": "Overview", "calendar": "Calendar", "letters": "Letters", "guide": "Garden guide"}],
	"inventory": ["Inventory", CozyTheme.Art.BASKET, {"seeds": "Seeds", "harvest": "Harvest", "materials": "Materials", "decorations": "Decorations", "craft": "Craft"}],
	"journal": ["Journal", CozyTheme.Art.LETTUCE, {"plants": "Plants", "records": "Records", "companions": "Companions", "wildlife": "Wildlife", "fish": "Fish", "ribbons": "Ribbons", "photos": "Photos"}],
	"places": ["Places", CozyTheme.Art.PATH, {"map": "Map", "gardens": "Gardens", "neighbors": "Neighbors"}],
	"wardrobe": ["Wardrobe", null, Wardrobe.PAGES],
	"game": ["Game", CozyTheme.Art.KNOB, {"friends": "Friends", "sound": "Sound", "view": "View", "comfort": "Comfort", "controls": "Controls", "shortcuts": "Key guide", "leave": "Leave"}],
}
const CRAFT_PAGES: Array[String] = [CraftPage.SEEDS, CraftPage.HARVEST, CraftPage.MATERIALS, CraftPage.DECORATIONS, CraftPage.CRAFT]
## Action -> the section it opens.
const SHORTCUTS := {"calendar": "today", "inventory": "inventory", "journal": "journal", "places": "places", "pause": "game"}
const RIBBONS := preload("res://src/garden/garden_ribbons.gd")

var friends := FriendsPage.new()
var photos := PhotoBook.new()
var section := "today"
var page := "overview"
var _browsing_build := false

var _history: Array[Dictionary] = []
var _card := PanelContainer.new()
var _date := CozyTheme.heading("", 22)
var _coins := Label.new()
var _tabs: Dictionary[String, Button] = {}
var _rail := VBoxContainer.new()
var _rail_buttons: Dictionary[String, Button] = {}
var _scroll := ScrollContainer.new()
var _scrolled := MarginContainer.new()
## Pages that fit the menu and scroll by themselves, if at all.
var _fixed := MarginContainer.new()
var _hint := CozyTheme.note()
var _trip := preload("res://src/ui/trip_strip.gd").new()
## Something that just happened, shown for a moment in place of the hints.
var _news := ""
var _news_left := 0.0
## Whether the hints mention scrolling. A page only has its size a moment after it opens.
var _says_more := false
var _back := CozyTheme.secondary(CozyTheme.button("Back to the garden", close))
## Section -> the page it was left on.
var _last_page: Dictionary[String, String] = {}
var _views: Array[Control] = []
var _today := TodayPage.new()
var _guide_book := HBoxContainer.new()
var _calendar := CalendarCard.new()
var _letters := LettersPage.new()
var _last_stock := "seeds"
var _time := CozyTheme.heading("", 17)
var _focus_hint := ""
var _craft := CraftPage.new()
var _wardrobe := Wardrobe.new()
var _journal := JournalCard.new()
var _companions := preload("res://src/ui/companions_page.gd").new()
var _places := PlacesPage.new()
var _map_page := preload("res://src/ui/map_page.gd").new()
var _settings := SettingsCard.new()
var _game := GamePages.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = CozyTheme.create()
	var shade := ColorRect.new()
	shade.color = SHADE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	center.add_child(_card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	_card.add_child(column)
	column.add_child(_make_top())
	column.add_child(HSeparator.new())
	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 22)
	column.add_child(middle)
	_rail.custom_minimum_size.x = RAIL_WIDTH
	_rail.add_theme_constant_override("separation", 7)
	middle.add_child(_rail)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(_scroll)
	_scrolled.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scrolled.add_theme_constant_override("margin_right", 8)
	_scroll.add_child(_scrolled)
	_fixed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(_fixed)
	_make_views()
	var foot := HBoxContainer.new()
	_hint.add_theme_font_size_override("font_size", 18)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_hint)
	foot.add_child(_trip)
	_trip.visibility_changed.connect(func() -> void: _hint.visible = not _trip.visible)
	_hint.visible = not _trip.visible
	foot.add_child(_back)
	column.add_child(foot)
	get_viewport().size_changed.connect(_fit)
	_fit()
	Controls.changed.connect(_on_controls_changed)
	Session.garden_changed.connect(_on_garden_changed)
	Session.garden_replaced.connect(_on_garden_changed.bind({"market": {}}))
	Session.roster_changed.connect(_on_roster_changed)
	visible = false


func _make_top() -> Control:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	for id: String in SECTIONS:
		var tab := CozyTheme.tab(SECTIONS[id][0], _go_to.bind(id))
		tab.icon = ToolIcons.wardrobe() if id == "wardrobe" else CozyTheme.art(SECTIONS[id][1], 30)
		tab.add_theme_font_size_override("font_size", 22)
		top.add_child(tab)
		_tabs[id] = tab
	top.add_spacer(false)
	var corner := VBoxContainer.new()
	corner.add_theme_constant_override("separation", 0)
	top.add_child(corner)
	_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	corner.add_child(_date)
	var purse := HBoxContainer.new()
	purse.alignment = BoxContainer.ALIGNMENT_END
	corner.add_child(purse)
	var coin := TextureRect.new()
	coin.texture = ToolIcons.coin(22)
	coin.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_time.add_theme_color_override("font_color", CozyTheme.FADED_INK)
	purse.add_child(_time)
	purse.add_child(coin)
	purse.add_child(_coins)
	return top


func _make_views() -> void:
	for view: Control in [_today, _guide_book, _letters, _places, friends, _game, _calendar, _companions]:
		view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_scrolled.add_child(view)
		_views.append(view)
	_settings.is_inside_menu = true
	for view: Control in [_journal, _settings, photos, _craft, _wardrobe, _map_page]:
		_fixed.add_child(view)
		_views.append(view)
	_journal.chosen.connect(_equip)
	_journal._notes.pressed.connect(_refresh_hint)
	_journal.companions_wanted.connect(func(id: String) -> void: _follow("companions", id, ""))
	_craft.packet_chosen.connect(_equip)
	_craft.notice.connect(tell)
	_craft.link.connect(_follow)
	_companions.link.connect(_follow)
	_today.crop_wanted.connect(_find_crop)
	_places.crop_wanted.connect(_find_crop)
	_journal.naming_wanted.connect(func(variety: String) -> void:
		close()
		naming_wanted.emit(variety))
	_craft.tool_chosen.connect(func(tool: Garden.Tool) -> void:
		close()
		tool_chosen.emit(tool))
	_craft.decoration_chosen.connect(func(kind_id: String) -> void:
		close()
		decoration_chosen.emit(kind_id))
	photos.turned.connect(func() -> void:
		if visible:
			_refresh_top()
			_refresh_hint())
	photos.camera_requested.connect(func() -> void:
		close()
		camera_requested.emit())
	_game.left.connect(func() -> void: left.emit())


func _fit() -> void:
	var room := get_viewport_rect().size
	# A squarer screen has height to spare.
	_card.custom_minimum_size = Vector2(CARD.x, maxf(CARD.y, room.y * 0.82)).min(room - MARGIN)


## Forgets where another visit left off.
func start_over() -> void:
	section = "today"
	page = "overview"
	_last_page.clear()
	_last_stock = "seeds"
	_craft.reset()
	_journal.start_over()


## Opens a page, or the one last read when none is named.
func open(to_section := "", to_page := "") -> void:
	var was_open := visible
	_back.text = "Back to Build" if _browsing_build else "Back to the garden"
	visible = true
	if not was_open:
		CozyTheme.reveal(_card)
	Session.is_talking = true
	_go_to(to_section if to_section != "" else section, to_page)
	if not was_open:
		opened.emit()


func close() -> void:
	if not visible:
		return
	_settings.leave()
	Settings.save()
	visible = false
	_browsing_build = false
	_news = ""
	Session.is_talking = false
	Sounds.play("page")
	closed.emit()


func _equip(packet: String) -> void:
	packet_chosen.emit(packet)
	close()


func follow_gnome(builder: Builder, guide: GuideCard) -> void:
	_craft.catalog.placement_check = builder.placement_problem
	_today.guide = guide


func remember_packet(packet: String) -> void:
	_craft.catalog.packet = packet


func open_record(species: String) -> void:
	_journal.remember(species, true)
	open("journal", "records")


func inventory_for(tool: Garden.Tool, packet: String) -> String:
	match tool:
		Garden.Tool.TROWEL, Garden.Tool.SHOVEL:
			_craft.target("seeds", packet)
			return "seeds"
		Garden.Tool.BASKET:
			return "harvest"
		Garden.Tool.HATCHET, Garden.Tool.PICK:
			_craft.target("materials", "wood" if tool == Garden.Tool.HATCHET else "stone")
			return "materials"
	return _last_stock


func open_recipe(id: String) -> void:
	_craft.target("craft", id)
	open("inventory", "craft")


func browse_build(id: String) -> void:
	_browsing_build = true
	_craft.target(CraftPage.BUILD, id, "", "Fits here")
	open("inventory", CraftPage.DECORATIONS)
	_craft._focus_chosen()


func _find_crop(id: String) -> void:
	var market := Session.garden.market
	if market.count_of(id):
		_follow("harvest", id, "")
		return
	for packet in market.seeds:
		if market.seeds[packet] > 0 and Species.packet(packet).id == id:
			_follow("seeds", packet, "")
			return
	_follow("plants", id, "")


func _follow(to_page: String, id: String, query: String) -> void:
	var view := _view_of(page)
	var focus := get_viewport().gui_get_focus_owner()
	_history.append({"section": section, "page": page, "scroll": _scroll.scroll_vertical,
		"detail": _long_part().scroll_vertical if _long_part() else 0,
		"focus": view.get_path_to(focus) if focus and view.is_ancestor_of(focus) else NodePath(""),
		"wish": focus.get_meta("wish", "") if focus else ""})
	if to_page == "companions":
		_go_to("journal", to_page, true)
		if id != "":
			_companions.show_friend(id)
	elif to_page == "plants":
		_journal.remember(id)
		_go_to("journal", "plants", true)
	elif to_page == "neighbors":
		_places.selected = id
		_go_to("places", "neighbors", true)
		await get_tree().process_frame
		await get_tree().process_frame
		if page == "neighbors" and _places.entries.has(id):
			_scroll.ensure_control_visible(_places.entries[id])
	else:
		if id != "" or query != "":
			_craft.target(to_page, id, query)
		_go_to("inventory", to_page, true)


## Opens the journal on a flower that was bred here.
func show_variety(variety: Variety) -> void:
	open("journal", "plants")
	_journal.show_own(variety)


## The morning's news, which the Today page keeps in full.
func set_morning(title: String, lines: Array[String]) -> void:
	_today.morning_title = title
	_today.morning = lines
	if visible and section == "today" and page == "overview":
		_today.refresh()


## News that would otherwise pass unseen behind the menu.
func tell(text: String) -> void:
	_news = text
	_news_left = NEWS_SECONDS
	_refresh_hint()


func _go_to(to_section: String, to_page := "", following := false) -> void:
	if not following:
		_history.clear()
	section = to_section
	var pages: Dictionary = SECTIONS[section][2]
	page = to_page if to_page != "" else _last_page.get(section, pages.keys()[0])
	for id in _tabs:
		_tabs[id].set_pressed_no_signal(id == section)
	MenuParts.clear(_rail)
	_rail_buttons.clear()
	for id: String in pages:
		if id == "craft":
			_rail.add_child(HSeparator.new())
		var title: String = "Browse all" if _browsing_build and id == CraftPage.DECORATIONS else pages[id]
		var button := CozyTheme.tab(title, _turn_to.bind(id))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.gui_input.connect(func(event: InputEvent) -> void:
			if event.is_action_pressed("ui_right"):
				_enter_page()
				button.accept_event())
		var count := Label.new()
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		count.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		count.grow_vertical = Control.GROW_DIRECTION_BOTH
		count.offset_right = -14.0
		count.add_theme_font_size_override("font_size", 17)
		button.add_child(count)
		_rail.add_child(button)
		_rail_buttons[id] = button
	_turn_to(page, following)


func _turn_to(to_page: String, following := false) -> void:
	if not following:
		_history.clear()
	_settings.leave()
	page = to_page
	var browsing := _browsing_build and page == CraftPage.DECORATIONS
	if page in CRAFT_PAGES and page != "craft" and not browsing:
		_last_stock = page
	# Nobody wants to meet the way out first thing next time.
	if page != "leave" and not browsing:
		_last_page[section] = page
	Sounds.play("page")
	for id in _rail_buttons:
		_rail_buttons[id].set_pressed_no_signal(id == page)
	var view := _view_of(page)
	for other in _views:
		other.visible = other == view
	_scroll.visible = view.get_parent() == _scrolled
	_fixed.visible = not _scroll.visible
	_scroll.scroll_vertical = 0
	_refresh()
	# Pages choose how many columns they have by their width, which they only have now.
	_rail_buttons[page].grab_focus()
	if view == _journal:
		await get_tree().process_frame
		if visible and _view_of(page) == _journal:
			_journal.show_shelf(page)
			_rail_buttons[page].grab_focus()


## Moves the focus from the list of pages to the first thing on the page, if there is any.
func _enter_page() -> void:
	if page in CRAFT_PAGES:
		_craft._focus_chosen()
		return
	if section == "wardrobe":
		_wardrobe.focus_first()
		return
	var view := _view_of(page)
	var first := _journal.first_tile() if view == _journal else _companions.first_tile() if view == _companions else _first_control(view)
	if first:
		first.grab_focus()


static func _first_control(view: Control) -> Control:
	for control: Control in view.find_children("*", "Control", true, false):
		if control.focus_mode == Control.FOCUS_ALL and control.is_visible_in_tree() and not control is ScrollBar \
				and not (control is BaseButton and control.disabled):
			return control
	return null


## The part of the open page that may be longer than the menu.
func _long_part() -> ScrollContainer:
	if _scroll.visible:
		return _scroll
	if _wardrobe.visible:
		return _wardrobe.scroll
	if _craft.visible:
		return _craft.details_scroll if _craft.details_scroll.is_visible_in_tree() else null
	return _journal.details_scroll if _journal.visible else null


func _is_long() -> bool:
	var part := _long_part()
	return part != null and part.get_child(0).size.y > part.size.y + 1.0


func _view_of(which: String) -> Control:
	match which:
		"overview":
			return _today
		"guide":
			return _guide_book
		"calendar":
			return _calendar
		"letters":
			return _letters
		"photos":
			return photos
		"companions":
			return _companions
		"gardens", "neighbors":
			return _places
		"map":
			return _map_page
		"friends":
			return friends
		"shortcuts", "leave":
			return _game
	if which in CRAFT_PAGES:
		return _craft
	if which in Wardrobe.PAGES:
		return _wardrobe
	return _settings if which in SETTINGS_PAGES else _journal


## Fills the open page. The journal looks after itself once it is shown.
func _fill() -> void:
	match page:
		"overview":
			_today.refresh()
		"guide":
			GuideCard.fill_book(_guide_book)
		"calendar":
			_calendar.show_day(Session.weather, Session.clock.day, Session.garden.market.forecast_days())
		"letters":
			_letters.refresh()
		"photos":
			photos.open()
		"companions":
			_companions.refresh()
		"gardens":
			_places.show_gardens()
		"map":
			_map_page.show_garden(Place.here)
		"neighbors":
			_places.show_neighbors()
		"friends":
			friends.open()
		"shortcuts":
			_game.show_shortcuts()
		"leave":
			_game.show_leave()
		_:
			if page in CRAFT_PAGES:
				_craft.show_page(CraftPage.BUILD if _browsing_build and page == CraftPage.DECORATIONS else page)
			if page in Wardrobe.PAGES:
				_wardrobe.refresh()
				_wardrobe.show_page(page)
				_wardrobe.connect_focus(_rail_buttons[page], _back)
			if page in SETTINGS_PAGES:
				_settings.visible = true
				_settings.show_page(SETTINGS_PAGES.find(page))


func _refresh() -> void:
	_fill()
	_refresh_top()
	_refresh_hint()


func _refresh_top() -> void:
	var market := Session.garden.market
	_date.text = "%s  ·  %s" % [GardenCalendar.label(Session.clock.day), Session.clock.time_label()]
	_coins.text = TravelCard.grouped(market.coins)
	_time.text = "Time paused   " if Session.mode == Session.Mode.SOLO else "Garden time continues   "
	if _rail_buttons.has("shortcuts"):
		_rail_buttons.shortcuts.text = "Button guide" if Controls.is_pad else "Key guide"
	for id in _rail_buttons:
		var count: Label = _rail_buttons[id].get_child(0)
		count.text = _count_text(id, market)
		count.add_theme_color_override("font_color", CozyTheme.INK if id == page else CozyTheme.FADED_INK)


func _count_text(which: String, market: Market) -> String:
	match which:
		"letters":
			return "gifts" if not market.post.pending.is_empty() else "new" if market.post.is_unread else ""
		"seeds":
			return str(CraftPage.total(market.seeds))
		"harvest":
			return str(HarvestPage.total(market))
		"materials":
			return str(CraftPage.total(market.materials))
		"decorations":
			return "" if _browsing_build else str(CraftPage.total(market.crafted))
		"plants":
			return "%d of %d" % [market.harvested.size(), Species.all().size()] if market.harvested.size() > 0 else ""
		"records":
			return "%d of %d" % [market.sizes.size(), Species.measured().size()]
		"fish":
			return "%d of %d" % [market.fish_records.size(), Market.FISH.IDS.size()]
		"ribbons":
			return "%d of %d" % [RIBBONS.earned(market).size(), RIBBONS.GOALS.size()]
		"photos":
			return str(photos.album.pictures.size()) if photos.album else ""
		"gardens":
			return "%d of %d" % [market.gardens.size(), Place.all().size()]
		"friends":
			return str(Session.roster.size() - 1) if Session.roster.size() > 1 else ""
	return ""


func _inventory_hint() -> String:
	if not _craft.visible:
		return ""
	if _craft.confirming():
		return "Press again to use the requested crops, or choose a different item."
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit:
		return "%s  Show results" % Controls.keycap(KEY_ENTER)
	if focus in _craft._tiles:
		return "Choose action"
	if focus is Button and _craft.is_ancestor_of(focus):
		return focus.accessibility_name if focus in _craft._sources else focus.text
	return "Browse"


func _refresh_hint() -> void:
	if _news != "":
		_hint.text = Controls.fill(_news)
	elif Controls.is_pad:
		_hint.text = "%s %s  Sections      %s %s  Pages      %s  Close" % ["tool_previous", "tool_next", "right_tool", "use_tool", "take_back"].map(Controls.button_for)
	else:
		_hint.text = "%s to %s  Sections      %s %s  Pages      %s  Close" % [
			Controls.keycap(KEY_1), Controls.keycap((KEY_0 + SECTIONS.size()) as Key),
			Controls.keycap(KEY_Q), Controls.keycap(KEY_E), Controls.keycap(KEY_ESCAPE)]
	if _news == "" and _hint.text.ends_with("Close"):
		if _journal.visible and _journal._expanded:
			_hint.text = _hint.text.trim_suffix("Close") + "Fold growing notes"
		elif _craft.in_details():
			_hint.text = _hint.text.trim_suffix("Close") + "Back to " + ("recipes" if page == "craft" else page)
		elif not _history.is_empty():
			var previous := _history.back() as Dictionary
			_hint.text = _hint.text.trim_suffix("Close") + "Back to " + str(SECTIONS[previous.section][2][previous.page])
	if page == "photos" and _news == "":
		if photos.has_way_back():
			_hint.text = _hint.text.trim_suffix("Close") + "All photos"
		if photos.has_more():
			_hint.text += Controls.fill("     {look}  More photos") if Controls.is_pad else "     %s %s  More photos" % [Controls.keycap(KEY_PAGEUP), Controls.keycap(KEY_PAGEDOWN)]
	_says_more = _is_long()
	if _news != "":
		return
	_focus_hint = _inventory_hint()
	if section == "wardrobe":
		_hint.text += "      Changes save as you go."
	elif _focus_hint != "":
		if _focus_hint == "Browse":
			_hint.text += "     →  Browse"
		elif _craft.confirming() or get_viewport().gui_get_focus_owner() is LineEdit:
			_hint.text = _focus_hint
		else:
			_hint.text += "     %s  %s" % [Controls.button_for("ui_accept") if Controls.is_pad else Controls.keycap(KEY_ENTER), _focus_hint]
	if _craft.visible and _craft.confirming():
		return
	if page == "craft" and not Controls.is_pad and not _craft.catalog.filtered():
		_hint.text += "     %s / %s  Shelves" % [Controls.keycap(KEY_PAGEUP), Controls.keycap(KEY_PAGEDOWN)]
	if _says_more:
		_hint.text += Controls.fill("     {look}  Scroll") if Controls.is_pad else "     %s%s  More" % [Controls.keycap(KEY_SHIFT) + "+" if page == "craft" else "", Controls.keycap(KEY_PAGEDOWN)]


func _on_controls_changed() -> void:
	if not visible:
		return
	_refresh_hint()
	_refresh_top()
	if page == "shortcuts":
		_game.show_shortcuts()
	elif page == "guide":
		GuideCard.fill_book(_guide_book)
	elif page == "companions":
		_companions.refresh()


## Friends and the night go on behind the menu, so what it shows has to follow.
func _on_garden_changed(patch: Dictionary) -> void:
	if not visible:
		return
	if page == "companions" and (patch.has("companions") or patch.has("market")):
		_companions.refresh()
	if page == "overview":
		_fill()
	if not patch.has("market"):
		return
	_refresh_top()
	if page in CRAFT_PAGES:
		_craft.refresh()
	elif page == "map":
		_map_page.refresh()
	elif page in ["gardens", "neighbors", "letters"]:
		_fill()


func _on_roster_changed() -> void:
	if not visible:
		return
	_refresh_top()
	if page == "leave":
		_fill()


func _process(delta: float) -> void:
	if not visible:
		return
	var push := Input.get_action_strength("look_down") - Input.get_action_strength("look_up") if Controls.is_pad else 0.0
	if push and _long_part():
		_long_part().scroll_vertical += roundi(push * SCROLL_SPEED * delta)
	if _says_more != _is_long() or (_news == "" and _focus_hint != _inventory_hint()):
		_refresh_hint()
	if _news != "":
		_news_left -= delta
		if _news_left <= 0.0:
			_news = ""
			_refresh_hint()
	_date.text = "%s  ·  %s" % [GardenCalendar.label(Session.clock.day), Session.clock.time_label()]
	if page == "calendar":
		_fill()


## Tab would otherwise move the focus and never reach _unhandled_input.
func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.is_action_pressed("menu"):
		return
	var is_letter: bool = event.unicode >= 32
	if is_letter and get_viewport().gui_get_focus_owner() is LineEdit:
		return
	get_viewport().set_input_as_handled()
	close()


func _step_back() -> void:
	if _journal.fold_notes() or _craft.step_back() or (page == "leave" and _game.step_back()):
		_refresh_hint()
		return
	if _history.is_empty():
		close()
		return
	var previous: Dictionary = _history.pop_back()
	_go_to(previous.section, previous.page, true)
	# Allow the returning grid and its scroll range to settle first.
	await get_tree().process_frame
	await get_tree().process_frame
	if not visible or page != previous.page:
		return
	var view := _view_of(page)
	var focus := view.get_node_or_null(previous.focus) as Control if not previous.focus.is_empty() else null
	if previous.wish != "":
		for button in view.find_children("*", "Button", true, false):
			if button.get_meta("wish", "") == previous.wish:
				focus = button
				break
	if focus and focus.is_visible_in_tree() and focus.focus_mode == Control.FOCUS_ALL and not (focus is BaseButton and focus.disabled):
		focus.grab_focus()
	elif page in CRAFT_PAGES:
		_craft._focus_chosen()
	_scroll.scroll_vertical = previous.scroll
	if _long_part():
		_long_part().scroll_vertical = previous.detail


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		_step_back()
	elif event is InputEventJoypadButton:
		_step_by_pad(event.is_action_pressed("tool_previous"), event.is_action_pressed("tool_next"), _step_section)
	elif event is InputEventJoypadMotion:
		_step_by_pad(event.is_action_pressed("right_tool"), event.is_action_pressed("use_tool"), _step_page)
	elif event is InputEventKey:
		_press_key(event)


func _step_by_pad(back: bool, forward: bool, step: Callable) -> void:
	if back or forward:
		get_viewport().set_input_as_handled()
		step.call(1 if forward else -1)


## The number row and Q and E always work here. The other keys follow the player's own.
func _press_key(event: InputEventKey) -> void:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var number := event.physical_keycode - KEY_1
	if number >= 0 and number < SECTIONS.size():
		get_viewport().set_input_as_handled()
		_go_to(SECTIONS.keys()[number])
		return
	if event.physical_keycode in [KEY_Q, KEY_E]:
		get_viewport().set_input_as_handled()
		_step_page(1 if event.physical_keycode == KEY_E else -1)
		return
	if event.physical_keycode in [KEY_PAGEUP, KEY_PAGEDOWN] and (page != "craft" or event.shift_pressed) and _long_part():
		get_viewport().set_input_as_handled()
		_long_part().scroll_vertical += roundi(_long_part().size.y * (0.8 if event.physical_keycode == KEY_PAGEDOWN else -0.8))
		return
	for action: String in SHORTCUTS:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			if section == SHORTCUTS[action]:
				close()
			else:
				_go_to(SHORTCUTS[action])
			return


func _step_section(step: int) -> void:
	var ids := SECTIONS.keys()
	_go_to(ids[posmod(ids.find(section) + step, ids.size())])


func _step_page(step: int) -> void:
	var ids: Array = SECTIONS[section][2].keys()
	_turn_to(ids[posmod(ids.find(page) + step, ids.size())])
