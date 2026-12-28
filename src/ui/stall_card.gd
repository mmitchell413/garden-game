class_name StallCard
extends PanelContainer
## Talking to a neighbor: what they say, what they would like, and what they buy or sell.

signal closed
signal starter_requested(action: String)
signal story_requested(who: String, stage: int)
const STORIES := preload("res://src/garden/neighbor_stories.gd")
var _telling := false
var _keepsake := TextureRect.new()
var _coin := TextureRect.new()
var _shelf_offset := 0
var _stall_words := ""
var _tea := false
var _story := CozyTheme.button("Hear a story", _toggle_story)
var _chapter := CozyTheme.button("", _advance_story)
var _story_title := CozyTheme.heading("", 26)
var _story_note := CozyTheme.note()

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

var neighbor: Neighbor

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
	_coin.texture = ToolIcons.coin(30)
	_coin.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	top.add_child(_coin)
	_purse.add_theme_font_size_override("font_size", 26)
	top.add_child(_purse)

	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.add_theme_font_size_override("font_size", 22)
	var story_heading := HBoxContainer.new()
	story_heading.add_theme_constant_override("separation", 16)
	_keepsake.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	story_heading.add_child(_keepsake)
	_story_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_story_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	story_heading.add_child(_story_title)
	column.add_child(story_heading)
	column.add_child(_speech)
	column.add_child(_story_note)
	_story_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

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
	CozyTheme.secondary(_story)
	bottom.add_child(_story)
	bottom.add_spacer(false)
	bottom.add_child(_chapter)
	bottom.add_child(_all)
	bottom.add_child(_bye)
	column.add_child(bottom)
	visible = false
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if visible and patch.has("outing") and patch.get("find") in ["tea", "ribbon"] and not _telling and not _tea:
			if (neighbor.id == "pip" and patch.find == "ribbon") or (neighbor.id == "bramble" and patch.find == "tea"):
				say(patch.discovery)
		if visible and patch.has("project") and not _telling and not _tea:
			if Session.garden.project.decided and Session.garden.project.PROJECTS[Session.garden.project.current].who == neighbor.id:
				say(patch.discovery)
			refresh()
		if visible and (patch.has("market") or patch.has("outing")):
			refresh())
	Session.permissions_changed.connect(func() -> void:
		if visible:
			refresh())


func open(neighbor_id: String) -> void:
	_telling = false
	_tea = false
	neighbor = Neighbor.find(neighbor_id)
	var market := Session.garden.market
	_title.text = neighbor.title
	_role.text = neighbor.role
	_greet()
	var project := Session.garden.project
	if neighbor_id == "bramble" and Place.here.id == Place.HOME and Session.garden.first_days.enabled:
		match Session.clock.day:
			1: say("See the picnic stump out back? We share our first cuttings there. Have a pot of cress for your doorstep!")
			3: say("I've buttered the bread. A little cress would be lovely. There's a place for you either way.")
		if Session.clock.day >= 7 and Session.garden.first_days.toast == "" and not project.busy(neighbor_id, Session.clock.day):
			say("The kettle's on. Come as you are!" if Session.clock.day == 7 else "I've kept your cup warm. Still time for tea!")
	if neighbor.trade == Neighbor.Trade.WEATHER:
		say("%s\n%s" % [_speech.text, GardenWords.outlook(Session.weather, Session.clock.day)])
	if not Session.may_trade(Session.own_id()) and not project.busy(neighbor_id, Session.clock.day):
		say("The host is minding the purse today, so just come and chat.")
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
	if not _telling:
		_speech.text = text


func _greet() -> void:
	var project := Session.garden.project
	var day := Session.clock.day
	var lines := project.memories(neighbor.id)
	if Place.here.id == Place.HOME and project.busy(neighbor.id, day):
		say(project.question())
	elif not lines.is_empty() and day % 3 == 0:
		say(lines[(day / 3) % lines.size()])
	else:
		say(neighbor.greeting(Session.garden.market, day, lines.size()))


func _toggle_story() -> void:
	if not _telling:
		_shelf_offset = _scroll.scroll_vertical
		_stall_words = _speech.text
	_telling = not _telling
	if not _telling:
		_speech.text = _stall_words
	refresh()
	if not _telling:
		_scroll.set_deferred("scroll_vertical", _shelf_offset)
	if _chapter.visible:
		_chapter.grab_focus()
	else:
		_story.grab_focus()


func _advance_story() -> void:
	var stage: int = Session.garden.market.stories.get(neighbor.id, STORIES.INTRO)
	if stage in [STORIES.INTRO, STORIES.RETURN]:
		story_requested.emit(neighbor.id, stage)


func _story_page(market: Market) -> void:
	var stage: int = market.stories.get(neighbor.id, STORIES.INTRO)
	_story.text = "Back to stall" if _telling else ["Hear a story", "Read clue", "Return find", "Our story"][stage]
	_story_title.get_parent().visible = _telling
	_story_note.visible = _telling and stage in [STORIES.SEARCH, STORIES.RESTORED]
	_role.visible = not _telling
	_purse.visible = not _telling
	_coin.visible = not _telling
	_bye.visible = not _telling
	_scroll.visible = not _telling
	_chapter.visible = _telling and stage in [STORIES.INTRO, STORIES.RETURN]
	if not _telling:
		return
	_shelves.hide()
	_wish.hide()
	_all.hide()
	var tale: Dictionary = STORIES.TALES[neighbor.id]
	_story_title.text = tale.title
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
			_story_note.text = Controls.fill("Face the %s and press {interact}.") % tale.item
		STORIES.RETURN:
			_speech.text = tale.returning
			_chapter.text = "Let's do it!"
		STORIES.RESTORED:
			_speech.text = tale.finish
			_story_note.text = "Grand Botanical Garden · %d of 4 restored. Visit the bell by the market path." % STORIES.restored(market.stories)
	reset_size()


