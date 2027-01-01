class_name Hud
extends Control
## The little that stays on screen while you play: date, time, friends and a few hints.

## A card that needs the mouse.
signal card_opened
signal card_closed

const FADE_SHADER := preload("res://shaders/fade.gdshader")
const HINT_SECONDS := 9.0
const NewsCard := preload("res://src/ui/news_card.gd")
const HINTS := "{right_tool}  right tool     {build}  build     {menu}  menu     {inventory}  inventory     {pause}  settings"
## Names of buttons are longer, so fewer fit.
const PAD_HINTS := "{walk}  walk      {use_tool}  use tool      {tools}  change tool      {right_tool}  right tool      {build}  build      {menu}  menu"
## How long the eyes stay closed and open again on a new day.
const MORNING_SECONDS := 3.6
const REST_SECONDS := 4.0
const PURSE_SECONDS := 2.5
## How far past the fence the words about a tool still show.
const GARDEN_EDGE := 2.0
## Notes that come and go: their letters, how wide a long one is, and how far down they start.
const TOAST_SIZE := 19
const TOAST_WIDTH := 500.0
const TOAST_TOP := 32.0

## How long the question about a gate waits for its answer.
const SURE_MSEC := 6000
var _asked := ""
var _asked_coins := 0
var _asked_until := 0
var _date := CozyTheme.heading("", 30)
var _status := PanelContainer.new()
var _dot := Panel.new()
var _time := Label.new()
var _minimap := preload("res://src/ui/garden_map.gd").new()
var _friends := Label.new()
var _hints := Label.new()
var _morning := Label.new()
var _news := NewsCard.new()
## Until the first night in a garden the group has just come to.
var _is_new_here := false
var _prompt := Label.new()
var _toast := Label.new()
var _toast_is_long := false
var _hold_bar := ProgressBar.new()
var _card := InfoCard.new()
var _toolbar := Toolbar.new()
var _build_bar := BuildBar.new()
var _bedtime := ColorRect.new()
var _bedtime_words := Label.new()
var _sky_icon := TextureRect.new()
var _sky_words := Label.new()
var _stall := StallCard.new()
var _talk := TalkCard.new()
var _signal := SignalCard.new()
var _festival := FestivalCard.new()
## Who is in for tea.
var _guest := ""
var _has_visit := false
## The turns of the wind wheels so far, on this computer alone.
var _turns := ""
var menu := GardenMenu.new()
const STORIES := preload("res://src/garden/neighbor_stories.gd")
const POUR_SECONDS := 1.25
var _story_spot := ""
var _hive := 0
var _pour := 0.0
## Seconds since anything was pressed while sitting.
var _rested := 0.0
## Everybody who has been here since the last change of the roster.
var _known: Array[int] = []
var _mail := preload("res://src/ui/mail_card.gd").new()
var _naming := NameCard.new()
## Whether the journal asked for the name, and opens again afterwards.
var _is_from_journal := false
var _travel := TravelCard.new()
## The question before a journey, or who is still thinking about it.
var _trip := PanelContainer.new()
var _trip_words := Label.new()
var _purse := Label.new()
var _purse_change := Label.new()
var _morning_report: Array[String] = []
var _coins_shown := -1
var _kinds_shown := 0
var _picked_shown := 0
const RIBBONS := preload("res://src/garden/garden_ribbons.gd")
var _earned: Array[String] = []
var _hinted_night := -1
var _new_ribbons: Array[String] = []
var _last_cheer := 0
var _purse_tween: Tween
var _next_step := PanelContainer.new()
var _next_step_words := Label.new()
var _guide := GuideCard.new()
var _medal_card := MedalCard.new()
## New medals that wait to be shown, as Market.measure() describes them.
var _medals: Array[Dictionary] = []
var _belt: ToolBelt
var _world: World
var _builder: Builder
var _hint_tween: Tween
var _toast_tween: Tween
var _kept := ""
var _kept_until := 0
var _waiting_toast := ""
var _fade_material := ShaderMaterial.new()
var _fade_tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = CozyTheme.create()
	_time.add_theme_font_size_override("font_size", 20)
	CozyTheme.float_text(_friends, 18)
	CozyTheme.float_text(_hints, 18)
	CozyTheme.float_text(_morning, 44)
	_prompt.add_theme_stylebox_override("normal", CozyTheme.slip())
	_prompt.add_theme_font_override("font", CozyTheme.strong_font())
	CozyTheme.float_text(_toast, TOAST_SIZE)
	CozyTheme.float_text(_bedtime_words, 34)
	var corner := VBoxContainer.new()
	corner.position = Vector2(20, 16)
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.add_theme_constant_override("separation", 12)
	add_child(corner)
	_status.add_theme_stylebox_override("panel", CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 15))
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	corner.add_child(_status)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	_status.add_child(column)
	column.add_child(_date)
	column.add_child(_time)
	column.add_child(HSeparator.new())
	var weather_row := HBoxContainer.new()
	column.add_child(weather_row)
	weather_row.add_theme_constant_override("separation", 9)
	_sky_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	weather_row.add_child(_sky_icon)
	_sky_words.add_theme_font_size_override("font_size", 18)
	weather_row.add_child(_sky_words)
	weather_row.add_child(_make_purse())

	var right := VBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_right = -18.0
	right.offset_top = 14.0
	add_child(right)
	_minimap.custom_minimum_size = Vector2.ONE * 248.0
	_minimap.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(_minimap)
	_friends.size_flags_horizontal = Control.SIZE_SHRINK_END
	_friends.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_friends)

	corner.add_child(_news)
	corner.add_child(_guide)
	_add_next_step(corner)
	_add_garden_parts()

	_hints.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hints.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hints.offset_bottom = -8.0
	_hints.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hints)

	var dot_style := StyleBoxFlat.new()
	dot_style.bg_color = Color(CozyTheme.PAPER, 0.75)
	dot_style.set_corner_radius_all(3)
	_dot.add_theme_stylebox_override("panel", dot_style)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dot.set_anchors_preset(Control.PRESET_CENTER)
	_dot.offset_left = -3.0
	_dot.offset_top = -3.0
	_dot.offset_right = 3.0
	_dot.offset_bottom = 3.0
	add_child(_dot)

	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(_mail)
	_mail.closed.connect(_on_card_closed)
	middle.add_child(_festival)
	_festival.closed.connect(_on_card_closed)
	_festival.brought.connect(func(what: String) -> void: Session.celebrate(what, Vector2(_belt.global_position.x, _belt.global_position.z)))
	middle.add_child(_signal)
	_signal.closed.connect(func() -> void:
		_turns = _signal.pattern if _signal.pattern.length() < WindSignal.TURNS else ""
		_on_card_closed())
	_signal.flown.connect(func(pattern: String) -> void: Session.send_signal(pattern, Vector2(_belt.global_position.x, _belt.global_position.z)))
	middle.add_child(_naming)
	_naming.closed.connect(_on_named)
	middle.add_child(_travel)
	_travel.closed.connect(_on_card_closed)
	add_child(middle)
	# Along the bottom, below the neighbor.
	var below := MarginContainer.new()
	below.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	below.mouse_filter = Control.MOUSE_FILTER_IGNORE
	below.add_theme_constant_override("margin_bottom", 26)
	_talk.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_talk.size_flags_vertical = Control.SIZE_SHRINK_END
	below.add_child(_talk)
	add_child(below)
	# To the right, so the neighbor stays in view on the left.
	var side := MarginContainer.new()
	side.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_theme_constant_override("margin_right", 28)
	_stall.size_flags_horizontal = Control.SIZE_SHRINK_END
	_stall.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	side.add_child(_stall)
	_stall.closed.connect(_on_card_closed)
	_talk.closed.connect(func() -> void:
		if not _stall.visible:
			_on_card_closed())
	_talk.stall_wanted.connect(func(who: String) -> void:
		_open_stall(who)
		_talk.close()
		Session.is_talking = true)
	add_child(side)

	_bedtime.color = Color(0.11, 0.1, 0.2, 0.82)
	_bedtime.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bedtime.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bedtime.visible = false
	add_child(_bedtime)
	_bedtime_words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bedtime_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bedtime_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bedtime.add_child(_bedtime_words)

	var fade := ColorRect.new()
	_fade_material.shader = FADE_SHADER
	fade.material = _fade_material
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	_morning.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_morning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_morning.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_morning.modulate.a = 0.0
	add_child(_morning)
	# Above the bedtime curtain, so settings stay in reach from bed.
	menu.opened.connect(_on_menu_opened)
	menu.closed.connect(_on_card_closed)
	menu.tool_chosen.connect(func(tool: Garden.Tool) -> void:
		stop_building()
		_belt.choose(tool))
	menu.decoration_chosen.connect(func(kind_id: String) -> void: _builder.open_with(kind_id))
	menu.naming_wanted.connect(func(variety: String) -> void:
		_open_naming(variety)
		_is_from_journal = true)
	menu.packet_chosen.connect(func(packet: String) -> void: _belt.take_packet(packet))
	add_child(menu)

	Session.roster_changed.connect(_refresh_sleepers)
	Session.roster_changed.connect(_refresh_trip)
	Session.roster_changed.connect(_greet_friends)
	Session.seats_changed.connect(func() -> void:
		if is_instance_valid(_belt):
			_match_builder())
	Session.day_started.connect(_on_day_started)
	Session.told.connect(_on_told)
	Session.sleepers_changed.connect(_refresh_sleepers)
	Session.trip_changed.connect(_refresh_trip)
	Session.setting_out.connect(_on_setting_out)
	Session.arrived.connect(_on_arrived)
	Controls.changed.connect(_rename_keys)
	Settings.changed.connect(_match_words)
	_talk.starter_requested.connect(func(action: String) -> void:
		Session.discover(action, Vector2(_belt.global_position.x, _belt.global_position.z)))
	_talk.story_requested.connect(func(who: String, stage: int) -> void:
		Session.story_action(who, stage, Vector2(_belt.global_position.x, _belt.global_position.z)))
	Session.garden_changed.connect(_celebrate)
	Session.garden_replaced.connect(func() -> void:
		_kinds_shown = Session.garden.market.harvested.size()
		_picked_shown = Session.garden.market.total_harvest()
		_check_ribbons())


