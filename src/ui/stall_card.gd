class_name StallCard
extends PanelContainer
## A stall at the market: what its keeper buys, sells and would like. While they are away the
## honesty box does the counting.

signal closed

enum Shelf { NOW, LATER, TENDER, SOON }

const WIDTH := 720.0
const LIST_HEIGHT := 400.0
const SHELVES: Array[String] = ["To plant now", "Other seasons", "Glass and pond", "Coming next"]
const EMPTY_SHELVES: Array[String] = [
	"Nothing to plant just now.", "Everything I have can go in the ground today.",
	"Plants for a heated glasshouse or a pond come here once you have grown a few rare kinds.",
	"That is everything there is to grow. What a garden!",
]
## How many plants of each tier to promise at once.
const SOON_SHOWN := 3
## Buying a tool puts the next, dearer one in its place, so wait out a double click.
const PAUSE_AFTER_UPGRADE_MS := 700

const BOX_WORDS := {
	"bramble": "Pop your crops in the crate and take what's fair from the tin. I'd trust you with the soup spoon. Bramble",
	"pip": "Help yourself! Coins in the jar, please. If a packet rattles, that's normal. Pip",
	"burdock": "Take what you need, leave what's due. Mind the sharp ones. Burdock",
	"wren": "Gone to look at the sky from somewhere else. The tin is under the barometer. Wren",
}

var neighbor: Neighbor
## Nobody is here, only the box and a note.
var is_box := false

var _title := CozyTheme.heading("", 30)
var _role := CozyTheme.note()
var _purse := Label.new()
var _speech := Label.new()
var _wish := PanelContainer.new()
var _wish_words := Label.new()
var _wish_note := CozyTheme.note()
var _give := CozyTheme.button("", _on_give)
var _levels: Dictionary[String, int] = {}
var _upgraded_at := -PAUSE_AFTER_UPGRADE_MS
var _shelf := Shelf.NOW
var _recipes := false
var _shelves := HBoxContainer.new()
var _rows := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _all := CozyTheme.button("", func() -> void: Session.trade("sell_spare", ""))
var _bye := CozyTheme.secondary(CozyTheme.button("Back to the garden", close))


func _ready() -> void:
	custom_minimum_size.x = WIDTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	column.add_child(top)
	top.add_child(_title)
	_role.autowrap_mode = TextServer.AUTOWRAP_OFF
	_role.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_role.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(_role)
	var coin := TextureRect.new()
	coin.texture = ToolIcons.coin(30)
	coin.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	top.add_child(coin)
	_purse.add_theme_font_size_override("font_size", 26)
	top.add_child(_purse)

	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.add_theme_font_size_override("font_size", 22)
	column.add_child(_speech)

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

	_shelves.add_theme_constant_override("separation", 8)
	column.add_child(_shelves)
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 8)
	var inset := MarginContainer.new()
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_theme_constant_override("margin_right", 12)
	inset.add_child(_rows)
	_scroll.add_child(inset)
	column.add_child(_scroll)

	column.add_child(preload("res://src/ui/trip_strip.gd").new())
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_child(_all)
	bottom.add_child(_bye)
	column.add_child(bottom)
	visible = false
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if visible and patch.has("market"):
			refresh())
	Session.permissions_changed.connect(func() -> void:
		if visible:
			refresh())


func open(neighbor_id: String, away := false) -> void:
	neighbor = Neighbor.find(neighbor_id)
	is_box = away
	var market := Session.garden.market
	_title.text = "Honesty box" if is_box else neighbor.title
	_role.text = "%s’s stall" % neighbor.title if is_box else neighbor.role
	var tip := Session.garden.first_days.enabled and Session.clock.day == 1
	say(BOX_WORDS[neighbor_id] if is_box else neighbor.greetings[1 if not tip else 0])
	if not Session.may_trade(Session.own_id()):
		say("The host is minding the purse today, so just have a look.")
	_levels = market.levels.duplicate()
	_shelf = Shelf.NOW
	_recipes = false
	visible = true
	CozyTheme.reveal(self)
	Session.is_talking = true
	refresh()
	_scroll.scroll_vertical = 0
	_bye.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	Session.is_talking = false
	closed.emit()


func say(text: String) -> void:
	_speech.text = text