func refresh() -> void:
	var market := Session.garden.market
	_purse.text = TravelCard.grouped(market.coins)
	_story_page(market)
	if _telling:
		if not _chapter.visible and not _story.has_focus():
			_story.grab_focus()
		return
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
	var outing := Session.garden.outing
	if Place.here.id == Place.HOME and outing.day == Session.clock.day and not _tea:
		var project := Session.garden.project
		if project.busy(neighbor.id, Session.clock.day):
			for option in 2:
				var title: String = project.PROJECTS[project.current].options[option]
				_rows.add_child(CozyTheme.button(title, starter_requested.emit.bind(project.token(option))))
		var label := ""
		if neighbor.id == "bramble" and outing.active("tea") and not _recipes:
			label = "Share a cup and a story"
		if neighbor.id == "pip" and outing.active("ribbon") and outing.stage == 1:
			label = "Return the windblown ribbon"
		if label != "":
			_rows.add_child(CozyTheme.button(label, starter_requested.emit.bind(outing.token())))
		if not project.busy(neighbor.id, Session.clock.day) and not _recipes:
			for key in project.completed:
				var past: Dictionary = project.PROJECTS[key]
				if past.who == neighbor.id:
					var pick: int = project.completed[key]
					_rows.add_child(CozyTheme.button("Remember together · " + past.options[pick], say.bind(past.memory[pick])))
	match neighbor.trade:
		Neighbor.Trade.CROPS:
			_market_tabs(market)
			if _tea:
				_list_tea(market)
			elif _recipes:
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
	if not visible or _telling:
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
	_wish_note.text = "You have %d. In return: %d coins%s." % [have, request["coins"],
		" and some %s" % Species.find(request["gift"]).starts_name() if request["gift"] != "" else ""]
	_give.text = "Hand over %d" % request["count"]
	_give.disabled = have < request["count"] or not Session.may_trade(Session.own_id())


func _on_give() -> void:
	Session.trade("give", neighbor.id)


func _market_tabs(market: Market) -> void:
	_clear_tabs()
	for recipes in [false, true]:
		var label := "Picnic recipes   %d / %d" % [market.picnic.size(), Market.RECIPES.size()] if recipes else "Sell produce"
		var tab := CozyTheme.tab(label, func() -> void:
			if _tea:
				say(neighbor.greeting(market, Session.clock.day))
			_tea = false
			_recipes = recipes
			refresh()
			_scroll.scroll_vertical = 0)
		tab.button_pressed = not _tea and recipes == _recipes
		tab.set_meta("deal", "recipes" if recipes else "crops")
		_shelves.add_child(tab)
	if Place.here.id == Place.HOME and Session.clock.day >= 7:
		var tea_tab := CozyTheme.tab("Join for tea" if Session.garden.first_days.toast == "" else "Our toast", func() -> void:
			_tea = true
			refresh()
			_scroll.scroll_vertical = 0)
		tea_tab.button_pressed = _tea
		tea_tab.set_meta("deal", "tea")
		_shelves.add_child(tea_tab)


func _list_tea(market: Market) -> void:
	_wish.hide()
	var first := Session.garden.first_days
	if first.toast != "":
		var line := "To friends! I tied a blue bow on the table." if first.toast == "friends" else "To the garden! A daisy for the table."
		var tomorrow := Session.weather.on(Session.clock.day + 1)
		say(line + (" Rain tomorrow. Listen for frogs by the pond." if tomorrow.is_wet() else " Tomorrow, try the pond path with your camera."))
		_rows.add_child(CozyTheme.note("Thank you for the %s!" % Species.find(first.offering).item if first.offering != "" else "Your company was enough."))
		return
	say(first.memory() + " Shall we raise our cups?")
	for who: String in first.TOASTS:
		_rows.add_child(CozyTheme.button("To friends!" if who == "friends" else "To the garden!", starter_requested.emit.bind(who)))
	if first.offering != "":
		_rows.add_child(CozyTheme.note("One %s for the table. Thank you!" % Species.find(first.offering).item))
	elif Session.may_trade(Session.own_id()):
		for crop: String in market.stores:
			if market.spare(crop) > 0:
				_rows.add_child(CozyTheme.button("Share one %s before the toast" % Species.find(crop).item, starter_requested.emit.bind("bring/" + crop)))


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
	if Place.here.id == Place.HOME:
		var action := Session.garden.first_days.stall_action(Session.clock.day)
		if action != "":
			var label := "Take a free cress pot" if action == "pot" else "Give one cress cutting for sandwiches"
			var button := CozyTheme.button(label, starter_requested.emit.bind(action))
			_rows.add_child(button)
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
		if _telling:
			_toggle_story()
		elif focused and focused.has_meta("confirmed") and focused.get_meta("confirmed"):
			focused.release_focus()
			focused.grab_focus()
		else:
			close()