func begin(gnome: Gnome) -> void:
	_story_spot = ""
	_hive = 0
	_pour = 0.0
	_world = gnome.get_parent() as World
	_belt = gnome.belt
	_known.assign(Session.roster.keys())
	_builder = gnome.builder
	menu.follow_gnome(_builder, _guide)
	_toolbar.use_belt(_belt)
	_build_bar.use_builder(_builder)
	_belt.talked.connect(_open_talk)
	_belt.used_box.connect(_open_stall.bind(true))
	_belt.room_changed.connect(_match_builder)
	_belt.reached_mailbox.connect(_open_mail)
	_belt.smelled.connect(_smell)
	_belt.found_unnamed.connect(_open_naming)
	_belt.reached_tunnel.connect(_open_travel)
	_refresh_trip()
	_set_closed(0.0)
	_coins_shown = -1
	_kinds_shown = Session.garden.market.harvested.size()
	_picked_shown = Session.garden.market.total_harvest()
	_last_cheer = 0
	_earned = RIBBONS.earned(Session.garden.market)
	_hinted_night = -1
	_new_ribbons.clear()
	_medals.clear()
	_medal_card.put_away()
	_guide.start_over()
	menu.start_over()
	_builder.toggled.connect(_match_builder)
	_hints.modulate.a = 1.0
	_match_words()
	_news.clear()
	_morning_report = []
	_waiting_toast = ""
	_kept = ""
	_tell_news()
	_toast.modulate.a = 0.0
	_refresh_sleepers()
	_hints.text = Controls.fill(PAD_HINTS if Controls.is_pad else HINTS)
	if _hint_tween:
		_hint_tween.kill()
	_hint_tween = create_tween()
	_hint_tween.tween_interval(HINT_SECONDS)
	_hint_tween.tween_property(_hints, "modulate:a", 0.0, 1.5)
	_hint_tween.tween_callback(func() -> void: _toolbar.offset_bottom = -24.0)


## Words float over the garden, or sit on paper for those who find that easier to read.
func _match_words() -> void:
	for words: Label in [_hints, _toast, _friends]:
		if Settings.words_on_paper or words == _hints or words == _toast:
			words.add_theme_stylebox_override("normal", CozyTheme.slip())
			words.add_theme_color_override("font_color", CozyTheme.INK)
			words.add_theme_constant_override("outline_size", 0)
		else:
			words.remove_theme_stylebox_override("normal")
			CozyTheme.float_text(words, 18)
	# Notes sit on paper at the top, clear of the gnome and what they are about.
	_toast.add_theme_font_size_override("font_size", TOAST_SIZE)
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if _toast_is_long else TextServer.AUTOWRAP_OFF
	_toast.custom_minimum_size.x = TOAST_WIDTH if _toast_is_long else 0.0
	_hints.reset_size()
	_toolbar.offset_bottom = -24.0 if _hints.modulate.a == 0.0 else -58.0
	_friends.visible = _friends.text != "" and not menu.visible
	if is_instance_valid(_builder):
		_match_builder()


func _rename_keys() -> void:
	_hints.text = Controls.fill(PAD_HINTS if Controls.is_pad else HINTS)
	_hints.reset_size()
	_toolbar.refresh()
	_refresh_trip()
	_refresh_sleepers()
	if not _news.lines.is_empty():
		_tell_news()


func _process(delta: float) -> void:
	if not Session.is_active():
		return
	_date.text = GardenCalendar.label(Session.clock.day)
	var location := Place.here.title
	if is_instance_valid(_belt) and _belt.visiting != "":
		location = Neighbor.find(_belt.visiting).title + "’s home"
	_time.text = "%s  ·  %s" % [Session.clock.time_label(), location]
	var today := Session.today()
	_sky_icon.texture = ToolIcons.weather(today.kind, 28)
	_sky_words.text = GardenWords.sky_text(today, Session.clock.hour)
	_show_purse()
	_show_medals()
	_welcome_guest()
	_tell_visit()
	_place_toast()
	_rested = _rested + delta if Session.seated.has(Session.own_id()) else 0.0
	var was_pouring := _pour > 0.0
	_check_hive(delta)
	if was_pouring:
		get_tree().call_group("honey_taps", "pour", _hive, _pour / POUR_SECONDS)
	_refresh_target()
	if _waiting_toast != "" and _can_announce():
		_show_toast(_waiting_toast, _waiting_toast.length() > 80)
		_waiting_toast = ""
	elif (Session.clock.hour >= Market.FIREFLY_HOUR and not today.has_frost() and _hinted_night != Session.garden.market.nights
			and not Session.garden.market.has_plan("moon_lamp") and _can_announce()):
		_hinted_night = Session.garden.market.nights
		_show_toast("Fireflies! Walk near glowing mushrooms.\nPaths: " + ", ".join(Session.garden.market.missing_lights()))
	elif not _new_ribbons.is_empty() and _can_announce():
		_show_toast("Ribbon earned! %s\n{journal}   Journal   ·   Ribbons" % ", ".join(_new_ribbons))
		_new_ribbons.clear()
		Sounds.play("cue_discover", -5.0)


## Under whatever else holds the top of the screen.
func _place_toast() -> void:
	var top := TOAST_TOP
	if _trip.visible:
		top = _trip.offset_top + _trip.size.y + 8.0
	if _medal_card.visible:
		top = _medal_card.offset_top + _medal_card.size.y + 8.0
	if not is_equal_approx(_toast.offset_top, top):
		_toast.offset_top = top
		_toast.reset_size()


## After any open card, and one at a time.
func _show_medals() -> void:
	_medal_card.offset_top = 84.0
	if _trip.visible and _medal_card.visible:
		_medals.push_front(_medal_card.record)
		_medal_card.put_away()
	if _medals.is_empty() or _medal_card.visible or _trip.visible or not visible or is_card_open() or is_building() or (_fade_tween and _fade_tween.is_running()):
		return
	_toast.modulate.a = 0.0
	if _toast_tween:
		_toast_tween.kill()
	_medal_card.celebrate(_medals.pop_front())
	Sounds.play("cue_discover", -4.0)


func _can_announce() -> bool:
	return (visible and not is_card_open() and not is_building()
		and not _medal_card.visible and _medals.is_empty() and not _trip.visible and _toast.modulate.a <= 0.0 and (_fade_tween == null or not _fade_tween.is_running()))


func _check_ribbons() -> void:
	var won := RIBBONS.earned(Session.garden.market)
	for id in won:
		if id not in _earned:
			_new_ribbons.append(RIBBONS.GOALS[id][0])
	_earned = won


func _make_purse() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var coin := TextureRect.new()
	coin.texture = ToolIcons.coin()
	coin.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(coin)
	row.add_child(_purse)
	_purse_change.visible = false
	row.add_child(_purse_change)
	return row


## Coins in the shared purse, and for a moment what was just earned or spent.
func _show_purse() -> void:
	var coins := Session.garden.market.coins
	if coins == _coins_shown:
		return
	if _coins_shown >= 0:
		Sounds.play("coins", -4.0)
		_purse_change.text = "%+d" % (coins - _coins_shown)
		_purse_change.add_theme_color_override("font_color", CozyTheme.LEAF if coins > _coins_shown else CozyTheme.INK)
		_purse_change.visible = true
		if _purse_tween:
			_purse_tween.kill()
		_purse_tween = create_tween()
		_purse_tween.tween_interval(PURSE_SECONDS)
		_purse_tween.tween_callback(func() -> void: _purse_change.visible = false)
	_coins_shown = coins
	_purse.text = TravelCard.grouped(coins)


func _open_talk(neighbor: String) -> void:
	_belt.face_neighbor(neighbor)
	_belt.is_reading = true
	_talk.open(neighbor)
	Sounds.speak(neighbor, _belt.global_position + Vector3.UP)
	_match_builder()
	card_opened.emit()


