class_name TalkCard
extends PanelContainer
## Talking with a neighbor in person, at the stall, at home or wherever you meet: what they say,
## what they would like, and the things you do together. What they sell is one button away.

signal closed
signal starter_requested(action: String)
signal story_requested(who: String, stage: int)
signal stall_wanted(who: String)

const STORIES := preload("res://src/garden/neighbor_stories.gd")
const WIDTH := 640.0
const STALL_WORDS := {"bramble": "Sell or make something", "pip": "Look at the seeds", "burdock": "Look at the tools", "wren": "Look at the shelf"}

var neighbor: Neighbor

var _title := CozyTheme.heading("", 30)
var _role := CozyTheme.note()
var _keepsake := TextureRect.new()
var _speech := Label.new()
var _note := CozyTheme.note()
var _wish := PanelContainer.new()
var _wish_words := Label.new()
var _wish_note := CozyTheme.note()
var _give := CozyTheme.button("", func() -> void: Session.trade("give", neighbor.id))
var _options := VBoxContainer.new()
var _story := CozyTheme.secondary(CozyTheme.button("Hear a story", _toggle_story))
var _shop := CozyTheme.button("", func() -> void: stall_wanted.emit(neighbor.id))
var _chapter := CozyTheme.button("", _advance_story)
var _bye := CozyTheme.secondary(CozyTheme.button("Goodbye for now", step_back))
var _telling := false
var _tea := false
## A tale by the fire: its pages, and which one is open.
var _tale: Array = []
var _page := 0
var _said_before := ""
var _line := {}
var _facts := {}
## Where you are with Wren's wind wheels: "", "invite" or "plan". The clue is for this player alone.
var _wheels := ""
static var _clue := WindSignal.LOOSE


func _ready() -> void:
	add_child(CardFocus.new())
	custom_minimum_size.x = WIDTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	column.add_child(top)
	_keepsake.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	top.add_child(_keepsake)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_title)
	_role.autowrap_mode = TextServer.AUTOWRAP_OFF
	_role.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_role)
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.add_theme_font_size_override("font_size", 23)
	column.add_child(_speech)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_note)

	_wish.add_theme_stylebox_override("panel", CozyTheme.slip(true))
	var wish_row := HBoxContainer.new()
	wish_row.add_theme_constant_override("separation", 14)
	_wish.add_child(wish_row)
	var wish_text := VBoxContainer.new()
	wish_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wish_text.add_theme_constant_override("separation", 0)
	_wish_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wish_text.add_child(_wish_words)
	wish_text.add_child(_wish_note)
	wish_row.add_child(wish_text)
	_give.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wish_row.add_child(_give)
	column.add_child(_wish)

	_options.add_theme_constant_override("separation", 8)
	column.add_child(_options)
	column.add_child(preload("res://src/ui/trip_strip.gd").new())
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	bottom.add_child(_story)
	bottom.add_spacer(false)
	for button: Button in [_chapter, _bye, _shop]:
		bottom.add_child(button)
	column.add_child(bottom)
	visible = false
	Session.garden_changed.connect(_on_garden_changed)
	Session.permissions_changed.connect(func() -> void:
		if visible:
			refresh())


func _on_garden_changed(patch: Dictionary) -> void:
	if not visible:
		return
	if not _telling and not _tea:
		if patch.has("outing") and patch.get("find") == {"pip": "ribbon", "bramble": "tea"}.get(neighbor.id):
			say(patch.discovery)
		if patch.has("project") and Session.garden.project.decided and Session.garden.project.PROJECTS[Session.garden.project.current].who == neighbor.id:
			say(patch.discovery)
		if neighbor.id == "bramble" and patch.get("find") in ["pot", "share"]:
			say(patch.discovery)
	if patch.has("market") or patch.has("flag") or patch.has("outing") or patch.has("project") or patch.has("first_days"):
		refresh()


func open(neighbor_id: String) -> void:
	_telling = false
	_tea = false
	_tale = []
	neighbor = Neighbor.find(neighbor_id)
	_greet()
	visible = true
	CozyTheme.reveal(self)
	Session.is_talking = true
	refresh()
	(_shop if _shop.visible else _bye).grab_focus()
	if NeighborDay.now(neighbor_id)["at"] == NeighborDay.At.TEA and _options.get_child_count() > 0:
		(_options.get_child(0) as Control).grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	Session.is_talking = false
	closed.emit()


