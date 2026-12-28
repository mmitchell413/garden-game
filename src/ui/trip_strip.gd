extends HBoxContainer
## On a page the player can focus and choose a reply. Back still belongs to the page.

var _question := CozyTheme.note()
var _no := CozyTheme.secondary(CozyTheme.button("", _answer.bind(false)))
var _yes := CozyTheme.button("", _answer.bind(true))
var _proposal := {}


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)
	_question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_question.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_question.add_theme_font_size_override("font_size", 18)
	add_child(_question)
	add_child(_no)
	add_child(_yes)
	Session.trip_changed.connect(_refresh)
	Session.roster_changed.connect(_refresh)
	_refresh()


static func question() -> String:
	var to := Place.find(Session.trip.to).title
	var name_tag: String = Session.roster.get(Session.trip.by, {"name": "A friend"}).name
	if Session.is_asked_along(Session.own_id()):
		return "%s invites you to %s." % [name_tag, to]
	var waiting: Array[String] = []
	for id in Session.roster:
		if Session.is_asked_along(id):
			waiting.append(Session.roster[id].name)
	return "%s’s trip to %s · Waiting for %s" % [name_tag, to, " and ".join(waiting)]


func _refresh() -> void:
	visible = Session.is_active() and not Session.trip.is_empty() and Session.roster.size() > 1
	if not visible:
		return
	_proposal = Session.trip
	_question.text = question()
	var invited := Session.is_asked_along(Session.own_id())
	_no.text = "Not yet" if invited else "Stay after all"
	_yes.visible = invited or Session.is_host()
	_yes.text = "Come along" if invited else "Go now, everyone"


func _answer(yes: bool) -> void:
	if is_visible_in_tree() and is_same(_proposal, Session.trip):
		Session.answer_trip(yes)