func refresh() -> void:
	var market := Session.garden.market
	_purse.text = TravelCard.grouped(market.coins)
	if market.levels != _levels:
		_levels = market.levels.duplicate()
		_upgraded_at = Time.get_ticks_msec()
	var kept := _focused_name()
	var kept_row := _focused_row()
	_show_wish(market)
	for old in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	_all.visible = false
	_shelves.visible = neighbor.trade in [Neighbor.Trade.SEEDS, Neighbor.Trade.CROPS]
	match neighbor.trade:
		Neighbor.Trade.CROPS:
			_market_tabs(market)
			if _recipes:
				_list_recipes(market)
			else:
				_list_crops(market)
		Neighbor.Trade.SEEDS:
			_list_seeds(market)
		_:
			for upgrade in Upgrade.all():
				if upgrade.seller == neighbor.id:
					_list_upgrade(market, upgrade)
	_restore_focus(kept, kept_row)


## Fits the card to its list. Lines wrap a moment after they are written, so keep looking.
func _process(_delta: float) -> void:
	if not visible:
		return
	var other := get_combined_minimum_size().y - _scroll.custom_minimum_size.y
	var room := maxf(80, get_viewport_rect().size.y - other - 36)
	var height := minf(_rows.get_combined_minimum_size().y, minf(room, LIST_HEIGHT))
	if height != _scroll.custom_minimum_size.y:
		_scroll.custom_minimum_size.y = height
	if size.y > get_combined_minimum_size().y:
		reset_size()


## Buttons are made anew after every deal, so keep the keyboard where it was.
func _focused_name() -> String:
	var focused := get_viewport().gui_get_focus_owner()
	return str(focused.get_meta("deal", "")) if focused and is_ancestor_of(focused) else ""


## The number of the row the keyboard is on, or -1.
func _focused_row() -> int:
	var focused := get_viewport().gui_get_focus_owner()
	return focused.get_parent().get_index() if focused and _rows.is_ancestor_of(focused) else -1


func _restore_focus(deal: String, row: int) -> void:
	for button: Button in find_children("*", "Button", true, false):
		if deal != "" and button.get_meta("deal", "") == deal and not button.disabled:
			button.grab_focus()
			return
	# That crop is sold out, so go on to the one that took its place.
	if row >= 0 and neighbor.trade == Neighbor.Trade.CROPS and not Session.garden.stores.is_empty():
		var next := _rows.get_child(mini(row, _rows.get_child_count() - 1))
		for button: Button in next.find_children("*", "Button", true, false):
			if not button.disabled:
				button.grab_focus()
				return
	_bye.grab_focus()


func _show_wish(market: Market) -> void:
	_wish.visible = market.requests.has(neighbor.id)
	if not _wish.visible:
		return
	var request := market.requests[neighbor.id]
	var species := Species.find(request["species"])
	var have := market.count_of(species.id)
	_wish_words.text = neighbor.request_text(market)
	_wish_note.text = wish_terms(request, have)
	_give.text = "Hand over %d" % request["count"]
	_give.disabled = have < request["count"] or not Session.may_trade(Session.own_id())


static func wish_terms(request: Dictionary, have: int) -> String:
	return "You have %d. In return: %d coins%s." % [have, request["coins"],
		" and some %s" % Species.find(request["gift"]).starts_name() if request["gift"] != "" else ""]


func _on_give() -> void:
	Session.trade("give", neighbor.id)


func _market_tabs(market: Market) -> void:
	_clear_tabs()
	for recipes in [false, true]:
		var label := "Picnic recipes   %d / %d" % [market.picnic.size(), Market.RECIPES.size()] if recipes else "Sell produce"
		var tab := CozyTheme.tab(label, func() -> void:
			_recipes = recipes
			refresh()
			_scroll.scroll_vertical = 0)
		tab.button_pressed = recipes == _recipes
		tab.set_meta("deal", "recipes" if recipes else "crops")
		_shelves.add_child(tab)


func _list_recipes(market: Market) -> void:
	_rows.add_child(CozyTheme.note("Earn 25% extra. We set aside what neighbors asked for. Each new recipe adds to the market picnic."))
	for id: String in Market.RECIPES:
		var recipe: Dictionary = Market.RECIPES[id]
		var parts: Array[String] = []
		for crop: String in recipe.needs:
			parts.append("%s %d/%d" % [Species.find(crop).title.capitalize(), market.spare(crop), recipe.needs[crop]])
		var title: String = recipe.title
		if market.picnic.has(id):
			title += "   ·   On the table"
		var row := _add_row(ToolIcons.item(id, 42), title, "    ".join(parts))
		var price := market.recipe_price(id)
		_add_deal(row, "Make & sell for %d" % price if price else "Need crops", "recipe", id, 1, price > 0)


