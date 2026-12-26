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
	"today": ["Today", CozyTheme.Art.SUN, {"overview": "Overview", "calendar": "Calendar", "letters": "Letters"}],
	"inventory": ["Inventory", CozyTheme.Art.BASKET, {"seeds": "Seeds", "harvest": "Harvest", "materials": "Materials", "decorations": "Decorations", "craft": "Craft", "wardrobe": "Wardrobe"}],
	"journal": ["Journal", CozyTheme.Art.LETTUCE, {"plants": "Plants", "records": "Records", "wildlife": "Wildlife", "fish": "Fish", "ribbons": "Ribbons", "photos": "Photos"}],
	"places": ["Places", CozyTheme.Art.PATH, {"gardens": "Gardens", "neighbors": "Neighbors"}],
	"game": ["Game", CozyTheme.Art.KNOB, {"friends": "Friends", "sound": "Sound", "view": "View", "comfort": "Comfort", "controls": "Controls", "shortcuts": "Shortcuts", "leave": "Leave"}],
}
## Action -> the section it opens.
const CRAFT_PAGES: Array[String] = [CraftPage.MATERIALS, CraftPage.DECORATIONS, CraftPage.CRAFT]
const SHORTCUTS := {"calendar": "today", "inventory": "inventory", "journal": "journal", "places": "places", "pause": "game"}
const RIBBONS := preload("res://src/garden/garden_ribbons.gd")

var friends := FriendsPage.new()
var photos := PhotoBook.new()
var section := "today"
var page := "overview"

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
var _notice := ""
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
var _calendar := CalendarCard.new()
var _letters := LettersPage.new()
var _harvest := HarvestPage.new()
var _craft := CraftPage.new()
var _wardrobe := Wardrobe.new()
var _journal := JournalCard.new()
var _places := PlacesPage.new()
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
		tab.icon = CozyTheme.art(SECTIONS[id][1], 30)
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
	purse.add_child(coin)
	purse.add_child(_coins)
	return top


func _make_views() -> void:
	for view: Control in [_today, _letters, _harvest, _places, friends, _game, _calendar]:
		view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_scrolled.add_child(view)
		_views.append(view)
	_settings.is_inside_menu = true
	for view: Control in [_journal, _settings, photos, _craft, _wardrobe]:
		_fixed.add_child(view)
		_views.append(view)
	_journal.chosen.connect(func(packet: String) -> void:
		packet_chosen.emit(packet)
		close())
	_journal.naming_wanted.connect(func(variety: String) -> void:
		close()
		naming_wanted.emit(variety))
	_craft.tool_chosen.connect(func(tool: Garden.Tool) -> void:
		close()
		tool_chosen.emit(tool))
	_craft.decoration_chosen.connect(func(kind_id: String) -> void:
		close()
		decoration_chosen.emit(kind_id))
	_craft.crafting_wanted.connect(func() -> void: _turn_to(CraftPage.CRAFT))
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


## Opens a page, or the one last read when none is named.
func open(to_section := "", to_page := "") -> void:
	var was_open := visible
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
	_news = ""
	Session.is_talking = false
	Sounds.play("page")
	closed.emit()


## Which packet the trowel holds, so the seeds open on it.
func remember(packet: String) -> void:
	_journal.remember(packet)


## Opens the journal on a flower that was bred here.
func show_variety(variety: Variety) -> void:
	open("journal", "plants")
	_journal.show_own(variety)


## A question that cannot wait, such as a friend suggesting a trip. "" takes it away.
func say(text: String) -> void:
	_notice = text
	_refresh_hint()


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


func _go_to(to_section: String, to_page := "") -> void:
	section = to_section
	var pages: Dictionary = SECTIONS[section][2]
	page = to_page if to_page != "" else _last_page.get(section, pages.keys()[0])
	for id in _tabs:
		_tabs[id].set_pressed_no_signal(id == section)
	MenuParts.clear(_rail)
	_rail_buttons.clear()
	for id: String in pages:
		var button := CozyTheme.tab(pages[id], _turn_to.bind(id))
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
	_turn_to(page)


func _turn_to(to_page: String) -> void:
	_settings.leave()
	page = to_page
	# Nobody wants to meet the way out first thing next time.
	if page != "leave":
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
	if page == "wardrobe":
		_wardrobe.focus_first()
		return
	var view := _view_of(page)
	var first := _journal.first_tile() if view == _journal else _first_control(view)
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
	return _journal.details_scroll if _journal.visible else null