func _open_stall(neighbor: String, away := false) -> void:
	if away:
		_belt.face_stall(neighbor)
		Sounds.play("page", -3.0)
	_belt.is_reading = true
	_stall.open(neighbor, away)
	_match_builder()
	card_opened.emit()


func _open_mail() -> void:
	_belt.is_reading = true
	Sounds.play("mailbox", -3.0)
	_mail.open()
	_match_builder()
	card_opened.emit()


func _open_naming(variety: String) -> void:
	_is_from_journal = false
	_belt.is_reading = true
	_naming.open(Variety.find(variety))
	_match_builder()
	card_opened.emit()


func _on_named() -> void:
	var variety := _naming.shown()
	if _naming.is_put_off:
		_belt.put_off[variety.id] = true
	_on_card_closed()
	if _is_from_journal:
		menu.show_variety(variety)


func _open_travel() -> void:
	_belt.is_reading = true
	_travel.open()
	_match_builder()
	_refresh_trip()
	card_opened.emit()


## What came of something at the hearth or on the windowsill, for whoever did it.
func _tell_fireside(patch: Dictionary) -> void:
	if patch.by != Session.own_id():
		return
	var folk := Session.garden.market.folk
	if patch.get("fireside") == "pour":
		_show_toast(WinterEvening.WORDS["sips"][(Session.clock.day + folk.fire["cups"].size()) % WinterEvening.WORDS["sips"].size()])
	match patch.get("sill"):
		"sow":
			if patch.what == "hyacinth":
				_show_toast("The bulb sits just above the water.\nTop it up each day, and it will flower long before spring.")
			else:
				_show_toast("Sown! It grows a little every night that it has had a drink.")
		"pick":
			_show_toast("%s for the basket, in the middle of winter!" % Species.capitalized(Species.find(patch.what).count_text(1)))
		"clear":
			_show_toast("It flowered its heart out.\nOne scoop of compost for the garden.")


func _smell() -> void:
	Sounds.play("sniff", -4.0)
	var words: Array = WinterEvening.WORDS["smells"]
	_show_toast(words[floori(Session.clock.hour * 3.0) % words.size()])


## The neighbor who saw the smoke is at the door.
func _welcome_guest() -> void:
	var folk := Session.garden.market.folk if Session.garden else null
	var guest := WinterEvening.guest(folk, Place.here.id, Session.clock.day, Session.clock.hour) if folk else ""
	if guest == _guest:
		return
	if guest != "" and is_instance_valid(_belt) and _belt.indoors() and _belt.visiting == "":
		_show_toast("%s is at the door, stamping snowy boots.\n%s" % [Neighbor.find(guest).title, "The tea is hot. Sit and talk a while." if not folk.fire["cups"].is_empty() else "Pour the tea, and there may be a story in it."], true)
	elif guest == "" and _guest != "" and Session.clock.hour >= WinterEvening.GUEST_LEAVES and is_instance_valid(_belt) and _belt.indoors():
		Sounds.speak(_guest, MapData.ROOM + MapData.EXIT + Vector3.UP)
		_show_toast("%s\n%s has gone home through the snow." % [WinterEvening.WORDS["goodbyes"][_guest], Neighbor.find(_guest).title], true)
	_guest = guest


## Somebody has come down the path to see the garden.
func _tell_visit() -> void:
	if not Session.garden:
		return
	var who := NeighborDay.visitor(Session.clock.day, Session.weather)
	var is_here: bool = who != "" and NeighborDay.now(who)["at"] == NeighborDay.At.GARDEN
	if is_here and not _has_visit and _waiting_toast == "":
		_waiting_toast = "%s has come by to see your garden, and is waiting inside the gate." % Neighbor.find(who).title
	_has_visit = is_here


func _open_festival() -> void:
	_belt.is_reading = true
	_festival.open()
	_match_builder()
	card_opened.emit()


func _turn_wheel(mark: String) -> void:
	_turns += mark
	get_tree().call_group("wind_wheels", "turn", mark)
	if _turns.length() < WindSignal.TURNS:
		return
	_belt.is_reading = true
	_signal.open(_turns)
	_match_builder()
	card_opened.emit()


func is_card_open() -> bool:
	return menu.visible or _stall.visible or _talk.visible or _travel.visible or _mail.visible or _naming.visible or _signal.visible or _festival.visible


func close_cards() -> void:
	menu.close()
	_stall.close()
	_talk.close()
	_travel.close()
	_mail.close()
	_signal.close()
	_festival.close()
	_is_from_journal = false
	_naming.close()


## Opens the menu at a section, or where it was last.
func open_menu(section := "", page := "") -> void:
	if is_card_open() or not is_instance_valid(_belt):
		return
	menu.remember_packet(_belt.packet)
	if page == "" and _builder.needs_recipe() and (section == "inventory" or (section == "" and Controls.is_pad)):
		menu.open_recipe(_builder.recipe())
		return
	if section == "inventory" and page == "" and can_browse_build():
		menu.browse_build(_builder.kind().id)
		return
	if section == "inventory" and page == "" and not _builder.is_open:
		page = menu.inventory_for(_belt.tool, _belt.packet)
	# The controller's menu button doubles as the journal shortcut during a medal.
	if page == "" and _medal_card.visible and (section == "journal" or (section == "" and Controls.is_pad)):
		menu.open_record(_medal_card.record.species)
		return
	if section == "" and _news.is_unread():
		section = "today"
		page = "overview"
	menu.open(section, page)


func _on_menu_opened() -> void:
	_belt.is_reading = true
	_match_builder()
	card_opened.emit()


func _on_card_closed() -> void:
	if is_instance_valid(_belt):
		_belt.is_reading = false
		_match_builder()
	card_closed.emit()


