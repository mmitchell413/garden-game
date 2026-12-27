extends VBoxContainer
signal link(page: String, id: String, query: String)

## The companions everybody shares. Keep the same buttons in focus when a friend gives an order.

## What each companion does while following, staying and put away.
const NOTES := {
	"zen": {
		"follow": "{wave} calls him, {interact} pets him.",
		"stay": "Zen naps here, even when you travel. You can still pet him.",
		"away": "Call Zen out to have him follow you again.",
	},
	"junior": {
		"follow": "{wave} calls him, {interact} pets him.",
		"stay": "Junior waits here, even when you travel. You can still pet him.",
		"away": "Call Junior out to have him follow you again.",
	},
	"clover": {
		"follow": "She follows whoever gardened last.",
		"stay": "Clover will keep her perch and still find seeds for you.",
		"away": "Clover still finds seeds every third gardening day while she’s away.",
	},
}


## What each one does for the garden, and a clue for those still to be met.
const TALENTS := {
	"zen": ["Night eyes", "After dusk he stares at animals your journal lacks. Best friends: by day too.", "He stares at animals that your journal is missing, day and night."],
	"junior": ["The nose", "Outside the fence he leads you to things to find. Best friends: a daily gift.", "He leads you to things to find, and brings you a gift once a day."],
	"clover": ["Seed finder", "She finds seeds every third gardening day.", "She finds seeds every third gardening day, and one extra."],
}
## What there is to make for each, in a few words.
const OWN := {
	"willow_basket": "his basket", "dog_cushion": "his cushion", "landing_rail": "her rail",
	"zen_portrait": "his portrait", "junior_portrait": "his portrait", "clover_portrait": "her portrait",
}
const CLUES := {
	"junior": "Somebody golden may come by the garden gate in Cottage Hollow on day 3 or later.",
	"clover": "Plant, water, prune or pick a crop to meet this little bluebird.",
}


## Five leaves that fill in as a friendship grows.
class Steps extends Control:
	const GAP := 24.0
	var reached := 0:
		set(value):
			reached = value
			queue_redraw()


	func _init() -> void:
		custom_minimum_size = Vector2(GAP * Market.BEST, 20)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER


	func _draw() -> void:
		for i in Market.BEST:
			var middle := Vector2(GAP * (i + 0.5), size.y / 2.0)
			var leaf := PackedVector2Array()
			for j in 17:
				var t := TAU * j / 16.0
				leaf.append(middle + Vector2(cos(t) * 9.0, sin(t) * 5.5 * absf(sin(t * 0.5)) ** 0.5).rotated(-0.7))
			if i < reached:
				draw_colored_polygon(leaf, CozyTheme.LEAF)
			draw_polyline(leaf, CozyTheme.LEAF if i < reached else Color(CozyTheme.FADED_INK, 0.55), 1.5, true)


