extends VBoxContainer
signal link(page: String, id: String, query: String)

## The companions everybody shares. Keep the same buttons in focus when a friend gives an order.

## What each companion does while following, staying and taking a break.
const NOTES := {
	"zen": {
		"follow": "{wave} calls him, {interact} pets him.",
		"stay": "Zen naps here, even when you travel. You can still pet him.",
		"away": "Call Zen back to have him follow you again.",
	},
	"junior": {
		"follow": "{wave} calls him, {interact} pets him.",
		"stay": "Junior waits here, even when you travel. You can still pet him.",
		"away": "Call Junior back to have him follow you again.",
	},
	"clover": {
		"follow": "She follows whoever gardened last.",
		"stay": "Clover will keep her perch and still find seeds for you.",
		"away": "Clover still finds seeds every third gardening day while she’s away.",
	},
	"pebble": {
		"follow": "She keeps her own pace. {wave} calls her, {interact} pets her.",
		"stay": "Pebble waits here, even when you travel. You can still pet her.",
		"away": "Call Pebble back to have her come along again.",
	},
	"hazel": {
		"follow": "{wave} calls her, {interact} pets her.",
		"stay": "Hazel waits here, even when you travel. You can still pet her.",
		"away": "Call Hazel back to have her come along again.",
	},
	"puddle": {
		"follow": "{wave} calls her, {interact} pets her.",
		"stay": "Puddle waits here, even when you travel. You can still pet her.",
		"away": "Call Puddle back to have her come along again.",
	},
}


## What each one does for the garden, and a clue for those still to be met.
const TALENTS := {
	"zen": ["Night eyes", "After dusk he stares at animals your journal lacks. Best friends: by day too.", "He stares at animals that your journal is missing, day and night."],
	"junior": ["The nose", "Outside the fence he leads you to things to find. Best friends: a daily gift.", "He leads you to things to find, and brings you a gift once a day."],
	"clover": ["Seed finder", "She finds seeds every third gardening day.", "She finds seeds every third gardening day, and one extra."],
	"pebble": ["Slow and steady", "She rests beside the plant that needs you soonest. Best friends: she says what it needs, and when.", "She rests beside the plant that will need you soonest, and tells you what it needs and when."],
	"hazel": ["Forgotten stash", "When she helps, she buries a seed in a bed every few days, and a surprise comes up. Best friends: more often, and rarer.", "When she helps, she buries seeds in your beds, rare ones too, and a surprise comes up where she forgot one."],
	"puddle": ["Pond sense", "By a pond she paddles to a fish you've never caught. Best friends: on quiet days too, and bigger ones.", "By a pond she paddles to a fish you've never caught, or to one bigger than your record, even on quiet days."],
}
## What there is to make for each, in a few words.
const OWN := {
	"willow_basket": "his basket", "dog_cushion": "his cushion", "landing_rail": "her rail", "flowerpot_hide": "her flowerpot",
	"zen_portrait": "his portrait", "junior_portrait": "his portrait", "clover_portrait": "her portrait",
	"pebble_portrait": "her portrait", "hollow_stump": "her nest", "hazel_portrait": "her portrait",
	"reed_nest": "her nest", "puddle_portrait": "her portrait",
}
const CLUES := {
	"zen": Market.ZEN_TASK,
	"junior": "Somebody golden may come by the garden gate in Cottage Hollow on day 3 or later.",
	"clover": "Plant, water, prune or pick a crop to meet this little bluebird.",
	"pebble": "Pick five plants in Prairie Rise, then look for a big oak leaf just outside the garden gate.",
	"hazel": "Gather pinecones on five different days, then leave three on the old stump by the gate of Mossy Wood.",
	"puddle": "Catch six kinds of fish, in any pond. Then look at the pond in Seaside Terrace.",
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
	## The tile that opens this card.
	var tile: Button
	var portrait := TextureRect.new()
	var title := CozyTheme.heading("", 38)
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
	var away := CozyTheme.secondary(CozyTheme.button("Take a break", _put_away))


	func _init(which: String) -> void:
		id = which
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_theme_stylebox_override("panel", CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 28))
		var halves := HBoxContainer.new()
		halves.add_theme_constant_override("separation", 26)
		add_child(halves)
		# Who it is, on the left, and on the right what to do together.
		var who := VBoxContainer.new()
		who.add_theme_constant_override("separation", 4)
		who.custom_minimum_size.x = 210.0
		who.alignment = BoxContainer.ALIGNMENT_CENTER
		halves.add_child(who)
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		who.add_child(portrait)
		for part: Control in [title, steps, bond]:
			if part is Label:
				(part as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			who.add_child(part)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 8)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		halves.add_child(column)
		for label: Label in [status, talent, note]:
			column.add_child(label)
		talent.add_theme_color_override("font_color", CozyTheme.INK)
		note.size_flags_vertical = Control.SIZE_EXPAND_FILL
		for pair: Array in [[help, make], [command, away]]:
			var actions := HBoxContainer.new()
			actions.add_theme_constant_override("separation", 12)
			column.add_child(actions)
			for button: Button in pair:
				button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				actions.add_child(button)


	## Both journal pages give the same lead until this friend joins.
	static func clue(id: String, market: Market) -> String:
		var text: String = CLUES[id]
		if id == "zen" and market.pickings > 0:
			text = Market.ZEN_READY
		elif id == "pebble" and market.prairie_picks >= Market.PEBBLE_PICKS:
			text = "Something stirred in Prairie Rise. Look for a big oak leaf just outside the garden gate."
		elif id == "pebble" and market.prairie_picks > 0:
			text += "\nPicked so far: %d of %d." % [market.prairie_picks, Market.PEBBLE_PICKS]
		elif id == "hazel" and market.cones_left:
			text = "A red squirrel has found your pinecones. Say hello at the old stump by the gate of Mossy Wood."
		elif id == "hazel" and market.is_stump_bare():
			text = "Leave three pinecones on the old stump by the gate of Mossy Wood."
		elif id == "hazel" and market.cone_days > 0:
			text += "\nDays so far: %d of %d." % [market.cone_days, Market.HAZEL_DAYS]
		elif id == "puddle" and market.is_duck_waiting():
			text = market.where_the_duck_is()
		elif id == "puddle" and not market.fish_records.is_empty():
			text += "\nKinds so far: %d of %d." % [market.fish_records.size(), Market.PUDDLE_KINDS]
		return text


	func refresh() -> void:
		var market := Session.garden.market
		var met := market.has_companion(id)
		tile.text = Market.COMPANIONS[id] if met else "???"
		tile.accessibility_name = tile.text if met else "Unknown companion %d" % (tile.get_index() + 1)
		tile.icon = ToolIcons.companion(id, 44, met)
		portrait.texture = ToolIcons.companion(id, 118, met)
		title.text = tile.text
		away.accessibility_name = "Take a break, " + tile.text
		var mode := market.companion_mode(id)
		var focused: Button = null
		for button: Button in [help, make, command, away]:
			if button.has_focus():
				focused = button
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
			note.text = clue(id, market)
			return
		bond.text = "%s   ·   %d of %d" % [Market.BOND_NAMES[step], step, Market.BEST]
		var words: Array = TALENTS[id]
		if id == "clover" or step >= Market.HELPS:
			talent.text = "%s. %s" % [words[0], words[2 if step >= Market.BEST else 1]]
		else:
			var days := Market.HELPS - step
			talent.text = "%s: %s starts helping after %s more %s together." % [words[0], "she" if id in ["pebble", "hazel", "puddle"] else "he", ["", "one", "two"][days], "day" if days == 1 else "days"]
		_match_help(market, mode)
		note.text = Controls.fill(NOTES[id][mode])
		_offer_piece(market)
		match mode:
			"follow":
				status.text = "Following" + ("  ·  " + helping if helping != "" else "")
				command.text = "Stay here"
			"stay":
				status.text = "Staying in " + Place.find(market.companions[id].place).title
				command.text = "Follow me"
			"away":
				status.text = "Away for now"
				command.text = "Call %s back" % Market.COMPANIONS[id]
		command.accessibility_name = command.text if mode == "away" else "%s, %s" % [Market.COMPANIONS[id], command.text]
		_lead_focus()
		if focused and not focused.visible:
			command.grab_focus()


	## Up and back lead to the friend's own tile, and never open somebody else's card.
	func _lead_focus() -> void:
		var shown := [help, make, command, away].filter(func(button: Button) -> bool: return button.visible)
		tile.focus_next = tile.get_path_to(shown[0]) if shown else NodePath()
		tile.focus_neighbor_bottom = tile.focus_next
		for button: Button in shown:
			button.focus_previous = NodePath()
			button.focus_neighbor_top = NodePath()
		var top: Button = shown[0] if shown else null
		for button: Button in shown:
			if button == top or button.get_parent() == top.get_parent():
				button.focus_neighbor_top = button.get_path_to(tile)
		if top:
			top.focus_previous = top.get_path_to(tile)


	## One of them helps each day, and Clover on top.
	func _match_help(market: Market, mode: String) -> void:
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


	func _choose() -> void:
		Session.command_companion(id, "help")


	func _command() -> void:
		Session.command_companion(id, "stay" if Session.garden.market.companion_mode(id) == "follow" else "follow")


	func _put_away() -> void:
		Session.command_companion(id, "away")