## A small tune for a plant never picked before, and for the first pick of the day.
func _celebrate(patch: Dictionary) -> void:
	if patch.has("named") and patch["named"]["by"] != Session.own_id():
		_on_told("%s %s %s." % [Session.roster[patch["named"]["by"]]["name"], "named a new flower" if patch["named"]["was"] == "" else "now calls %s" % patch["named"]["was"], patch["named"]["name"]])
	if patch.has("wind_song"):
		var song := create_tween()
		for note in ([0.72, 0.6] if patch.wind_song else [1.1, 1.3, 1.5]):
			song.tween_callback(Sounds.play_at.bind("cue_discover", Place.here.map().on_ground(patch.instrument), -4.0, "Effects", note))
			song.tween_interval(0.37)
	# The corner's news names what to look for, which some finds change.
	if (patch.has("project") or patch.has("local_find") or (patch.has("outing") and patch.find != "display")
			or (patch.get("find") in ["splash", "kit", "pond", "cottage", "garden", "friends"] and Session.clock.day in [4, 6, 7])
			or (patch.get("find") in ["lift", "cut"] and Session.clock.day in [2, 3])):
		_tell_news()
	if patch.has("fireside") or patch.has("sill"):
		_tell_fireside(patch)
	if patch.has("evening"):
		_draw_curtain(FestivalEvening.about(patch.evening))
	if patch.has("flag"):
		_show_toast("The flag says “%s”.\nWren will know what her pupil made of it." % WindSignal.title(patch.flag))
	if patch.has("discovery"):
		_tell_news()
		if not _news.is_unread():
			_news.fold_note("New discovery", CozyTheme.art(CozyTheme.Art.ROBIN, 40))
		if not patch.has("wind_song"):
			Sounds.play("songbird" if patch.find == "lift" else "cue_discover", -5.0)
		_show_toast(patch.discovery, patch.has("local_find") or patch.find in ["look", "job", "ground"])
	if patch.get("stump") == Session.own_id():
		Sounds.play("cue_discover", -5.0)
		_show_toast("You left %d pinecones on the stump.\nStay a moment and see who comes." % Market.HAZEL_CONES)
	if patch.has("story"):
		var who: String = patch.story
		if patch.chapter == STORIES.RETURN:
			Sounds.play("cue_discover", -5.0)
			_show_toast("%s\nReturn to %s at the market." % [STORIES.TALES[who].find_text, Neighbor.find(who).title])
		elif patch.chapter == STORIES.RESTORED:
			Sounds.play("cue_harvest", -4.0)
			_show_toast("Grand Botanical Garden   ·   %d of 4 restored" % STORIES.restored(Session.garden.market.stories))
	if patch.has("lesson"):
		_waiting_toast = patch.lesson
	if patch.has("chime"):
		if patch.duet:
			_show_toast("Garden duet! Two scoops of compost." if patch.has("market") else "Garden duet! The bells sing together.")
		elif Session.roster.size() > 1:
			_show_toast("Ring the garden bell together!\nA friend has 12 seconds to answer.")
		else:
			_show_toast("Grand Botanical Garden   ·   %d of 4 restored\nHear the neighbors' stories at the market." % STORIES.restored(Session.garden.market.stories))
	if patch.has("gathered"):
		var kind: String = patch.gathered.kind
		var recipes: Array[String] = []
		if patch.gathered.get("first") and RawMaterial.find(kind).is_special():
			recipes = Session.garden.market.recipes_brought_by(kind)
			CraftPage.announce(recipes)
			_tell_news()
		if patch.gathered.get("by") == Session.own_id():
			_show_toast(("%s +1   ·   %d in all" % [RawMaterial.find(kind).title.capitalize(), Session.garden.market.materials[kind]])
					+ _kept_news(_news_of(recipes)), Time.get_ticks_msec() < _kept_until and _kept.length() > 80)
		elif not recipes.is_empty():
			var finder: Dictionary = Session.roster.get(patch.gathered.get("by"), {})
			_show_toast("%s found the first %s!" % [finder.get("name", "A friend"), RawMaterial.find(kind).title] + _news_of(recipes))
	if patch.has("record"):
		var record: Dictionary = patch.record
		var is_own: bool = record.by == Session.own_id()
		var is_on_card: bool = _medal_card.visible and _medal_card.record.species == record.species
		if is_own and (record.is_new_tier or record.before == 0.0 or is_on_card):
			# A better one of the same kind takes the place of the last.
			_medals.assign(_medals.filter(func(other: Dictionary) -> bool: return other.species != record.species))
			_medals.push_front(record)
			if is_on_card:
				_medal_card.put_away()
		elif is_own:
			if record.has("report"):
				_on_told(record.report)
			Sounds.play("cue_harvest", -5.0)
		elif record.is_new_tier:
			var crop := Species.find(record.species)
			_show_toast("%s picked a %s %s!   ·   %s" % [Session.roster.get(record.by, {"name": "A friend"})["name"],
				CropSize.TIER_NAMES[record.tier].to_lower(), crop.size_of, CropSize.text(crop, record.size)])
	if patch.has("bottled"):
		var honey: Dictionary = Market.HONEY[patch.bottled]
		var recipes: Array[String] = []
		if patch.get("first_wax"):
			recipes = Session.garden.market.recipes_brought_by("beeswax")
			CraftPage.announce(recipes)
			_tell_news()
		_show_toast("%s bottled, with some beeswax! Bramble pays %d coins a jar." % [honey.name, honey.price] + _news_of(recipes))
		Sounds.play("cue_discover", -5.0)
	if patch.has("portrait"):
		_show_toast("%s photographed!\nRecorded in Journal under Wildlife." % Market.VISITOR_NAMES[patch.portrait])
		Sounds.play("cue_discover", -5.0)
	if patch.has("wild"):
		var times: int = Session.garden.market.finds[patch.wild]
		_show_toast("%s photographed!\n%s" % [Fauna.KINDS[patch.wild]["name"], "%s. New in Journal under Wildlife." % Fauna.rarity(patch.wild) if times == 1 else "Met on %d days now." % times])
		Sounds.play("cue_discover", -5.0)
	if patch.has("bird_seen"):
		_show_toast("%s photographed!\nRecorded in Journal under Wildlife." % Market.WINGS.GUIDE.BIRD_NAMES[patch.bird_seen])
		Sounds.play("cue_discover", -5.0)
	if patch.has("butterfly"):
		var name_tag: String = Market.WINGS.NAMES[patch.butterfly]
		var note := "Sanctuary unlocked in Build under Wildlife!" if patch.sanctuary else "Recorded in Journal under Wildlife."
		_show_toast("%s photographed!\n%s" % [name_tag, note])
		Sounds.play("cue_discover", -5.0)
	if patch.has("fish"):
		var fish: Dictionary = patch.fish
		var note := "New journal entry!" if fish.first else ("New record!" if fish.best else "Released into the pond.")
		Sounds.play("cue_discover", -5.0)
		var news := _kept_news("")
		_show_toast("%s   ·   %d cm   ·   %s\n%s" % [Market.FISH.NAMES[fish.index], fish.cm, note, news.strip_edges()] if news != "" else "%s   ·   %d cm\n%s" % [Market.FISH.NAMES[fish.index], fish.cm, note], news.length() > 80)
	if patch.has("fish_escaped") and is_instance_valid(_belt) and _belt.at_fish_point:
		_show_toast("It slipped away! Cast again when you're ready.")
	if patch.has("firefly"):
		_hinted_night = Session.garden.market.nights
		Sounds.play("cue_discover", -4.0)
		var left := Session.garden.market.missing_lights()
		if left.is_empty():
			_show_toast("Three firefly lights! Make a Mooncap lantern in Build under Decor.")
		else:
			_show_toast("Firefly light from the %s path!\nStill to find: %s" % [patch.firefly, ", ".join(left)])
	if patch.has("market"):
		CraftPage.watch_friends()
	if patch.get("clover", "") != "":
		Sounds.play("cue_discover", -6.0)
		_tell_news()
		var names: Array[String] = []
		var icon: Texture2D
		for id: String in ["clover", "zen", "junior"]:
			if Market.COMPANIONS[id] in patch.clover:
				names.append(Market.COMPANIONS[id])
				if not icon:
					icon = ToolIcons.visitor(id, 42)
		var count: int = patch.clover.split("\n", false).size()
		var title := "Garden friends" if names.size() > 2 else " & ".join(names)
		if count > 1:
			title += " · %d notes" % count
		_news.fold_note(title if title != "" else "New note", icon)
	if patch.has("festival_stops"):
		Sounds.play("cue_discover", -4.0)
		if patch.has("repeat_festival"):
			_show_toast("Festival complete! Three scoops of compost for the garden.")
		elif patch.has("festival_reward"):
			_show_toast("%s unlocked! Find it in Build under Decor." % PieceKind.find(patch.festival_reward).label())
		else:
			_show_toast("Found one! Still to visit: " + Session.garden.festival_clues())
		if is_instance_valid(_builder):
			_build_bar.refresh()
	if not patch.has("market"):
		return
	_check_ribbons()
	var kinds := Session.garden.market.harvested.size()
	var picked := Session.garden.market.total_harvest()
	if kinds > _kinds_shown:
		Sounds.play("cue_discover", -4.0)
		_last_cheer = Session.clock.day
	elif picked > _picked_shown and _last_cheer != Session.clock.day:
		Sounds.play("cue_harvest", -6.0)
		_last_cheer = Session.clock.day
	_kinds_shown = kinds
	_picked_shown = picked


func _on_told(text: String) -> void:
	if _stall.visible:
		_stall.say(text)
	elif _talk.visible:
		_talk.say(text)
	elif _travel.visible:
		_travel.say(text)
	elif menu.visible:
		menu.tell(text)
	else:
		if text.length() > 80:
			_kept = "\n" + text
			_kept_until = Time.get_ticks_msec() + 7000
		_show_toast(text, text.length() > 80)


## The tools make way for the plans.
func _match_builder() -> void:
	_refresh_trip.call_deferred()
	var reading := is_card_open()
	_morning.visible = not reading
	_status.visible = not reading
	_minimap.visible = Settings.show_minimap and not reading and not _belt.indoors() and not _builder.is_open
	_friends.visible = _friends.text != "" and not menu.visible
	_dot.visible = not reading
	_toolbar.visible = not Session.seated.has(Session.own_id()) and not _belt.indoors() and not _builder.is_open and not reading and not _hive and _story_spot == ""
	_build_bar.visible = _builder.is_open and not reading
	_hints.visible = _toolbar.visible
	_prompt.offset_top = _prompt_top()
	_hold_bar.offset_top = 118 if _hive else 14
	_hold_bar.offset_bottom = _hold_bar.offset_top + 10
	_toast.reset_size()
	_toast.visible = not reading
	if (reading or _builder.is_open) and _medal_card.visible:
		if _medal_card.was_brief() and not (menu.visible and menu.page == "records"):
			_medals.push_front(_medal_card.record)
		_medal_card.put_away()


## Below the middle, and lower where the words would cover what they are about.
func _prompt_top() -> float:
	if _belt.at_fish_point:
		return 132.0
	if _belt.pet_target != "":
		# The animal may be lying at the gnome's feet.
		# Never over the tools, or what they say about themselves.
		var lowest := _toolbar.top() - size.y / 2.0 - _prompt.get_combined_minimum_size().y - 8.0
		return minf(176.0, lowest) if _toolbar.visible else 176.0
	if _hive or _story_spot != "" or _belt.indoors():
		return 132.0
	if Session.aiming.x and Session.garden.layout.pieces.get(Session.aiming.x, {}).get("kind", "") in SignDecor.SIGNS:
		# What is on the sign has to stay in view while it is chosen.
		return 176.0
	return 104.0 if _belt.node_target else 26.0


func is_building() -> bool:
	return is_instance_valid(_builder) and _builder.is_open


func can_browse_build() -> bool:
	return is_building() and _builder.can_browse()


func stop_building() -> void:
	if is_building():
		_builder.close()


func step_back_from_building() -> void:
	_builder.cancel()