func say(text: String) -> void:
	if not _telling:
		_speech.text = text


func _greet() -> void:
	var project := Session.garden.project
	var day := Session.clock.day
	var is_asking: bool = Place.here.id == Place.HOME and project.busy(neighbor.id, day)
	var folk := Session.garden.market.folk
	if NeighborDay.now(neighbor.id)["at"] == NeighborDay.At.FEAST and folk.met.has(neighbor.id):
		_line = {}
		_wheels = ""
		say(FestivalEvening.line(folk, neighbor.id, day, Session.own_id(), folk.chats_today(neighbor.id, Session.garden.market.nights)))
		Session.hear(neighbor.id, 0)
		return
	if NeighborDay.now(neighbor.id)["at"] == NeighborDay.At.TEA:
		_line = {}
		_wheels = ""
		var words: Array = WinterEvening.WORDS["after" if folk.fire["tale"] else "arrive"][neighbor.id]
		say(words[(folk.tales.get(neighbor.id, 0) + folk.chats_today(neighbor.id, Session.garden.market.nights)) % words.size()])
		Session.hear(neighbor.id, 0)
		return
	if is_asking:
		say(project.question())
		return
	_chat()
	if neighbor.id == "bramble" and Place.here.id == Place.HOME and Session.garden.first_days.enabled:
		if day in [1, 3] or (day >= 7 and Session.garden.first_days.toast == "" and day < 14):
			_line = {}
		match day:
			1: say("See the picnic stump out back? We share our first cuttings there. Have a pot of cress for your doorstep!")
			3: say("I've buttered the bread. A little cress would be lovely. There's a place for you either way.")
		if day >= 7 and day < 14 and Session.garden.first_days.toast == "":
			say("The kettle's on. Come as you are!" if day == 7 else "I've kept your cup warm. Still time for tea!")


## Something about today. A line with a question in it lets you ask.
func _chat() -> void:
	_line = {}
	_wheels = ""
	if not Session.garden.market.folk.met.has(neighbor.id):
		say(neighbor.hello)
		Session.hear(neighbor.id, 0)
		return
	var folk := Session.garden.market.folk
	if neighbor.id == "wren" and Session.garden.market.stories.get("wren", 0) == STORIES.RESTORED:
		if not folk.signal_asked:
			_wheels = "invite"
			say(WindSignal.INVITE)
			return
		if folk.flag != folk.flag_told:
			say(WindSignal.MESSAGES[folk.flag][1])
			Session.send_signal(WindSignal.TOLD, Vector2.ZERO)
			return
	_facts = NeighborTalk.here_and_now(neighbor.id)
	_line = NeighborTalk.pick(neighbor.id, _facts, Session.garden.market.folk)
	say(NeighborTalk.words(_line["say"], _facts, _line))
	Session.hear(neighbor.id, NeighborTalk.key_of(neighbor.id, _line))


func _ask() -> void:
	say(NeighborTalk.words(_line["answer"], _facts, _line))
	_line = {}
	refresh()
	(_shop if _shop.visible else _bye).grab_focus()


func _plan(step: String, words: String) -> void:
	_wheels = step
	say(words)
	refresh()
	var buttons := _options.find_children("*", "Button", true, false)
	(buttons[0] if step == "plan" else _bye).grab_focus()


func _list_wheels(folk: Folk) -> void:
	if _wheels == "invite":
		_offer("“Let's teach them.”", _plan.bind("plan", WindSignal.PLAN))
	elif _wheels == "plan":
		for pattern: String in WindSignal.CLUES:
			_offer("“%s.”" % WindSignal.title(pattern), func() -> void:
				_clue = WindSignal.CLUES[pattern]
				Session.send_signal(WindSignal.ASKED, Vector2.ZERO)
				_plan("", _clue))
		_offer("“Surprise me.”", func() -> void:
			_clue = WindSignal.LOOSE
			Session.send_signal(WindSignal.ASKED, Vector2.ZERO)
			_plan("", _clue))
		_offer("“Maybe later.”", _plan.bind("", "No hurry. The wind will still be there. It's very patient, for something that never sits down."))
	elif folk.signal_asked and folk.flag == "":
		_offer("“How do the wheels work again?”", func() -> void: say(_clue))
	elif folk.first_flag != "":
		_offer("“Remember our first flag?”", say.bind("“%s.” I've drawn it in my weather book, under Fair, with a little waving." % WindSignal.title(folk.first_flag)))