func _list_crops(market: Market) -> void:
	var has_honey := false
	for flavor: String in Market.HONEY:
		var jars: int = market.jars.get(flavor, 0)
		if jars == 0:
			continue
		has_honey = true
		var honey: Dictionary = Market.HONEY[flavor]
		var row := _add_row(ToolIcons.honey(honey.cloth), honey.name, "%d in the basket · %d coins a jar" % [jars, honey.price])
		_add_deal(row, "Sell one for %d" % honey.price, "honey", flavor, 1, true)
		if jars > 1:
			_add_deal(row, "All %d for %d" % [jars, jars * honey.price], "honey", flavor, jars, true)
	if market.stores.is_empty() and not has_honey:
		_rows.add_child(CozyTheme.note("Nothing in the basket just now. Ripe crops go there when you pick them."))
		return
	for species in Species.all():
		var count := market.count_of(species.id)
		if count == 0:
			continue
		var note := GardenWords.quality_word(market.quality_of(species.id)).capitalize()
		note = note[0] + note.substr(1).to_lower()
		if market.glut.get(species.id, 0.0) > 0.1:
			note += ". Plenty about, so cheaper"
		var wanted := market.wanted(species.id)
		if wanted:
			note += "\n" + HarvestPage.wishes(species.id, market)
			note += "\n" + HarvestPage.spare_text(species.id, market)
		var row := _add_row(ToolIcons.plant(species, 34), species.count_text(count), note + ".")
		_add_deal(row, "Sell one for %d" % market.quote(species.id, 1), "sell", species.id, 1, true)
		var spare := market.spare(species.id)
		if spare > 1:
			_add_deal(row, "%s %d for %d" % ["Spare" if wanted else "All", spare, market.quote(species.id, spare)], "sell", species.id, spare, true)
	var total := market.quote_spare()
	# With one crop and nobody waiting, its own button says the same.
	_all.visible = total > 0 and (market.stores.size() > 1 or not market.requests.is_empty())
	_all.disabled = not Session.may_trade(Session.own_id())
	_all.text = "Sell %s for %d" % ["all crops" if market.requests.is_empty() else "all the spares", total]
	CozyTheme.price(_all)


func _list_seeds(market: Market) -> void:
	_add_shelves()
	var day := Session.clock.day
	if _shelf == Shelf.NOW:
		var compost := _add_row(ToolIcons.need("nutrients", 34), "Compost, %d scoops in your bin" % market.compost, "Feeds tired soil. Work it in with the hoe." + _shortfall(market, Market.COMPOST_PRICE))
		_add_deal(compost, "%d scoops for %d" % [Market.COMPOST_PACK, Market.COMPOST_PRICE], "compost", "", 1, market.coins >= Market.COMPOST_PRICE)
	var coming := {}
	var in_order := Species.all().duplicate()
	if _shelf == Shelf.NOW:
		in_order.sort_custom(func(one: Species, other: Species) -> bool:
			var is_good := GardenWords.is_good_to_plant(one, day)
			if is_good != GardenWords.is_good_to_plant(other, day):
				return is_good
			return Species.all().find(one) < Species.all().find(other))
	for species: Species in in_order:
		if not market.is_unlocked(species):
			coming[species.tier] = coming.get(species.tier, 0) + 1
			if _shelf == Shelf.SOON and coming[species.tier] <= SOON_SHOWN:
				_add_row(ToolIcons.plant(species, 34), species.label(), "%s. %s" % [species.tier.capitalize(), GardenWords.unlock_text(market, species)], 0.6)
			# A gift or an old letter can bring a plant that the stall does not stock yet.
			if _shelf == _shelf_of(species, day):
				_list_varieties(market, species, day)
			continue
		if _shelf != _shelf_of(species, day):
			continue
		var note := GardenWords.seed_note(species, day).get_slice("\n", 1)
		note += _shortfall(market, species.packet_price)
		var row := _add_row(ToolIcons.plant(species, 34), "%s, %d in your box" % [species.label(), market.seeds.get(species.id, 0)], note)
		_add_deal(row, "%d %s for %d" % [species.packet_seeds, species.starts_noun(species.packet_seeds), species.packet_price], "seeds", species.id, 1,
			market.coins >= species.packet_price)
		_list_varieties(market, species, day)
	if _rows.get_child_count() == 0:
		_rows.add_child(CozyTheme.note(EMPTY_SHELVES[_shelf]))


## The seed seller keeps some of every variety that was grown here before.
func _list_varieties(market: Market, species: Species, day: int) -> void:
	for variety: Variety in Variety.of(species) + Variety.own_in(market).filter(func(own: Variety) -> bool: return own.species == species):
		if not variety.is_known(market):
			continue
		var note := "A kind of %s. %s%s" % [species.title, GardenWords.seed_note(species, day).get_slice("\n", 1), _shortfall(market, variety.packet_price)]
		var row := _add_row(ToolIcons.variety(variety.id, 34), "%s, %d in your box" % [variety.title, market.seeds.get(variety.packet, 0)], note)
		_add_deal(row, "%d %s for %d" % [species.packet_seeds, variety.starts_noun(species.packet_seeds), variety.packet_price], "seeds", variety.packet, 1,
			market.coins >= variety.packet_price)