## A small hello when a friend arrives.
func _greet_friends() -> void:
	if is_instance_valid(_belt) and Session.roster.keys().any(func(id: int) -> bool: return id not in _known):
		Sounds.play("cue_friend", -4.0)
	_known.assign(Session.roster.keys())


func _refresh_friends() -> void:
	var names: Array[String] = []
	if Session.roster.size() > 1:
		for id in Session.roster:
			names.append(Session.roster[id]["name"] + (" (in bed)" if Session.is_in_bed(id) else ""))
	_friends.text = "\n".join(names)
	_friends.visible = not names.is_empty() and not menu.visible


## Eyes close at midnight and open on the new day.
func _on_day_started(day: int, notes: Array[String]) -> void:
	_is_new_here = false
	_show_notes(notes)
	# A night with friends should not take the settings away from anyone.
	if not (menu.visible and menu.section == "game"):
		close_cards()
	_toolbar.refresh()
	Sounds.play("cue_night", -4.0)
	if is_instance_valid(_belt) and _belt.is_at_door and not _bedtime.visible:
		Sounds.play("door", -3.0)
	if notes.any(func(note: String) -> bool: return note.begins_with("New sprouts")):
		get_tree().create_timer(MORNING_SECONDS * 0.6).timeout.connect(Sounds.play.bind("cue_sprout", -5.0))
	_open_eyes("Good morning\n%s" % GardenCalendar.label(day))


## A trip needs a yes from everyone, so each player sees where things stand.
func _refresh_trip() -> void:
	var is_asking := not Session.trip.is_empty() and Session.roster.size() > 1 and Session.is_active()
	_trip.visible = is_asking and not is_card_open()
	if not _trip.visible:
		return
	var invited := Session.is_asked_along(Session.own_id())
	var replies := "{agree}   Come along        {decline}   Not yet" if invited else ("{agree}   Go now, everyone        " if Session.is_host() else "") + "{decline}   Stay after all"
	_trip_words.text = Controls.fill(preload("res://src/ui/trip_strip.gd").question() + "\n" + replies)
	_trip.reset_size()


func _facing_hive() -> int:
	if not visible or not is_instance_valid(_belt) or _belt.is_reading or _belt.is_building:
		return 0
	if Controls.mouse_mode != Input.MOUSE_MODE_CAPTURED or Session.is_in_bed(Session.own_id()):
		return 0
	var eye := _belt.global_position
	var layout := Session.garden.layout
	var best := 0
	var score := 0.0
	for id in layout.pieces:
		if layout.pieces[id].kind != "beehive":
			continue
		var center := layout.place_of(id) + Vector3.UP * 0.8
		var distance := maxf(0.01, Vector2(center.x - eye.x, center.z - eye.z).length())
		var alignment := -_belt.global_basis.z.dot(eye.direction_to(center))
		if distance <= Garden.HIVE_REACH and alignment > 0.77 and alignment / distance > score:
			best = id
			score = alignment / distance
	return best


func _check_hive(delta: float) -> void:
	var target := _facing_hive()
	if target != _hive or not target or not Session.garden.layout.pieces[target].has("honey"):
		_pour = 0.0
	if _hive != target:
		_hive = target
		_match_builder()
	if _pour <= 0.0:
		return
	if not Settings.tap_to_hold and not Input.is_action_pressed("interact"):
		_pour = 0.0
		return
	_pour += delta
	if _pour >= POUR_SECONDS:
		_pour = 0.0
		Session.bottle_honey(_hive, Vector2(_belt.global_position.x, _belt.global_position.z))


func _first_target() -> String:
	if not visible or not is_instance_valid(_belt) or _belt.is_reading or _belt.is_building:
		return ""
	if _belt.is_at_door or _belt.is_at_mailbox or _belt.is_at_tunnel or Session.is_in_bed(Session.own_id()):
		return ""
	if Place.here.id != Place.HOME:
		return _local_target()
	var first := Session.garden.first_days
	var feet := Vector2(_belt.global_position.x, _belt.global_position.z)
	var following := Session.garden.market.companion_mode("clover") == "follow"
	var invite := following and Session.trail_leader == 0 and Session.garden.market.clover_days > 0
	var outing := Session.garden.outing
	if outing.day == Session.clock.day and outing.action(Session.clock.hour, Session.garden.market) != "":
		var point := outing.point(Place.here.map(), first, Session.garden.market)
		if feet.distance_to(point) <= outing.REACH and _belt._is_facing(point):
			return outing.token()
	var project := Session.garden.project
	var verb := project.action(Session.clock.day, Session.clock.hour)
	if verb != "" and verb != "Wave" and feet.distance_to(project.point()) <= project.REACH and _belt._is_facing(project.point()):
		return project.token()
	var action := first.nearby(Session.clock.day, feet, invite)
	if action == "call" and not following:
		action = ""
	if outing.displayed >= 0 and outing.next_scene() >= 0 and feet.distance_to(outing.FRAME) <= outing.REACH:
		if _belt._is_facing(outing.FRAME) and (action == "" or feet.distance_to(outing.FRAME) < feet.distance_to(first.spot(action))):
			return outing.display_token()
	return action if action != "" and _belt._is_facing(first.spot(action)) else _ground_target()


func _local_target() -> String:
	var market := Session.garden.market
	if Place.here.id == Market.HAZEL_PLACE and market.is_stump_bare() and _belt._is_facing(Market.HAZEL_SPOT):
		if Vector2(_belt.global_position.x, _belt.global_position.z).distance_to(Market.HAZEL_SPOT) <= OldStump.REACH:
			return "stump"
	var id := Market.LOCAL.on(Place.here.id, Session.clock.day, market.nights)
	if id == "" or Market.LOCAL.is_found(market, Place.here.id):
		return _ground_target()
	var spot := Market.LOCAL.spot(Place.here, id, market.nights)
	var is_close := Vector2(_belt.global_position.x, _belt.global_position.z).distance_to(spot) <= Market.LOCAL.REACH
	return Market.LOCAL.token(id, market.nights) if is_close and _belt._is_facing(spot) else _ground_target()


## A gate, or something to look at or to do in the grounds beyond the old edge.
func _ground_target() -> String:
	var choice: Array = Market.GROUNDS.nearby(Place.here, Session.clock.day, Session.clock.hour, Session.garden.market, Vector2(_belt.global_position.x, _belt.global_position.z))
	return choice[0] if not choice.is_empty() and _belt._is_facing(choice[1]) else ""


func _land_prompt(action: String) -> String:
	var market := Session.garden.market
	var words: String = Market.GROUNDS.prompt(Place.here, action, Session.clock.day, Session.clock.hour, market)
	if not action.begins_with("land/open/"):
		return "{interact}   " + words
	var ground: Dictionary = Place.here.land["grounds"][action.get_slice("/", 2)]
	if not Session.may_trade(Session.own_id()):
		return "The host can open the way to %s." % ground["name"]
	if market.coins < ground["cost"]:
		return "The gate to %s   ·   %s coins\nYou have %s. It will wait for you." % [ground["name"], Market.GROUNDS.thousands(ground["cost"]), Market.GROUNDS.thousands(market.coins)]
	if _is_asking(action):
		return "Open %s for good?\n{interact}   Yes, spend %s coins" % [ground["name"], Market.GROUNDS.thousands(ground["cost"])]
	return "{interact}   " + words


func _is_asking(action: String) -> bool:
	return _asked == action and _asked_coins == Session.garden.market.coins and Time.get_ticks_msec() < _asked_until


## A gate costs a good many coins, so its prompt asks once more before it takes them.
func _is_sure(action: String) -> bool:
	if not Session.may_trade(Session.own_id()) or Session.garden.market.coins < Place.here.land["grounds"][action.get_slice("/", 2)]["cost"]:
		return false
	if _is_asking(action):
		_asked = ""
		return true
	_asked = action
	_asked_coins = Session.garden.market.coins
	_asked_until = Time.get_ticks_msec() + SURE_MSEC
	return false


func _story_target() -> String:
	if not visible or not is_instance_valid(_belt) or _belt.is_reading or _belt.is_building or Session.is_in_bed(Session.own_id()):
		return ""
	var feet := Vector2(_belt.global_position.x, _belt.global_position.z)
	var map := Place.here.map()
	var folk := Session.garden.market.folk
	if FestivalEvening.is_on(folk, Place.here, Session.clock.day):
		var middle := FestivalEvening.middle(map, Session.clock.day)
		var is_pond: bool = FestivalEvening.about(Session.clock.day)["at"] == "pond"
		if (feet.distance_to(middle) <= FestivalEvening.REACH and _belt._is_facing(map.pond if is_pond else middle) and not _looks_past(middle, feet)
				and (not is_pond or FestivalEvening.may_add(folk, Session.clock.day, Session.own_id()))):
			return "festival"
	if folk.signal_asked:
		var ahead := Vector2(-_belt.global_basis.z.x, -_belt.global_basis.z.z).normalized()
		var best := ahead.dot((map.botanical - feet).normalized())
		var aimed := ""
		for mark: String in WindSignal.WHEELS:
			var wheel := WindSignal.wheel_at(map, mark)
			var aim := ahead.dot((wheel - feet).normalized())
			if feet.distance_to(wheel) <= WindSignal.REACH and aim > maxf(best, 0.6):
				best = aim
				aimed = mark
		if aimed != "":
			return aimed
	if feet.distance_to(map.botanical) <= STORIES.REACH and _belt._is_facing(map.botanical):
		return "bell"
	for who: String in Session.garden.market.stories:
		if Session.garden.market.stories[who] != STORIES.SEARCH:
			continue
		if feet.distance_to(map.keepsakes[who]) <= STORIES.REACH and _belt._is_facing(map.keepsakes[who]):
			return who
	return ""


