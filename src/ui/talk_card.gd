class_name TalkCard
extends VBoxContainer
## Talking with a neighbor in person, at the stall, at home or wherever you meet. A box along the
## bottom of the screen has their face and at most three lines at a time. More than that goes on the
## next page. After the last page there are answers to choose from: what they would like, what you can
## do together, their stall, or goodbye.

signal closed
signal starter_requested(action: String)
signal story_requested(who: String, stage: int)
signal stall_wanted(who: String)

const STORIES := preload("res://src/garden/neighbor_stories.gd")
const LINES := 3
const WIDTH := 1060.0
const EDGE := 56.0
const FACE := Vector2(156, 176)
const CHOICES_WIDTH := 470.0
const FONT_SIZE := 24
const THANKS_SECONDS := 2.0
## Letters in a second. A press shows the rest at once.
const PACE := 85.0
## A press meant for the last words must not choose the first answer that comes up under it.
const PAUSE_MS := 220
## Things to talk about at once. The others wait behind "And another thing".
const TOPICS := 4
const STALL_WORDS := {"bramble": "Sell or make something", "pip": "Look at the seeds", "burdock": "Look at the tools", "wren": "Look at the shelf"}
## What they say to a find or a gift that was handed over in person.
const IN_PERSON := {
	"pot": "There you are, one pot of cress! It'll be by your cottage door before you are. Look in on it tomorrow, it's a quick one.",
	"share": "Oh, smell that! One sprig for each sandwich. I've saved you a seat, and the seat's saved you a crust.",
	"ribbon": "My ribbon! I'm tying it on with three knots this time. One for the wind, one for luck, and one for a very persuasive sparrow.",
}

const KEEPSAKES := {"bramble": "pie_pumpkin", "burdock": "wood", "wren": "wind_bells"}
const FRIEND_FIRST := "Oh, somebody's just brought me some! Aren't you all kind."

var neighbor: Neighbor

var _title := CozyTheme.heading("", 28)
var _role := CozyTheme.note()
var _keepsake := TextureRect.new()
var _face := GnomePortrait.new()
var _speech := Label.new()
var _next := CozyTheme.secondary(CozyTheme.button("", advance))
var _panel := PanelContainer.new()
var _note := CozyTheme.note()
var _options := VBoxContainer.new()
var _shop := CozyTheme.button("", func() -> void: stall_wanted.emit(neighbor.id))
var _bye := CozyTheme.secondary(CozyTheme.button("“Goodbye for now.”", close))

## What is being talked about: "favor", "project", "story", "tea", "wheels", "plan", "tale", "memories" or
## "more". Empty when anything may come next.
var _topic := ""
var _pages: PackedStringArray = [""]
var _page := 0
## Letters of this page that are there already.
var _shown := 0.0
var _answers_since := 0
## A fact to go with the last words, such as where to look.
var _aside := ""
## How many things to talk about were in the first list.
var _told_topics := 0
## The favor was handed over from here, so the thanks are for this player. They are here in a moment,
## unless a friend was first.
var _is_giving := false
var _giving_left := 0.0
## This player chose something to do together, so the answer is for them.
var _is_doing := false
## What to choose from: words, what follows, and whether it is the main thing.
var _answers: Array[Array] = []
## The line from data/talk that was said last, and what was true then.
var _line := {}
var _facts := {}
## The first answer follows what was said, so start there and not at the stall.
var _leads := false
var _is_keepsake := false
## The clue for Wren's wind wheels is for this player alone.
static var _clue := WindSignal.LOOSE
## Neighbor id -> the favor they brought up last. After that it waits until you ask, or can do it.
static var _asked: Dictionary[String, String] = {}
## What each neighbor opened with on which day. Once is enough, and then they chat.
static var _opened: Dictionary[String, bool] = {}