func _is_long() -> bool:
	var part := _long_part()
	return part != null and part.get_child(0).size.y > part.size.y + 1.0


func _view_of(which: String) -> Control:
	match which:
		"overview":
			return _today
		"calendar":
			return _calendar
		"letters":
			return _letters
		"harvest":
			return _harvest
		"photos":
			return photos
		"wardrobe":
			return _wardrobe
		"gardens", "neighbors":
			return _places
		"friends":
			return friends
		"shortcuts", "leave":
			return _game
	if which in CRAFT_PAGES:
		return _craft
	return _settings if which in SETTINGS_PAGES else _journal


## Fills the open page. The journal looks after itself once it is shown.
func _fill() -> void:
	match page:
		"overview":
			_today.refresh()
		"calendar":
			_calendar.show_day(Session.weather, Session.clock.day, Session.garden.market.forecast_days())
		"letters":
			_letters.refresh()
		"harvest":
			_harvest.refresh()
		"photos":
			photos.open()
		"wardrobe":
			_wardrobe.refresh()
			_wardrobe.connect_focus(_rail_buttons[page], _back)
		"gardens":
			_places.show_gardens()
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
				_craft.show_page(page)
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
	for id in _rail_buttons:
		var count: Label = _rail_buttons[id].get_child(0)
		count.text = _count_text(id, market)
		count.add_theme_color_override("font_color", CozyTheme.PAPER if id == page else CozyTheme.FADED_INK)


func _count_text(which: String, market: Market) -> String:
	match which:
		"letters":
			return "" if market.post.pending.is_empty() else "gifts"
		"seeds":
			return str(market.seeds.keys().filter(func(id: String) -> bool: return market.seeds[id] > 0 and not id.begins_with(Species.SAVED)).size())
		"harvest":
			return str(HarvestPage.total(market))
		"materials":
			return str(CraftPage.total(market.materials))
		"decorations":
			return str(CraftPage.total(market.crafted))
		"plants":
			return "%d of %d" % [market.harvested.size(), Species.all().size()]
		"records":
			return "%d of %d" % [market.sizes.size(), Species.measured().size()]
		"wildlife":
			var wings := Market.WINGS
			var seen := market.visits.size() + int(market.clover_days > 0) + _bits(market.butterflies) + _bits(market.birds) + market.finds.size()
			return "%d of %d" % [seen, Market.VISITOR_GIFTS.size() + 1 + wings.NAMES.size() + wings.GUIDE.BIRD_NAMES.size() + Market.LOCAL.FINDS.size()]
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


static func _bits(mask: int) -> int:
	var count := 0
	while mask:
		count += mask & 1
		mask >>= 1
	return count


func _refresh_hint() -> void:
	if _news != "":
		_hint.text = Controls.fill(_news)
	elif _notice != "":
		_hint.text = Controls.fill(_notice)
	elif Controls.is_pad:
		_hint.text = "%s %s  Sections      %s %s  Pages      %s  Close" % ["tool_previous", "tool_next", "right_tool", "use_tool", "take_back"].map(Controls.name_of)
	else:
		_hint.text = "1 to %d  Sections      Q E  Pages      Esc  Close" % SECTIONS.size()
	_says_more = _is_long()
	if _news == "" and _notice == "" and _says_more:
		_hint.text += "      Right stick  Scroll" if Controls.is_pad else "      Page Down  More"


func _on_controls_changed() -> void:
	if not visible:
		return
	_refresh_hint()
	if page == "shortcuts":
		_game.show_shortcuts()


## Friends and the night go on behind the menu, so what it shows has to follow.
func _on_garden_changed(patch: Dictionary) -> void:
	if not visible:
		return
	if page == "overview":
		_fill()
	if not patch.has("market"):
		return
	_refresh_top()
	if page in ["harvest", "gardens", "neighbors", "letters"] or page in CRAFT_PAGES:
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
	if _says_more != _is_long():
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


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event.is_echo():
		return
	# The same button may answer a friend first. The question names it.
	if _notice != "" and event.is_action_pressed("decline"):
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		close()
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
	if event.physical_keycode in [KEY_PAGEUP, KEY_PAGEDOWN] and _long_part():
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