## Whether a neighbor stands more in view than this point.
func _looks_past(point: Vector2, feet: Vector2) -> bool:
	if _belt.neighbor == "":
		return false
	var ahead := Vector2(-_belt.global_basis.z.x, -_belt.global_basis.z.z).normalized()
	var spot: Vector2 = NeighborDay.now(_belt.neighbor)["spot"]
	var lead := 0.12 if FestivalEvening.may_add(Session.garden.market.folk, Session.clock.day, Session.own_id()) else 0.0
	return ahead.dot((spot - feet).normalized()) > ahead.dot((point - feet).normalized()) + lead


func _at_rack() -> bool:
	if not visible or not is_instance_valid(_belt) or _belt.is_reading or _belt.is_building:
		return false
	var spot := Place.here.map().ribbon_rack
	var feet := Vector2(_belt.global_position.x, _belt.global_position.z)
	return _belt.doorstep == "" and feet.distance_to(spot) < 2.2 and _belt._is_facing(spot)


## Words that have faded come back with any key or a look around.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.relative.length() < 2.0 or event is InputEventJoypadMotion and absf(event.axis_value) < 0.3:
		return
	_rested = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if _pour > 0.0 and event.is_action_released("interact") and not Settings.tap_to_hold:
		_pour = 0.0
		get_tree().call_group("honey_taps", "pour", _hive, 0.0)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") and Session.seated.has(Session.own_id()):
		# The tool belt handles playing at a table and getting up.
		return
	if event.is_action_pressed("interact") and Controls.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var action := _first_target()
		if action != "":
			get_viewport().set_input_as_handled()
			if action.begins_with("land/open/") and not _is_sure(action):
				return
			if action == "cut" and _belt.tool != Garden.Tool.SHEARS:
				_belt.choose(Garden.Tool.SHEARS)
			else:
				Session.discover(action, Vector2(_belt.global_position.x, _belt.global_position.z), _belt.tool == Garden.Tool.SHEARS)
			return
		var target := _story_target()
		if target != "":
			get_viewport().set_input_as_handled()
			if WindSignal.WHEELS.has(target):
				_turn_wheel(target)
				return
			if target == "festival":
				_open_festival()
				return
			if target == "bell" and FestivalEvening.can_begin(Session.garden.market.folk, Session.clock.day, Session.clock.hour):
				Session.celebrate("begin", Vector2(_belt.global_position.x, _belt.global_position.z))
			Session.story_action(target, STORIES.SEARCH, Vector2(_belt.global_position.x, _belt.global_position.z))
			return
		if _hive and _hive == _facing_hive() and Session.garden.layout.pieces[_hive].has("honey"):
			get_viewport().set_input_as_handled()
			_pour = 0.001
			Sounds.play("honey", -3.0)
			return
	if event.is_action_pressed("interact") and Controls.mouse_mode == Input.MOUSE_MODE_CAPTURED and _at_rack():
		get_viewport().set_input_as_handled()
		open_menu("journal", "ribbons")
		return
	if not _trip.is_visible_in_tree() or is_card_open() or Session.trip.is_empty() or Session.roster.size() < 2:
		return
	for action: String in ["agree", "decline"]:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			Session.answer_trip(action == "agree")
			return


func _on_setting_out(place: Place) -> void:
	close_cards()
	if is_instance_valid(_builder):
		_builder.close()
		_belt.is_reading = true
	_trip.visible = false
	Sounds.play("door")
	_morning.text = "Off to %s" % place.title
	_restart_fade()
	_fade_tween.tween_method(_set_closed, 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	_fade_tween.parallel().tween_property(_morning, "modulate:a", 1.0, 0.7)


func _on_arrived(place: Place) -> void:
	if is_instance_valid(_belt):
		_belt.is_reading = false
	_toolbar.refresh()
	_is_new_here = GardenWords.is_new(place, Session.garden)
	_show_notes(GardenWords.arrival_notes(place, Session.garden, Session.today()))
	_open_eyes("%s\n%s, %s" % [place.title, GardenCalendar.label(Session.clock.day), Session.clock.time_label()])


func _restart_fade() -> void:
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween()


func _open_eyes(text: String) -> void:
	_morning.text = text
	_set_closed(1.0)
	_morning.modulate.a = 0.0
	_restart_fade()
	_fade_tween.tween_property(_morning, "modulate:a", 1.0, 0.6)
	_fade_tween.tween_interval(1.2)
	_fade_tween.tween_method(_set_closed, 1.0, 0.0, 1.8).set_trans(Tween.TRANS_SINE)
	_fade_tween.parallel().tween_property(_morning, "modulate:a", 0.0, 1.0)


func _set_closed(amount: float) -> void:
	_fade_material.set_shader_parameter("closed", amount)


func _add_garden_parts() -> void:
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.offset_top = 26.0
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_prompt)
	_hold_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_hold_bar.offset_left = -70.0
	_hold_bar.offset_right = 70.0
	_hold_bar.offset_top = 14.0
	_hold_bar.offset_bottom = 24.0
	_hold_bar.max_value = 1.0
	_hold_bar.show_percentage = false
	add_child(_hold_bar)

	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	_card.offset_right = -28.0
	_card.offset_top = -60.0
	_card.offset_bottom = -60.0
	add_child(_card)

	_toolbar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_toolbar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toolbar.offset_bottom = -58.0
	add_child(_toolbar)
	_build_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_build_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_build_bar.offset_top = -360.0
	_build_bar.offset_bottom = -8.0
	_build_bar.visible = false
	add_child(_build_bar)

	_trip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_trip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_trip.offset_top = 84.0
	_trip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trip.add_theme_stylebox_override("panel", CozyTheme.slip(true))
	_trip_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_trip_words.custom_minimum_size.x = 522
	_trip_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trip_words.add_theme_font_size_override("font_size", 22)
	_trip.add_child(_trip_words)
	_trip.visible = false
	_trip.z_index = 1
	add_child(_trip)

	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.offset_top = TOAST_TOP
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0.0
	add_child(_toast)

	_medal_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_medal_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_medal_card.offset_top = 84.0
	add_child(_medal_card)


func _add_next_step(corner: VBoxContainer) -> void:
	_next_step.custom_minimum_size.x = 340
	_next_step_words.add_theme_font_size_override("font_size", 17)
	_next_step.add_theme_stylebox_override("panel", CozyTheme.slip())
	_next_step_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_next_step.add_child(_next_step_words)
	corner.add_child(_next_step)