func refresh() -> void:
	var market := Session.garden.market
	var focused := get_viewport().gui_get_focus_owner()
	var kept := str(focused.get_meta("option", "")) if focused and is_ancestor_of(focused) else ""
	MenuParts.clear(_options)
	var stage: int = market.stories.get(neighbor.id, STORIES.INTRO)
	_story.text = "That's all for now" if _telling else ["Hear a story", "Read clue", "Return find", "Our story"][stage]
	_story.visible = not _tea
	_chapter.visible = _telling and stage in [STORIES.INTRO, STORIES.RETURN]
	_note.visible = _telling and stage in [STORIES.SEARCH, STORIES.RESTORED]
	_keepsake.visible = _telling
	_role.visible = not _telling
	_bye.visible = not _telling
	_bye.text = "Back" if _tea else "Goodbye for now"
	_shop.visible = not _telling and not _tea and NeighborDay.is_at_stall(neighbor.id)
	_shop.text = STALL_WORDS[neighbor.id]
	_wish.visible = market.requests.has(neighbor.id) and not _telling and not _tea
	_title.text = STORIES.TALES[neighbor.id].title if _telling else neighbor.title
	_role.text = neighbor.bond_words(market)
	if _telling:
		_story_page(market, stage)
	elif _tea:
		_list_tea(market)
	elif not _tale.is_empty() or NeighborDay.now(neighbor.id)["at"] == NeighborDay.At.TEA:
		_story.hide()
		_wish.hide()
		_list_fireside()
	else:
		if _wish.visible:
			_show_wish(market)
		if _line.has("reply"):
			_offer("“%s”" % _line["reply"], _ask)
		if neighbor.id == "wren":
			_list_wheels(market.folk)
		if neighbor.trade == Neighbor.Trade.WEATHER:
			_offer("“What's the weather up to?”", func() -> void: say(GardenWords.outlook(Session.weather, Session.clock.day)))
		if Place.here.id == Place.HOME:
			_list_together()
	reset_size()
	if _telling:
		(_chapter if _chapter.visible else _story).grab_focus()
		return
	for button: Button in _options.find_children("*", "Button", true, false):
		if kept != "" and button.get_meta("option", "") == kept:
			button.grab_focus()
			return
	if not focused or not is_ancestor_of(focused) or not focused.is_visible_in_tree() or focused.is_queued_for_deletion():
		(_shop if _shop.visible else _bye).grab_focus()


func _offer(text: String, action: Callable) -> void:
	var button := CozyTheme.button(text, action)
	button.set_meta("option", text)
	_options.add_child(button)


## By the fire there is time for a tale, once somebody has poured the tea.
func _list_fireside() -> void:
	var fire := Session.garden.market.folk.fire
	if not _tale.is_empty():
		if _page < _tale.size() - 1:
			_offer("“Go on.”", _turn_page.bind(_page + 1))
		return
	if fire["tale"]:
		return
	if fire["cups"].is_empty():
		_note.text = "The kettle is on the hearth. Pour the tea, and there may be a story in it."
		_note.show()
		return
	_offer("“Tell me a story.”", func() -> void:
		_tale = WinterEvening.tale(Session.garden.market.folk)
		_turn_page(0))


func _turn_page(page: int) -> void:
	_page = page
	say(_tale[page])
	if page == _tale.size() - 1:
		Session.homely("tale")
	refresh()
	var buttons := _options.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return not button.is_queued_for_deletion())
	(buttons[0] if page < _tale.size() - 1 and not buttons.is_empty() else _bye).grab_focus()