var _cards: Array[CompanionCard] = []
var _hint := CozyTheme.note()
## A tile for each friend, above the open card.
var _friends := GridContainer.new()


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	add_child(CozyTheme.heading("Garden companions"))
	add_child(_hint)
	_friends.columns = Market.COMPANIONS.size()
	for way: String in ["h_separation", "v_separation"]:
		_friends.add_theme_constant_override(way, 10)
	add_child(_friends)
	for id: String in Market.COMPANIONS:
		var card := CompanionCard.new(id)
		card.wanted.connect(func(piece: String) -> void: link.emit("craft", piece, ""))
		_cards.append(card)
		var tile := CozyTheme.tab("???", show_friend.bind(id))
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.focus_entered.connect(show_friend.bind(id))
		card.tile = tile
		_friends.add_child(tile)
		add_child(card)
	show_friend("zen")


## The open friend's tile, for whoever comes in from the list of pages.
func first_tile() -> Button:
	for card in _cards:
		if card.visible:
			return card.tile
	return null


## Opens one friend's card, and leaves the others closed.
func show_friend(id: String) -> void:
	for i in _cards.size():
		_cards[i].visible = _cards[i].id == id
		(_friends.get_child(i) as Button).set_pressed_no_signal(_cards[i].id == id)


func refresh() -> void:
	_hint.text = "Pet them or garden with them, and friendship grows a step a day."
	if Session.garden.market.has_companion("clover"):
		_hint.text += " Each day, Clover and one other friend help."
	if Session.mode in [Session.Mode.HOST, Session.Mode.GUEST]:
		_hint.text = "Everyone shares these friends. " + _hint.text
	for card in _cards:
		card.refresh()