## Keeps the prompt and card in step with whatever the player is looking at.
func _refresh_target() -> void:
	if not is_instance_valid(_belt):
		return
	var story_spot := _story_target()
	if story_spot != _story_spot:
		_story_spot = story_spot
		_match_builder()
	_belt.visible = not _belt.indoors() and not _hive and _story_spot == ""
	_toolbar.look_at_node(_belt.node_target)
	var feet := Vector2(_belt.global_position.x, _belt.global_position.z)
	_toolbar.set_away(_belt.target.is_empty() and MapData.garden_distance(feet) > GARDEN_EDGE)
	var target := _belt.target
	var progress := _builder.hold_progress if _builder.is_open else _belt.hold_progress
	if _pour > 0.0:
		progress = _pour / POUR_SECONDS
	_hold_bar.visible = progress > 0.0
	_hold_bar.value = progress
	var is_reading := is_card_open()
	if menu.visible and menu.section == "today" and menu.page == "overview":
		_news.mark_read()
	_news.visible = _news.is_unread() and not is_reading and not _builder.is_open and not (Controls.is_pad and _medal_card.visible)
	_news.pass_time(get_process_delta_time())
	_card.visible = not target.is_empty() and not is_reading
	_next_step_words.text = Controls.fill(GardenWords.next_step(Session.garden, Session.today()))
	var outing := Session.outing_clue()
	if outing != "" and not Session.is_outing_done():
		_next_step_words.text = outing
	elif Place.here.id == Place.HOME and Session.garden.project.current != "":
		_next_step_words.text = Session.garden.project.clue(Session.clock.day)
	if Place.here.id == Place.HOME and Session.garden.first_days.enabled and Session.clock.day <= 7:
		if Session.trail_leader == Session.own_id():
			_next_step_words.text = "Follow Clover toward the garden gate. She'll wait for you."
		elif Session.clock.day > 1 or Session.garden.first_days.pulled:
			_next_step_words.text = Session.garden.first_days.clue(Session.clock.day, Session.garden.festival_stops)
	_guide.follow(Session.garden, Session.clock.day, _belt.global_position)
	var ripe: bool = target.get("plant", 0) != 0 and Session.garden.is_ready(target["plant"])
	_guide.visible = not ripe and not _belt.indoors() and not _guide.is_done and Settings.show_guide and not is_reading and not _builder.is_open
	_next_step.visible = not _belt.indoors() and target.is_empty() and not _news.is_unread() and _next_step_words.text != "" and not _guide.visible and not is_reading and not _builder.is_open
	if _asked != "" and (is_reading or not _is_asking(_asked) or not Session.may_trade(Session.own_id()) or _first_target() != _asked):
		_asked = ""
	if _builder.is_open and not is_reading:
		_build_bar.show_actions()
	_prompt.text = "" if is_reading or _builder.is_open else Controls.fill(_prompt_text())
	_prompt.visible = _prompt.text != ""
	var top := _prompt_top()
	if _toolbar.visible:
		var height := _prompt.get_combined_minimum_size().y
		var bottom := size.y / 2.0 + top + height + 10.0 if _prompt.visible else 0.0
		_toolbar.fit_above(bottom, target.get("plant", 0) != 0)
		if _prompt.visible:
			top = minf(top, maxf(18.0, _toolbar.top() - size.y / 2.0 - height - 8.0))
	_prompt.offset_top = top
	_prompt.reset_size()
	_build_bar.visible = _builder.is_open and not is_reading
	if _card.visible:
		if target["plant"]:
			_card.show_plant(Session.garden, target["plant"], Session.today(), Session.snow_tonight())
		else:
			_card.show_soil(Session.garden, target["spot"], Session.clock.day, _guide.visible)
		_card.reset_size()
	var map_bottom := _minimap.get_parent_control().position.y + _minimap.custom_minimum_size.y
	_minimap.visible = (Settings.show_minimap and not is_reading and not _belt.indoors() and not _builder.is_open
		and (not _card.visible or _card.position.y >= map_bottom + 10))


func _prompt_text() -> String:
	if Session.is_in_bed(Session.own_id()):
		return ""
	if Session.seated.has(Session.own_id()):
		if Session.aiming.x:
			return _belt.game_prompt()
		if _belt.neighbor != "" and _belt.indoors():
			return "{interact}   Talk to %s\n{jump}   Get up" % Neighbor.find(_belt.neighbor).title
		return "{interact}   Get up" if _rested < REST_SECONDS else ""
	if _belt.indoors():
		return _belt.room_prompt()
	var first_action := _first_target()
	if first_action.begins_with("land/"):
		return ("%s\n%s" % [_land_prompt(first_action), _roamer_prompt()]).strip_edges()
	var wait_words: String = Market.GROUNDS.hint(Place.here, Session.clock.day, Session.clock.hour, Session.garden.market, Vector2(_belt.global_position.x, _belt.global_position.z))
	if wait_words != "":
		var photo := _roamer_prompt()
		return photo if photo != "" else wait_words
	if first_action == "stump":
		var cones: int = Session.garden.market.materials.get("pinecone", 0)
		return "{interact}   Leave %d pinecones" % Market.HAZEL_CONES if cones >= Market.HAZEL_CONES else "Bring %d pinecones for the stump   ·   You have %d\nLook for them under the trees." % [Market.HAZEL_CONES, cones]
	if first_action.begins_with("local/"):
		return "{interact}   " + Market.LOCAL.FINDS[first_action.get_slice("/", 1)]["verb"]
	if first_action.begins_with("project/"):
		return "{interact}   " + Session.garden.project.action(Session.clock.day, Session.clock.hour)
	var project := Session.garden.project
	if Place.here.id == Place.HOME and project.action(Session.clock.day, Session.clock.hour) == "Wave":
		if Vector2(_belt.global_position.x, _belt.global_position.z).distance_to(project.point()) <= project.REACH:
			return "{wave}   " + ("Launch the kite" if project.PROJECTS[project.current].kind == "kite" else "Call the new tenant")
	if first_action.begins_with("outing/display/"):
		return "{interact}   Change the miniature"
	if first_action.begins_with("outing/"):
		return "{interact}   " + Session.garden.outing.action(Session.clock.hour, Session.garden.market)
	var outing := Session.garden.outing
	if outing.active("moths") and Session.clock.hour >= Market.FIREFLY_HOUR:
		if Vector2(_belt.global_position.x, _belt.global_position.z).distance_to(outing.MOTHS[outing.variant]) <= outing.REACH:
			return "{wave}   Stir the moonflowers"
	if Session.garden.outing.active("frog"):
		var feet := Vector2(_belt.global_position.x, _belt.global_position.z)
		if feet.distance_to(Session.garden.outing.FROG) <= Session.garden.outing.REACH:
			return "{wave}   Wave to the frog"
	if first_action != "":
		if first_action == "cut" and _belt.tool != Garden.Tool.SHEARS:
			return "{interact}   Take out the shears"
		if first_action in ["pond", "cottage"] and Session.garden.first_days.perch != "":
			return "{interact}   Move Clover's perch here for free"
		return "{interact}   " + Session.garden.first_days.ACTIONS[first_action]
	var target := _story_spot
	if WindSignal.WHEELS.has(target):
		var so_far := WindSignal.spell(_turns) + "…" if _turns != "" else "Three turns make a message."
		return "{interact}   Turn the %s wheel\n%s" % ["sun" if target == WindSignal.SUN else "moon", so_far]
	if target == "festival":
		var is_open := FestivalEvening.may_add(Session.garden.market.folk, Session.clock.day, Session.own_id())
		return "{interact}   " + (FestivalEvening.about(Session.clock.day)["prompt"] if is_open else "See what you brought")
	if target == "bell":
		if FestivalEvening.can_begin(Session.garden.market.folk, Session.clock.day, Session.clock.hour):
			return "{interact}   " + FestivalEvening.about(Session.clock.day)["bell"]
		return "{interact}   Ring the garden bell"
	if target != "":
		return "{interact}   " + STORIES.TALES[target].action
	if _hive:
		var piece := Session.garden.layout.pieces[_hive]
		if piece.has("honey"):
			var action := "{interact}" if Settings.tap_to_hold else "Hold {interact}"
			return "Filling the jar…" if _pour > 0.0 else "%s   Bottle %s" % [action, Market.HONEY[piece.honey].name.to_lower()]
		if not _belt.brush_target and not _belt.is_brushing():
			return "Honeycomb   %d / %d   ·   Flowers speed it up" % [piece.get("comb", 0), Garden.FULL_COMB]
	if _belt.at_fish_point:
		if not Session.has_fish_point():
			if _belt.pet_target != "":
				return _belt.pet_prompt()
			var market := Session.garden.market
			if market.helper() == "puddle" and market.companion_mode("puddle") == "follow" and Session.fish_sense() != "":
				return "Puddle is looking for a fish…"
			return "The pond is quiet. Check again tomorrow."
		if _belt.tool != Garden.Tool.ROD:
			return ("{right_tool}   Take the fishing rod\n%s" % _belt.pet_prompt()).strip_edges()
		match Session.cork:
			Session.FloatState.WAITING: return "Watch the cork for a bite…"
			Session.FloatState.BITE: return "{use_tool}   A bite! Reel in"
			_: return ("{use_tool}   Cast into the bubbles\n%s" % _belt.pet_prompt()).strip_edges()
	if _at_rack():
		return "{interact}   Browse garden ribbons"
	if _belt.is_at_mailbox:
		return "{interact}   Check mailbox" if Session.garden.market.post.pending.is_empty() and not Session.garden.market.post.is_unread else "{interact}   Read new mail"
	if _belt.doorstep != "":
		var is_in: bool = NeighborDay.now(_belt.doorstep)["at"] == NeighborDay.At.HOME
		return ("{interact}   Knock at %s’s door" if is_in else "{interact}   Look in at %s’s home") % Neighbor.find(_belt.doorstep).title
	if _belt.is_at_door:
		if Settings.show_guide and Session.clock.day <= GuideCard.LAST_DAY:
			return "{interact}   Enter cottage\nSleep by the quilt when you’re ready for morning."
		return "{interact}   Enter cottage"
	if _belt.neighbor != "":
		return "{interact}   Talk to %s" % Neighbor.find(_belt.neighbor).title
	if _belt.closed_stall != "":
		return "{interact}   Use %s’s honesty box" % Neighbor.find(_belt.closed_stall).title
	if _belt.is_at_tunnel:
		return "{interact}   Take the Mole Road to another garden"
	if Session.aiming.x:
		return _belt.game_prompt()
	if _world and not _belt.is_brushing() and not _belt.brush_target:
		var camera := get_viewport().get_camera_3d()
		var focus := _world.wildlife.focus(camera, get_viewport_rect())
		if focus.has("guest") and (not focus.known or outing.active("wings")):
			var is_new_roamer: bool = _world.wildlife.subject(focus.guest) is Roamer and not focus.known
			var photo := "{camera}   Photograph it for the journal" if is_new_roamer else "{camera}   Photograph the %s" % focus.animal
			return ("%s\n%s" % [photo, _belt.pet_prompt()]).strip_edges()
		if focus.has("hint") and _belt.target.is_empty() and _belt.pet_target == "":
			return "{camera}   Wildlife photo"
	if _belt.is_brushing():
		return ""
	if _belt.unnamed_target:
		return ("{interact}   Name this %s\n%s" % [Session.garden.species_of(_belt.unnamed_target).title, _offer_prompt().replace("\n\n", "\n")]).strip_edges()
	if _belt.brush_target:
		var action := "Brush the flowers%s" % (" of %d plants" % _belt.brush_count if _belt.brush_count > 1 else "")
		if _belt.cross_target:
			action = "Cross it with %s" % _parent_title(_belt.pollen_from)
		elif not _belt.brush_count:
			action = "Take pollen for %s" % _parent_title(_belt.cross_partner)
		elif _belt.cross_partner:
			action += ", and take pollen for %s" % _parent_title(_belt.cross_partner)
		return ("{interact}   %s\n%s" % [action, _offer_prompt().replace("\n\n", "\n")]).strip_edges()
	if _belt.cross_partner and _belt.pollen_from:
		return ("Pollen on the brush. Now brush %s\n%s" % [_parent_title(_belt.cross_partner), _offer_prompt().replace("\n\n", "\n")]).strip_edges()
	if _belt.seat_target != Session.NO_SEAT:
		return ("%s\n{interact}   Sit down" % _offer_prompt()).strip_edges()
	if _belt.pet_target != "":
		return ("%s\n%s" % [_offer_prompt(), _belt.pet_prompt()]).strip_edges()
	if _offer_prompt() == "" and Session.garden.plants.has(_belt.pollen_from):
		return "%s pollen on the brush" % Species.capitalized(Cross.parent_title(Cross.parent_of(Session.garden.plants[_belt.pollen_from])))
	return _offer_prompt()


