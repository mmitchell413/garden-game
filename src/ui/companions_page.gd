extends VBoxContainer
## One shared cat and bluebird. Keep the same buttons in focus when a friend gives an order.


class CompanionCard extends PanelContainer:
	var id: String
	var status := CozyTheme.heading("", 22)
	var note := CozyTheme.note()
	var command := CozyTheme.button("", _command)
	var away := CozyTheme.secondary(CozyTheme.button("Put away", _put_away))


	func _init(which: String) -> void:
		id = which
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_theme_stylebox_override("panel", CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 24))
		var column := MenuParts.column(self)
		column.add_theme_constant_override("separation", 7)
		var portrait := TextureRect.new()
		portrait.texture = ToolIcons.visitor(id, 116)
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		column.add_child(portrait)
		var title := CozyTheme.heading(Market.COMPANIONS[id], 34)
		for label: Label in [title, status, note]:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			column.add_child(label)
		note.size_flags_vertical = Control.SIZE_EXPAND_FILL
		note.custom_minimum_size.y = 62.0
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
		if not met:
			status.text = "Waiting to meet you"
			note.text = "Plant, water, prune or pick a crop to meet this little bluebird."
			return
		match mode:
			"follow":
				status.text = "Following"
				command.text = "Stay here"
				note.text = Controls.fill("Wave with {wave} to call Zen over. Press {interact} beside him to pet him.") if id == "zen" else "Clover follows the last gardener to plant, water, prune or pick a crop."
			"stay":
				status.text = "Staying in " + Place.find(market.companions[id].place).title
				command.text = "Follow me"
				note.text = "Zen can nap here. You can still pet him while he waits." if id == "zen" else "Clover will keep her perch and still find seeds for you."
			"away":
				status.text = "Put away"
				command.text = "Call out"
				note.text = "Call Zen out to have him follow you again." if id == "zen" else "Clover still finds seeds every third gardening day while she’s away."
		command.accessibility_name = "%s, %s" % [Market.COMPANIONS[id], command.text]
		if move_focus:
			command.grab_focus()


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
		_cards.append(card)
		pair.add_child(card)


func refresh() -> void:
	_hint.text = "Choose who comes along. With “Stay here”, they wait in their spot even when you travel."
	if Session.mode in [Session.Mode.HOST, Session.Mode.GUEST]:
		_hint.text = "Everyone shares these choices. With “Stay here”, companions wait even when you travel."
	for card in _cards:
		card.refresh()