func _ready() -> void:
	add_child(CardFocus.new())
	alignment = BoxContainer.ALIGNMENT_END
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 22)
	_panel.custom_minimum_size.x = CHOICES_WIDTH
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	add_child(_panel)
	var answers := VBoxContainer.new()
	answers.add_theme_constant_override("separation", 8)
	_panel.add_child(answers)
	answers.add_child(_note)
	_options.add_theme_constant_override("separation", 8)
	answers.add_child(_options)
	for button: Button in [_shop, _bye]:
		_fit(button)
		answers.add_child(button)

	var box := PanelContainer.new()
	box.gui_input.connect(_on_box_input)
	add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", CozyTheme.slip())
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(frame)
	_face.custom_minimum_size = FACE
	_face.part = GnomePortrait.Part.FACE
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_face)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 6)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	words.add_child(top)
	top.add_child(_title)
	_role.autowrap_mode = TextServer.AUTOWRAP_OFF
	_role.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(_role)
	top.add_spacer(false)
	_keepsake.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	top.add_child(_keepsake)
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_speech.add_theme_font_size_override("font_size", FONT_SIZE)
	words.add_child(_speech)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The button comes and goes, and the box stays as tall as it was.
	bottom.custom_minimum_size.y = 46
	words.add_child(bottom)
	bottom.add_child(preload("res://src/ui/trip_strip.gd").new())
	bottom.add_spacer(false)
	_next.size_flags_horizontal = Control.SIZE_SHRINK_END
	bottom.add_child(_next)
	visible = false
	Session.garden_changed.connect(_on_garden_changed)
	Session.permissions_changed.connect(_look_again)
	Controls.changed.connect(_name_key)
	get_viewport().size_changed.connect(_fit_window)


## Three lines are as much as fits. The rest goes on the next page, after a full sentence if it can.
## An empty line in the words always starts a new page.
static func pages_of(text: String, font: Font, font_size: int, width: float) -> PackedStringArray:
	var pages: PackedStringArray = []
	for part in text.split("\n\n", false):
		var page := ""
		for sentence in _sentences(part.strip_edges()):
			if _fits((page + " " + sentence).strip_edges(), font, font_size, width):
				page = (page + " " + sentence).strip_edges()
				continue
			if page != "":
				pages.append(page)
			page = ""
			for word in sentence.split(" ", false):
				var longer := (page + " " + word).strip_edges()
				if page != "" and not _fits(longer, font, font_size, width):
					pages.append(page)
					longer = word
				page = longer
		if page != "":
			pages.append(page)
	return pages if not pages.is_empty() else PackedStringArray([""])