## For an animal in view that is still missing from the journal. It goes before the words about a place.
func _roamer_prompt() -> String:
	if not _world or _belt.is_brushing():
		return ""
	var focus := _world.wildlife.focus(get_viewport().get_camera_3d(), get_viewport_rect())
	if focus.has("guest") and not focus.known and _world.wildlife.subject(focus.guest) is Roamer:
		return "{camera}   Photograph it for the journal"
	return ""


func _parent_title(plant: int) -> String:
	return "the " + Cross.parent_title(Cross.parent_of(Session.garden.plants[plant]))


## What the tool in hand would do here.
func _offer_prompt() -> String:
	var offer := _belt.offer
	if offer.is_empty() or offer["text"] == "":
		return ""
	if offer["can"]:
		if _belt.picks_dig_count():
			return "{use_tool}   %s\n{right_tool}   Dig %s at once" % [offer["text"], _belt.next_dig_count()]
		# A moist square may still have room for an optional top-up.
		if _belt.tool == Garden.Tool.CAN and _belt.target.get("plant", 0):
			var id: int = _belt.target["plant"]
			var moisture := Session.garden.soil_under(id, "moisture")
			if moisture >= Garden.SEED_DAMP and Session.garden.species_of(id).water_score(moisture) >= Garden.THIRSTY:
				return "Well watered  ·  {use_tool}  Top up"
		var action := "%s   %s" % ["{hold}" if offer["hold"] or _belt.node_target else "{use_tool}", offer["text"]]
		if offer["tool"] < 0:
			return action
		var suggestion := "{right_tool}   Take the %s" % Garden.TOOL_NAMES[offer["tool"]]
		if offer["tool"] == Garden.Tool.BASKET:
			return suggestion + "\n" + action
		return ("%s\n%s\n%s" % [offer["advice"], suggestion, action]).strip_edges()
	if offer["tool"] >= 0:
		return "%s\n{right_tool}   Take the %s" % [offer["text"], Garden.TOOL_NAMES[offer["tool"]]]
	return offer["text"]


## For the first find of a material that brings recipes with it.
static func _news_of(recipes: Array[String]) -> String:
	return "" if recipes.is_empty() else "\n%s in Craft." % ("1 new recipe" if recipes.size() == 1 else "%d new recipes" % recipes.size())


## Gathering goes on for a few more snips, so the news stays under the count that they bring.
func _kept_news(news: String) -> String:
	if news != "":
		_kept = news
		_kept_until = Time.get_ticks_msec() + 5000
	return _kept if Time.get_ticks_msec() < _kept_until else ""


func _show_toast(text: String, is_long := false) -> void:
	if _medal_card.visible or not _medals.is_empty() or _trip.visible:
		_waiting_toast = text
		return
	if is_long != _toast_is_long:
		_toast_is_long = is_long
		_match_words()
	_toast.text = Controls.fill(text)
	_toast.reset_size.call_deferred()
	if _toast_tween:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	# Longer notes stay long enough to read.
	_toast_tween.tween_interval(maxf(3.2, text.length() * 0.05))
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.8)


func _show_notes(notes: Array[String]) -> void:
	_morning_report.assign(notes)
	var lines := _news_lines()
	menu.set_morning(_news_title(), lines)
	_news.show_news(_news_title(), lines)


func _news_title() -> String:
	if _is_new_here:
		return "Welcome to %s" % Place.here.title
	return "Today’s news"


## Something in the news changed, or what the keys are called.
func _tell_news() -> void:
	var lines := _news_lines()
	menu.set_morning(_news_title(), lines)
	_news.set_lines(lines)


## The report, led by whatever there is to look for today. Key names are filled in when shown.
func _news_lines() -> Array[String]:
	var lines: Array[String] = _morning_report.duplicate()
	if Session.outing_clue() != "" and not Session.is_outing_done():
		lines.push_front(Session.outing_clue())
	var grounds_news: String = Market.GROUNDS.news(Place.here, Session.garden.market, Session.clock.day, Session.weather)
	if grounds_news != "":
		lines.push_front(grounds_news)
	for material in RawMaterial.all():
		if material.garden == Place.here.id and not Session.garden.market.materials.has(material.id):
			lines.append("Look for %s. In all the gardens, %s turns up only here." % [material.nodes, material.title] if not material.title.ends_with("s") or material.title == "moss"
				else "Look for %s. In all the gardens, %s turn up only here." % [material.nodes, material.title])
	if Place.here.id == Place.HOME and Session.garden.project.current != "":
		lines.push_front(Session.garden.project.clue(Session.clock.day))
	if Place.here.id == Place.HOME and Session.clock.day in [2, 3, 4, 6, 7] and Session.garden.first_days.enabled:
		lines = _morning_report.duplicate()
		lines.push_front(Session.garden.first_days.clue(Session.clock.day))
	# The card has room for two, and a find is the rarest news of all.
	var rare: Array[String] = []
	for variety in Variety.all():
		rare.append_array([GardenWords.find_note(variety), GardenWords.reveal_note(variety)])
	for cross in Cross.all():
		rare.append(GardenWords.cross_note(cross))
	for note in lines:
		for species: String in OwnBloom.SHAPES:
			if note.begins_with(GardenWords.NEW_BLOOM % species):
				rare.append(note)
	for note in rare:
		if note in lines:
			lines.erase(note)
			lines.push_front(note)
	for i in range(Session.garden.market.todays_notes.size() - 1, -1, -1):
		var entry := Session.garden.market.todays_notes[i]
		lines.erase(entry)
		lines.push_front(entry)
	return lines


func _refresh_sleepers() -> void:
	_refresh_friends()
	var is_turning_in := not _bedtime.visible and Session.is_in_bed(Session.own_id())
	if _bedtime.visible != Session.is_in_bed(Session.own_id()):
		Sounds.play("door", -3.0)
	_bedtime.visible = Session.is_in_bed(Session.own_id())
	if is_turning_in:
		menu.close()
	if not _bedtime.visible:
		return
	var awake: Array[String] = []
	for id in Session.roster:
		if not Session.is_in_bed(id):
			awake.append(Session.roster[id]["name"])
	_bedtime_words.text = "Tucked in. Still up: %s.\n\n{interact}   Get up again" % ", ".join(awake)
	_bedtime_words.text = Controls.fill(_bedtime_words.text)


## Everybody needs a moment to gather. The world changes behind a soft curtain.
func _draw_curtain(kind: Dictionary) -> void:
	var curtain := ColorRect.new()
	curtain.color = Color(0.11, 0.1, 0.2)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(curtain)
	var words := CozyTheme.heading("%s\n%s" % [kind["title"], kind["curtain"]], 38)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.add_theme_color_override("font_color", Palette.CREAM)
	curtain.add_child(words)
	var tween := create_tween()
	tween.tween_interval(2.4)
	tween.tween_property(curtain, "modulate:a", 0.0, 1.2)
	tween.tween_callback(curtain.queue_free)