static func _shelf_of(species: Species, day: int) -> Shelf:
	if Climate.here().needs_glass(species) or species.is_pond_plant():
		return Shelf.TENDER
	return Shelf.NOW if GardenWords.is_worth_planting(species, day) else Shelf.LATER


## Buttons to look through the seed seller's many packets.
func _clear_tabs() -> void:
	for old in _shelves.get_children():
		_shelves.remove_child(old)
		old.queue_free()


func _add_shelves() -> void:
	_clear_tabs()
	for i in SHELVES.size():
		var button := CozyTheme.tab(SHELVES[i], func() -> void:
			_shelf = i as Shelf
			refresh()
			_scroll.scroll_vertical = 0)
		button.add_theme_font_size_override("font_size", 18)
		button.button_pressed = i == _shelf
		button.set_meta("deal", "shelf %d" % i)
		_shelves.add_child(button)


func _list_upgrade(market: Market, upgrade: Upgrade) -> void:
	var tool := Upgrade.TOOLS.find(upgrade.id)
	var icon := ToolIcons.tool(tool as Garden.Tool, 34) if tool >= 0 else ToolIcons.item(upgrade.id, 34)
	var level := market.level_of(upgrade.id)
	var now: String = upgrade.title if level == 0 else upgrade.steps[level - 1]["name"]
	now = now[0].to_upper() + now.substr(1)
	if level >= upgrade.steps.size():
		_add_row(icon, now, "Yours. %s There is none better." % upgrade.steps[level - 1]["note"])
		return
	var step: Dictionary = upgrade.steps[level]
	var next: String = step["name"]
	var row := _add_row(icon, next[0].to_upper() + next.substr(1),
		step["note"] + ("" if level == 0 else " You have the %s." % upgrade.steps[level - 1]["name"]) + _shortfall(market, step["cost"]))
	_add_deal(row, "Buy for %d" % step["cost"], "upgrade", upgrade.id, level + 1, market.coins >= step["cost"])


## Says why a price is grayed out.
func _shortfall(market: Market, price: int) -> String:
	return " %d more coins to go." % (price - market.coins) if market.coins < price else ""


func _add_row(icon: Texture2D, heading: String, note: String, opacity := 1.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var picture := TextureRect.new()
	picture.texture = icon
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.modulate.a = opacity
	row.add_child(picture)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", -2)
	var title := Label.new()
	title.text = heading
	title.add_theme_font_size_override("font_size", 22)
	words.add_child(title)
	var small := CozyTheme.note(note)
	small.add_theme_font_size_override("font_size", 18)
	words.add_child(small)
	row.add_child(words)
	_rows.add_child(row)
	return row


func _add_deal(row: HBoxContainer, text: String, deal: String, what: String, count: int, can_afford: bool) -> void:
	var button := CozyTheme.secondary(Button.new())
	button.text = text
	button.pressed.connect(func() -> void:
		if deal == "upgrade" and Time.get_ticks_msec() - _upgraded_at <= PAUSE_AFTER_UPGRADE_MS:
			return
		var market := Session.garden.market
		var reserved := deal == "sell" and count > market.spare(what)
		if reserved and not button.get_meta("confirmed", false):
			button.set_meta("confirmed", true)
			button.set_meta("before", _speech.text)
			button.text = "Sell anyway"
			button.accessibility_name = button.text
			say("%s. Selling leaves %d. Press again to sell anyway." % [HarvestPage.wishes(what, market), market.count_of(what) - count])
			button.set_meta("warning", _speech.text)
			return
		button.set_meta("confirmed", false)
		button.text = text
		Session.trade(deal, what, count, reserved))
	if deal == "sell":
		button.focus_exited.connect(func() -> void:
			if button.get_meta("confirmed", false) and _speech.text == button.get_meta("warning", ""):
				say(button.get_meta("before", ""))
			button.set_meta("confirmed", false)
			button.text = text
			button.accessibility_name = text + " coins")
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if deal != "recipe" or can_afford:
		CozyTheme.price(button)
	button.disabled = not can_afford or not Session.may_trade(Session.own_id())
	button.set_meta("deal", "%s %s %s" % [deal, what, "one" if count == 1 else ("level %d" % count if deal == "upgrade" else "all")])
	row.add_child(button)


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		var focused := get_viewport().gui_get_focus_owner()
		if focused and focused.has_meta("confirmed") and focused.get_meta("confirmed"):
			focused.release_focus()
			focused.grab_focus()
		else:
			close()