static func _sentences(text: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var start := 0
	for i in text.length():
		if text[i] == " " and i > 0 and (text[i - 1] in ".!?" or (i > 1 and text[i - 1] in "'”)" and text[i - 2] in ".!?")):
			found.append(text.substr(start, i - start))
			start = i + 1
	found.append(text.substr(start))
	return found


static func _fits(text: String, font: Font, font_size: int, width: float) -> bool:
	var paragraph := TextParagraph.new()
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.width = width
	paragraph.add_string(text, font, font_size)
	return paragraph.get_line_count() <= LINES


func open(neighbor_id: String) -> void:
	neighbor = Neighbor.find(neighbor_id)
	_is_giving = false
	_is_doing = false
	_facts = {}
	_face.model.dress(neighbor.look)
	_title.text = neighbor.title
	_keepsake.texture = ToolIcons.plant(Species.find("calendula"), 34) if neighbor_id == "pip" else ToolIcons.item(KEEPSAKES[neighbor_id], 34)
	visible = true
	_fit_window()
	CozyTheme.reveal(self)
	Session.is_talking = true
	_greet()


func close() -> void:
	if not visible:
		return
	visible = false
	Session.is_talking = false
	closed.emit()


## Words from the garden, such as thanks for a favor. They never cut in on a story or a page that is
## still being read.
func say(text: String) -> void:
	if _is_giving:
		_is_giving = false
		_tell(text)
	elif _topic != "":
		return
	elif is_done():
		_tell(text)
	else:
		_pages.append_array(_split(text))
		refresh()


## Whether all has been said, and it is your turn.
func is_done() -> bool:
	return _page == _pages.size() - 1 and _speech.visible_characters < 0


## Shows the whole page, or goes on to the next one.
func advance() -> void:
	if is_done():
		return
	if _speech.visible_characters >= 0:
		_finish_page()
	else:
		_open_page(_page + 1)


## Straight to the answers.
func skip() -> void:
	if not is_done():
		_open_page(_pages.size() - 1)
		_finish_page()


## Back to where anything can come next, and from there out of the conversation.
func step_back() -> void:
	if not is_done():
		skip()
	elif _topic == "":
		close()
	else:
		_go_back()


func _process(delta: float) -> void:
	if not visible:
		return
	if _is_giving and _giving_left > 0.0:
		_giving_left -= delta
		if _giving_left <= 0.0:
			say(FRIEND_FIRST)
	var is_speaking := _speech.visible_characters >= 0
	_face.nod = 0.0 if not is_speaking or Settings.less_motion else 0.07 * sin(_shown * 0.22)
	if is_speaking:
		_shown += delta * PACE
		_speech.visible_characters = int(_shown)
		if _shown >= _speech.text.length():
			_finish_page()


## Says something new. "more" can have the "line" from data/talk with its replies, whether it
## "leads" to the first answer, and whether it is the "keepsake" story.
func _tell(text: String, topic := "", aside := "", more := {}) -> void:
	_topic = topic
	_aside = aside
	_line = more.get("line", {})
	_leads = more.get("leads", false) or _line.has("replies")
	_is_keepsake = more.get("keepsake", false)
	_pages = _split(text)
	_open_page(0)


func _split(text: String) -> PackedStringArray:
	return pages_of(text, _speech.get_theme_font("font"), FONT_SIZE, _speech.custom_minimum_size.x)


func _open_page(page: int) -> void:
	_page = page
	_speech.text = _pages[page]
	_shown = 0.0
	_speech.visible_characters = 0
	if Settings.less_motion:
		_finish_page()
	else:
		refresh()


func _finish_page() -> void:
	_speech.visible_characters = -1
	if is_done():
		_answers_since = Time.get_ticks_msec()
		if _topic == "tale":
			_topic = ""
			Session.homely("tale")
	refresh()


## The box is as wide as the window lets it, and three lines tall.
func _fit_window() -> void:
	var width := minf(WIDTH, get_viewport_rect().size.x - EDGE)
	custom_minimum_size.x = width
	_speech.custom_minimum_size = Vector2(width - FACE.x - 98.0, LINES * _speech.get_line_height(-1) + (LINES - 1) * _speech.get_theme_constant("line_spacing"))
	if visible and neighbor:
		# The lines break elsewhere now, so go on from the same place.
		var rest := "\n\n".join(_pages.slice(_page))
		_pages = _split(rest)
		_open_page(0)


# What they say first.


func _greet() -> void:
	var market := Session.garden.market
	var folk := market.folk
	var day := Session.clock.day
	var at: NeighborDay.At = NeighborDay.now(neighbor.id)["at"]
	var chats := folk.chats_today(neighbor.id, market.nights)
	if at == NeighborDay.At.FEAST and folk.met.has(neighbor.id):
		_tell(FestivalEvening.line(folk, neighbor.id, day, Session.own_id(), chats))
		Session.hear(neighbor.id, 0)
		return
	if at == NeighborDay.At.TEA:
		var words: Array = WinterEvening.WORDS["after" if folk.fire["tale"] else "arrive"][neighbor.id]
		_tell(words[(folk.tales.get(neighbor.id, 0) + chats) % words.size()])
		Session.hear(neighbor.id, 0)
		return
	var words := ""
	if not folk.met.has(neighbor.id):
		words = neighbor.hello
		Session.hear(neighbor.id, 0)
	if _is_busy() and _is_news("project"):
		_tell(_after(words, Session.garden.project.question()), "project")
		return
	if neighbor.id == "wren" and market.stories.get("wren", 0) == STORIES.RESTORED:
		if not folk.signal_asked and _is_news("wheels"):
			_tell(_after(words, WindSignal.INVITE), "wheels")
			return
		if folk.flag != folk.flag_told:
			_tell(WindSignal.MESSAGES[folk.flag][1])
			Session.send_signal(WindSignal.TOLD, Vector2.ZERO)
			return
	if market.stories.get(neighbor.id, 0) == STORIES.RETURN and _is_news("story"):
		_tell(_after(words, STORIES.TALES[neighbor.id].returning), "story", "", {"keepsake": true})
		return
	var invitation := _invitation(day)
	if invitation != "" and _is_news(invitation):
		_tell(_after(words, invitation), "", "", {"leads": true})
		return
	var wish := _wish_token()
	var brings_up: bool = wish != "" and _asked.get(neighbor.id, "") != wish
	var line := {}
	if words == "":
		_facts = NeighborTalk.here_and_now(neighbor.id)
		_facts["brief"] = brings_up
		line = NeighborTalk.pick(neighbor.id, _facts, folk)
		words = NeighborTalk.words(line["say"], _facts, line)
		Session.hear(neighbor.id, NeighborTalk.key_of(neighbor.id, line))
	if brings_up:
		_asked[neighbor.id] = wish
		_tell(_after(words, neighbor.request_text(market)), "favor")
	else:
		_tell(words, "", "", {"line": line})


## Whether they have not opened with this today.
func _is_news(what: String) -> bool:
	var token := "%d %s %d %s" % [Session.garden.get_instance_id(), neighbor.id, Session.clock.day, what]
	if _opened.has(token):
		return false
	_opened[token] = true
	return true


static func _after(first: String, second: String) -> String:
	return second if first == "" else first + "\n\n" + second


## Which favor it is, and whether you have it with you.
func _wish_token() -> String:
	var market := Session.garden.market
	if not market.requests.has(neighbor.id):
		return ""
	var request := market.requests[neighbor.id]
	return "%d %s %d %d %s" % [Session.garden.get_instance_id(), request["species"], request["count"], request.get("day", 0), market.count_of(request["species"]) >= request["count"]]


## Something for today only, or that they are waiting to begin with you.
func _invitation(day: int) -> String:
	if Place.here.id != Place.HOME:
		return ""
	var outing := Session.garden.outing
	var first := Session.garden.first_days
	if neighbor.id == "pip" and _has_ribbon():
		return "Wait. Is that... is that my RIBBON? I chased it all the way to the gate and then I ran out of legs!"
	if neighbor.id != "bramble":
		return ""
	if first.enabled:
		match day:
			1:
				if first.stall_action(day) == "pot":
					return "See the picnic stump out back? We share our first cuttings there. Have a pot of cress for your doorstep!"
			3:
				if first.stall_action(day) == "share":
					return "I've buttered the bread. A little cress would be lovely. There's a place for you either way."
		if day >= 7 and day < 14 and first.toast == "":
			return "The kettle's on. Come as you are!" if day == 7 else "I've kept your cup warm. Still time for tea!"
	if outing.day == day and outing.active("tea"):
		return "There's a cup poured and a story going cold. Have you got a minute for either?"
	return ""


func _has_ribbon() -> bool:
	var outing := Session.garden.outing
	return Place.here.id == Place.HOME and outing.day == Session.clock.day and outing.active("ribbon") and outing.stage == 1


func _is_busy() -> bool:
	return Place.here.id == Place.HOME and Session.garden.project.busy(neighbor.id, Session.clock.day)


# What you can answer.


func _name_key() -> void:
	_next.text = Controls.fill("Go on   {interact}")


func _look_again() -> void:
	if visible:
		refresh()


func refresh() -> void:
	var market := Session.garden.market
	var focused := get_viewport().gui_get_focus_owner()
	var kept := str(focused.get_meta("option", "")) if focused and is_ancestor_of(focused) else ""
	var is_yours := is_done()
	_role.text = "%s   ·   %s" % [neighbor.role.left(1).to_upper() + neighbor.role.substr(1), neighbor.bond_words(market)]
	_keepsake.visible = _is_keepsake
	if _is_keepsake:
		_role.text = STORIES.TALES[neighbor.id].title
	_name_key()
	_next.visible = not is_yours
	_panel.visible = is_yours
	_answers.clear()
	_note.text = _aside
	_shop.visible = _topic == "" and NeighborDay.is_at_stall(neighbor.id)
	_shop.text = STALL_WORDS[neighbor.id]
	_bye.visible = _topic == ""
	if not is_yours:
		_next.grab_focus()
		return
	match _topic:
		"":
			_list_menu()
		"favor":
			_list_favor(market)
		"project":
			_list_project()
		"story":
			_list_story(market)
		"tea":
			_list_tea(market)
		"wheels", "plan":
			_list_wheels()
		"memories":
			for memory in _memories(market):
				_offer(memory[0], memory[1])
			_offer_back("“Let's talk about something else.”")
		"more":
			for topic in _topics().slice(_told_topics):
				_offer(topic[0], topic[1])
			_offer_back("“Never mind.”")
	_show_answers()
	_note.visible = _note.text != ""
	reset_size()
	var buttons := _buttons()
	for button in buttons:
		if kept != "" and button.get_meta("option", "") == kept and not button.disabled:
			button.grab_focus()
			return
	if focused in [_shop, _bye] and focused.visible:
		return
	if _topic == "project":
		# The choice is for good, so nobody makes it by tapping on.
		buttons[-1].grab_focus()
		return
	if _topic == "" and not _leads and _shop.visible:
		_shop.grab_focus()
		return
	for button in buttons:
		if not button.disabled and (_topic != "" or _leads or NeighborDay.now(neighbor.id)["at"] == NeighborDay.At.TEA):
			button.grab_focus()
			return
	_bye.grab_focus()


func _buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for button: Button in _options.find_children("*", "Button", true, false):
		if not button.is_queued_for_deletion():
			buttons.append(button)
	return buttons


func _offer(text: String, action: Callable, is_main := false) -> void:
	_answers.append([text, action, is_main])


## Keeps the buttons when the answers are still the same. A new one in its place would lose a click
## that has begun.
func _show_answers() -> void:
	var buttons := _buttons()
	if buttons.map(func(button: Button) -> String: return button.text) != _answers.map(func(answer: Array) -> String: return answer[0]):
		MenuParts.clear(_options)
		buttons.clear()
		for answer in _answers:
			var button := Button.new()
			button.text = answer[0]
			if not answer[2]:
				CozyTheme.secondary(button)
			_fit(button)
			button.set_meta("option", answer[0])
			button.pressed.connect(func() -> void: (button.get_meta("action") as Callable).call())
			_options.add_child(button)
			buttons.append(button)
	for i in buttons.size():
		buttons[i].set_meta("action", _answers[i][1])


## Long answers go on over two lines.
static func _fit(button: Button) -> void:
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.x = CHOICES_WIDTH - 60.0


func _offer_back(text: String, answer := "") -> void:
	_offer(text, _go_back if answer == "" else _tell.bind(answer))


func _go_back() -> void:
	_topic = ""
	_leads = false
	_aside = ""
	_answers_since = Time.get_ticks_msec()
	refresh()


func _list_menu() -> void:
	if NeighborDay.now(neighbor.id)["at"] == NeighborDay.At.TEA:
		_list_fireside()
		return
	if NeighborDay.now(neighbor.id)["at"] == NeighborDay.At.FEAST:
		return
	var replies: Dictionary = _line.get("replies", {})
	for reply: String in replies:
		_offer("“%s”" % reply, _reply.bind(replies[reply]))
	var topics := _topics()
	var room := TOPICS - replies.size()
	if topics.size() > room:
		for topic in topics.slice(0, room - 1):
			_offer(topic[0], topic[1])
		_offer("“And another thing...”", _open_more.bind(room - 1))
	else:
		for topic in topics:
			_offer(topic[0], topic[1])


func _do(action: String) -> void:
	_is_doing = true
	starter_requested.emit(action)


func _reply(answer: String) -> void:
	_tell(NeighborTalk.words(answer, _facts, _line))


func _open_more(from: int) -> void:
	_told_topics = from
	_topic = "more"
	refresh()


## Everything there is to talk about, the most pressing first: what you would say, and what follows.
func _topics() -> Array[Array]:
	var market := Session.garden.market
	var day := Session.clock.day
	var first := Session.garden.first_days
	var outing := Session.garden.outing
	var found: Array[Array] = []
	if _is_busy():
		var project := Session.garden.project
		found.append(["“About that %s...”" % project.PROJECTS[project.current].item, func() -> void: _tell(project.question(), "project")])
	if Place.here.id == Place.HOME:
		if neighbor.id == "bramble":
			var action := first.stall_action(day)
			if action != "":
				found.append(["“I'd love a pot of cress.”" if action == "pot" else "“Here's some cress for the sandwiches.”", _do.bind(action)])
			if outing.day == day and outing.active("tea"):
				found.append(["“Tell me the story, then.”", _do.bind(outing.token())])
		if neighbor.id == "pip" and _has_ribbon():
			found.append(["“It is. Here's your ribbon!”", _do.bind(outing.token())])
	var has_tea := Place.here.id == Place.HOME and neighbor.id == "bramble" and day >= 7
	if first.toast == "" and has_tea:
		found.append(["“I'd love some tea.”", _open_tea])
	var stage: int = market.stories.get(neighbor.id, STORIES.INTRO)
	if stage == STORIES.RETURN:
		found.append(["“Look what I found!”", _open_story])
	if market.requests.has(neighbor.id):
		var wanted := Species.find(market.requests[neighbor.id]["species"])
		found.append(["“About the %s...”" % (wanted.plural if market.requests[neighbor.id]["count"] > 1 else wanted.item),
			func() -> void: _tell(neighbor.request_text(market), "favor")])
	if first.toast != "" and has_tea:
		found.append(["“That was a lovely toast.”", _open_tea])
	if neighbor.trade == Neighbor.Trade.WEATHER:
		found.append(["“What's the weather up to?”", func() -> void: _tell(GardenWords.outlook(Session.weather, Session.clock.day))])
	if stage == STORIES.INTRO:
		found.append(["“Tell me a story?”", _open_story])
	elif stage == STORIES.SEARCH and _aside == "":
		found.append(["“Where should I look again?”", _open_story])
	elif neighbor.id == "wren":
		if not market.folk.signal_asked:
			found.append(["“How is your youngest pupil?”", func() -> void: _tell(WindSignal.INVITE, "wheels")])
		elif market.folk.flag == "":
			found.append(["“How do the wheels work again?”", func() -> void: _tell(_clue)])
	if not _memories(market).is_empty():
		found.append(["“Do you remember...?”", func() -> void:
			_topic = "memories"
			refresh()])
	return found


## What you did together, to hear about once more.
func _memories(market: Market) -> Array[Array]:
	var found: Array[Array] = []
	if market.stories.get(neighbor.id, 0) == STORIES.RESTORED:
		found.append([STORIES.TALES[neighbor.id].title, _open_story])
	if neighbor.id == "wren" and market.folk.first_flag != "":
		var title := WindSignal.title(market.folk.first_flag)
		found.append(["Our first flag", func() -> void: _tell("“%s.” I've drawn it in my weather book, under Fair, with a little waving." % title)])
	if Place.here.id == Place.HOME:
		var project := Session.garden.project
		for key in project.completed:
			var past: Dictionary = project.PROJECTS[key]
			if past.who == neighbor.id:
				var pick: int = project.completed[key]
				found.append([past.options[pick], func() -> void: _tell(past.memory[pick])])
	return found


func _list_favor(market: Market) -> void:
	var request := market.requests[neighbor.id]
	var species := Species.find(request["species"])
	var have := market.count_of(species.id)
	_note.text = Neighbor.request_terms(request, have)
	if not Session.may_trade(Session.own_id()):
		_note.text += " The host is minding the basket today."
	elif have >= request["count"]:
		_offer("Hand over %s" % species.count_text(request["count"]).to_lower(), func() -> void:
			_is_giving = true
			_giving_left = 0.0
			Session.trade("give", neighbor.id), true)
		_offer_back("“Not just now.”", neighbor.pick_later(Session.clock.day))
		return
	_offer_back("“I'll see what I can grow.”", neighbor.pick_later(Session.clock.day))


func _list_project() -> void:
	var project := Session.garden.project
	for option in 2:
		_offer(project.PROJECTS[project.current].options[option], _do.bind(project.token(option)), true)
	_offer_back("“Let me think about it.”", neighbor.pick_later(Session.clock.day))


# Their keepsake.


func _open_story() -> void:
	var market := Session.garden.market
	var tale: Dictionary = STORIES.TALES[neighbor.id]
	match market.stories.get(neighbor.id, STORIES.INTRO):
		STORIES.INTRO:
			_tell(tale.opening, "story", "", {"keepsake": true})
		STORIES.SEARCH:
			_tell(tale.clue, "", Controls.fill("Face the %s and press {interact}.") % tale.item, {"keepsake": true})
		STORIES.RETURN:
			_tell(tale.returning, "story", "", {"keepsake": true})
		STORIES.RESTORED:
			_tell(tale.finish, "", "Grand Botanical Garden · %d of 4 restored. Visit the bell by the market path." % STORIES.restored(market.stories), {"keepsake": true})


func _list_story(market: Market) -> void:
	var stage: int = market.stories.get(neighbor.id, STORIES.INTRO)
	_offer("“How can I help?”" if stage == STORIES.INTRO else "“Let's do it!”", story_requested.emit.bind(neighbor.id, stage), true)
	_offer_back("“Another time.”", neighbor.pick_later(Session.clock.day))


# Tea with Bramble in the first week.


func _open_tea() -> void:
	var first := Session.garden.first_days
	if first.toast == "":
		_tell(first.memory() + " Shall we raise our cups?", "tea")
		return
	var words := "To friends! I tied a blue bow on the table." if first.toast == "friends" else "To the garden! A daisy for the table."
	var tomorrow := Session.weather.on(Session.clock.day + 1)
	words += " Rain tomorrow. Listen for frogs by the pond." if tomorrow.is_wet() else " Tomorrow, try the pond path with your camera."
	_tell(words, "", "Thank you for the %s!" % Species.find(first.offering).item if first.offering != "" else "Your company was enough.")


func _list_tea(market: Market) -> void:
	var first := Session.garden.first_days
	for who: String in first.TOASTS:
		_offer("“To friends!”" if who == "friends" else "“To the garden!”", _do.bind(who), true)
	if first.offering != "":
		_note.text = "One %s for the table. Thank you!" % Species.find(first.offering).item
	elif Session.may_trade(Session.own_id()):
		var shown := 0
		for crop: String in market.stores:
			if market.spare(crop) > 0 and shown < 3:
				shown += 1
				_offer("Share one %s before the toast" % Species.find(crop).item, _do.bind("bring/" + crop))
	_offer_back("“In a little while.”")


# Wren's wind wheels.


func _list_wheels() -> void:
	if _topic == "wheels":
		_offer("“Let's teach them.”", func() -> void: _tell(WindSignal.PLAN, "plan"), true)
	else:
		for pattern: String in WindSignal.CLUES:
			_offer("“%s.”" % WindSignal.title(pattern), _plan.bind(WindSignal.CLUES[pattern]), true)
		_offer("“Surprise me.”", _plan.bind(WindSignal.LOOSE))
	_offer_back("“Maybe later.”", "No hurry. The wind will still be there. It's very patient, for something that never sits down.")


func _plan(clue: String) -> void:
	_clue = clue
	Session.send_signal(WindSignal.ASKED, Vector2.ZERO)
	_tell(clue)


## By the fire there is time for a tale, once somebody has poured the tea.
func _list_fireside() -> void:
	var fire := Session.garden.market.folk.fire
	if fire["tale"]:
		return
	if fire["cups"].is_empty():
		_note.text = "The kettle is on the hearth. Pour the tea, and there may be a story in it."
		return
	_offer("“Tell me a story.”", func() -> void: _tell("\n\n".join(WinterEvening.tale(Session.garden.market.folk)), "tale"))


# What happens meanwhile.


func _on_garden_changed(patch: Dictionary) -> void:
	if not visible:
		return
	var market := Session.garden.market
	var first := Session.garden.first_days
	if patch.get("story", "") == neighbor.id:
		# The next chapter, whoever began it.
		if _topic in ["", "story"]:
			_open_story()
		return
	if _topic == "favor" and not market.requests.has(neighbor.id):
		if _is_giving:
			# The thanks are on their way.
			_topic = ""
			_giving_left = THANKS_SECONDS
		else:
			_tell(FRIEND_FIRST)
			return
	if _topic == "project" and not _is_busy():
		_tell(patch.get("discovery", "That's settled, then! I can't wait."))
		return
	if _topic == "tea" and (first.toast != "" or patch.has("first_days")):
		if first.toast != "":
			_open_tea()
		else:
			_tell(patch.get("discovery", first.memory()), "tea")
		return
	if _topic in ["wheels", "plan"] and market.folk.signal_asked:
		_topic = ""
	if _is_doing and patch.get("find") in ["pot", "share", "ribbon", "tea"]:
		_is_doing = false
		_tell(IN_PERSON.get(patch.find, patch.get("discovery", "")))
		return
	if patch.has("market") or patch.has("folk") or patch.has("outing") or patch.has("project") or patch.has("first_days"):
		refresh()


func _input(event: InputEvent) -> void:
	if not visible or not is_done() or event is InputEventMouse or Time.get_ticks_msec() - _answers_since > PAUSE_MS:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		step_back()
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		var focused := get_viewport().gui_get_focus_owner() as Button
		if not is_done():
			advance()
		elif focused and is_ancestor_of(focused) and not focused.disabled:
			focused.pressed.emit()


func _on_box_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not is_done():
		advance()