class CompanionCard extends PanelContainer:
	signal wanted(piece: String)
	var id: String
	## A piece of its own that can be made now and nobody has yet.
	var piece := ""
	var make := CozyTheme.secondary(CozyTheme.button("", func() -> void: wanted.emit(piece)))
	var status := CozyTheme.heading("", 22)
	var steps := Steps.new()
	var bond := CozyTheme.note()
	var talent := CozyTheme.note()
	var help := CozyTheme.secondary(CozyTheme.button("", _choose))
	## "helping today" and the like, or "".
	var helping := ""
	var note := CozyTheme.note()
	var command := CozyTheme.button("", _command)
	var away := CozyTheme.secondary(CozyTheme.button("Put away", _put_away))


	func _init(which: String) -> void:
		id = which
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_theme_stylebox_override("panel", CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 24))
		var column := MenuParts.column(self)
		column.add_theme_constant_override("separation", 4)
		var portrait := TextureRect.new()
		portrait.texture = ToolIcons.visitor(id, 68)
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		column.add_child(portrait)
		var title := CozyTheme.heading(Market.COMPANIONS[id], 34)
		for label: Label in [title, bond, talent, status, note]:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			column.add_child(label)
			if label == title:
				column.add_child(steps)
		talent.add_theme_color_override("font_color", CozyTheme.INK)
		talent.custom_minimum_size.y = 66.0
		note.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(help)
		column.add_child(make)
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 12)
		column.add_child(actions)
		for button: Button in [command, away]:
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			actions.add_child(button)
		away.accessibility_name = "Put away " + Market.COMPANIONS[id]


	func refresh() -> void:
		var market := Session.garden.market
		var met := market.has_companion(id)
		var mode := market.companion_mode(id)
		var move_focus := mode == "away" and away.has_focus()
		command.visible = met
		away.visible = met and mode != "away"
		status.add_theme_color_override("font_color", CozyTheme.LEAF if met and mode != "away" else CozyTheme.FADED_INK)
		var step := market.bond(id)
		steps.reached = step
		steps.visible = met
		bond.visible = met
		talent.visible = met
		help.visible = false
		make.visible = false
		if not met:
			status.text = "Waiting to meet you"
			note.text = CLUES[id]
			_fill_height()
			return
		bond.text = "%s   ·   %d of %d" % [Market.BOND_NAMES[step], step, Market.BEST]
		var words: Array = TALENTS[id]
		if id == "clover" or step >= Market.HELPS:
			talent.text = "%s. %s" % [words[0], words[2 if step >= Market.BEST else 1]]
		else:
			var days := Market.HELPS - step
			talent.text = "%s: he starts helping after %s more %s together." % [words[0], ["", "one", "two"][days], "day" if days == 1 else "days"]
		_match_help(market, mode)
		note.text = Controls.fill(NOTES[id][mode])
		_offer_piece(market)
		_fill_height()
		match mode:
			"follow":
				status.text = "Following" + ("  ·  " + helping if helping != "" else "")
				command.text = "Stay here"
			"stay":
				status.text = "Staying in " + Place.find(market.companions[id].place).title
				command.text = "Follow me"
			"away":
				status.text = "Put away"
				command.text = "Call out"
		command.accessibility_name = "%s, %s" % [Market.COMPANIONS[id], command.text]
		if move_focus:
			command.grab_focus()


	## Keeps the buttons at the foot of the card, without an empty line where there is no note.
	func _fill_height() -> void:
		note.visible = note.text != ""
		status.size_flags_vertical = Control.SIZE_FILL if note.visible else Control.SIZE_EXPAND_FILL


	## One of them helps each day, and Clover on top.
	func _match_help(market: Market, mode: String) -> void:
		var focused := help.has_focus()
		if id == "clover":
			helping = "always helping"
		elif market.helped == id:
			helping = "helping today" if mode == "follow" else "helped today"
		elif market.helper() == id:
			helping = "helping today"
		elif market.helped != "" and market.chosen_helper == id:
			helping = "helping tomorrow"
		else:
			helping = ""
		var can_choose := id != "clover" and market.bond(id) >= Market.HELPS and mode == "follow"
		help.visible = can_choose and (market.chosen_helper != id if market.helped != "" else market.helper() != id)
		help.text = "Let %s help %s" % [Market.COMPANIONS[id], "tomorrow" if market.helped != "" else "today"]
		if focused and not help.visible:
			command.grab_focus()


	## Leads to the recipe of its own place, and later of its portrait.
	func _offer_piece(market: Market) -> void:
		piece = ""
		for kind in PieceKind.all():
			if kind.friend != id:
				continue
			if not market.knows(kind):
				if kind.friend_step == market.bond(id) + 1:
					note.text += "\nNext in Craft: %s." % OWN[kind.id]
				break
			if not market.crafted.get(kind.id, 0) and not Session.garden.layout.pieces.values().any(
					func(built: Dictionary) -> bool: return built["kind"] == kind.id):
				piece = kind.id
				make.text = "Craft " + OWN[kind.id]
				make.accessibility_name = "Craft " + kind.with_article()
				break
		make.visible = piece != ""
		# Whoever is this close knows how to call them.
		if make.visible and market.companion_mode(id) == "follow":
			note.text = ""


	func _choose() -> void:
		Session.command_companion(id, "help")


	func _command() -> void:
		Session.command_companion(id, "stay" if Session.garden.market.companion_mode(id) == "follow" else "follow")


	func _put_away() -> void:
		Session.command_companion(id, "away")


var _cards: Array[CompanionCard] = []
var _hint := CozyTheme.note()


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	add_child(CozyTheme.heading("Garden companions"))
	add_child(_hint)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 18)
	add_child(pair)
	for id: String in Market.COMPANIONS:
		var card := CompanionCard.new(id)
		card.wanted.connect(func(piece: String) -> void: link.emit("craft", piece, ""))
		_cards.append(card)
		pair.add_child(card)


func refresh() -> void:
	_hint.text = "Pet them or garden with them, and friendship grows a step a day. One of Zen and Junior helps each day."
	if Session.mode in [Session.Mode.HOST, Session.Mode.GUEST]:
		_hint.text = "Everyone shares these friends. Pet them or garden with them, and friendship grows a step a day. One of Zen and Junior helps each day."
	for card in _cards:
		card.refresh()