## What there is to do together today.
func _list_together() -> void:
	var day := Session.clock.day
	var project := Session.garden.project
	var outing := Session.garden.outing
	var first := Session.garden.first_days
	if project.busy(neighbor.id, day):
		_line = {}
		for option in 2:
			_offer(project.PROJECTS[project.current].options[option], starter_requested.emit.bind(project.token(option)))
	if neighbor.id == "bramble":
		var action := first.stall_action(day)
		if action != "":
			_offer("Take a free cress pot" if action == "pot" else "Give one cress cutting for sandwiches", starter_requested.emit.bind(action))
	if outing.day == day:
		if neighbor.id == "bramble" and outing.active("tea"):
			_offer("Share a cup and a story", starter_requested.emit.bind(outing.token()))
		if neighbor.id == "pip" and outing.active("ribbon") and outing.stage == 1:
			_offer("Return the windblown ribbon", starter_requested.emit.bind(outing.token()))
	if neighbor.id == "bramble" and day >= 7:
		_offer("Join for tea" if first.toast == "" else "Our toast", func() -> void:
			_tea = true
			_said_before = _speech.text
			refresh())
	if not project.busy(neighbor.id, day):
		for key in project.completed:
			var past: Dictionary = project.PROJECTS[key]
			if past.who == neighbor.id:
				var pick: int = project.completed[key]
				_offer("Remember together · " + past.options[pick], say.bind(past.memory[pick]))


func _list_tea(market: Market) -> void:
	var first := Session.garden.first_days
	if first.toast != "":
		var line := "To friends! I tied a blue bow on the table." if first.toast == "friends" else "To the garden! A daisy for the table."
		var tomorrow := Session.weather.on(Session.clock.day + 1)
		say(line + (" Rain tomorrow. Listen for frogs by the pond." if tomorrow.is_wet() else " Tomorrow, try the pond path with your camera."))
		_options.add_child(CozyTheme.note("Thank you for the %s!" % Species.find(first.offering).item if first.offering != "" else "Your company was enough."))
		return
	say(first.memory() + " Shall we raise our cups?")
	for who: String in first.TOASTS:
		_offer("To friends!" if who == "friends" else "To the garden!", starter_requested.emit.bind(who))
	if first.offering != "":
		_options.add_child(CozyTheme.note("One %s for the table. Thank you!" % Species.find(first.offering).item))
	elif Session.may_trade(Session.own_id()):
		var shown := 0
		for crop: String in market.stores:
			if market.spare(crop) > 0 and shown < 4:
				shown += 1
				_offer("Share one %s before the toast" % Species.find(crop).item, starter_requested.emit.bind("bring/" + crop))


func _show_wish(market: Market) -> void:
	var request := market.requests[neighbor.id]
	var species := Species.find(request["species"])
	var have := market.count_of(species.id)
	_wish_words.text = neighbor.request_text(market)
	_wish_note.text = StallCard.wish_terms(request, have)
	_give.text = "Hand over %d" % request["count"]
	_give.disabled = have < request["count"] or not Session.may_trade(Session.own_id())


func _toggle_story() -> void:
	if not _telling:
		_said_before = _speech.text
	_telling = not _telling
	if not _telling:
		_speech.text = _said_before
	refresh()
	if not _telling:
		_story.grab_focus()


func _advance_story() -> void:
	var stage: int = Session.garden.market.stories.get(neighbor.id, STORIES.INTRO)
	if stage in [STORIES.INTRO, STORIES.RETURN]:
		story_requested.emit(neighbor.id, stage)


func _story_page(market: Market, stage: int) -> void:
	var tale: Dictionary = STORIES.TALES[neighbor.id]
	match neighbor.id:
		"pip": _keepsake.texture = ToolIcons.plant(Species.find("calendula"), 76)
		"bramble": _keepsake.texture = ToolIcons.item("pie_pumpkin", 76)
		"burdock": _keepsake.texture = ToolIcons.item("wood", 76)
		"wren": _keepsake.texture = ToolIcons.item("wind_bells", 76)
	match stage:
		STORIES.INTRO:
			_speech.text = tale.opening
			_chapter.text = "How can I help?"
		STORIES.SEARCH:
			_speech.text = tale.clue
			_note.text = Controls.fill("Face the %s and press {interact}.") % tale.item
		STORIES.RETURN:
			_speech.text = tale.returning
			_chapter.text = "Let's do it!"
		STORIES.RESTORED:
			_speech.text = tale.finish
			_note.text = "Grand Botanical Garden · %d of 4 restored. Visit the bell by the market path." % STORIES.restored(market.stories)


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		step_back()


func step_back() -> void:
	if _telling:
		_toggle_story()
	elif _tea:
		_tea = false
		say(_said_before)
		refresh()
	else:
		close()
