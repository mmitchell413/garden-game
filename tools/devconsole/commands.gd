extends RefCounted
## What the developer console understands. Each line is a command and what it is about, and the
## answer is a line or more to show. See docs/DEV_CONSOLE.md.
##
## Changes go through Session, so friends see them and they are saved like everything else.

const HELP: Dictionary[String, Array] = {
	"give": ["give <what> [how many]", "coins, compost, a material, a plant or variety (its seeds) or a crafted decoration. Also: give crop <plant>, give seeds, give materials, give decorations. Less than 0 takes away."],
	"unlock": ["unlock <what>", "all, regions, a garden (prairie), a gate (prairie/creek), plants, tools or plans."],
	"go": ["go <garden>", "Travels there now, and unlocks it if need be."],
	"sleep": ["sleep [nights]", "Passes nights, with growth, weather and mail."],
	"date": ["date <season> [day]", "Jumps ahead to the next such date. Nothing grows on the way."],
	"time": ["time <hour>", "Such as 6, 18:30 or 9pm, on the same day."],
	"weather": ["weather <kind>", "Gives today this weather, if the season has it. The forecast changes too."],
	"grow": ["grow", "Makes every plant here ready to harvest."],
	"water": ["water", "Waters and feeds all the soil here."],
	"list": ["list <what>", "gardens, gates, plants, materials, decorations or weather."],
	"clear": ["clear", "Empties this window."],
	"help": ["help [command]", "This list."],
}
const SHORTCUTS: Array[String] = ["coins", "compost", "seeds", "materials"]
const LISTS: Array[String] = ["gardens", "gates", "plants", "materials", "decorations", "weather"]
const UNLOCKS: Array[String] = ["all", "regions", "plants", "tools", "plans"]
const GIFTS: Array[String] = ["coins", "compost", "crop", "seeds", "materials", "decorations"]
const DEFAULT_COINS := 1000
const DEFAULT_COUNT := 10
const MOST := 1000000
const MOST_NIGHTS := GardenCalendar.DAYS_PER_YEAR
## The latest hour that can be set, a little before the day ends by itself.
const LAST_HOUR := 23.9
## Weather comes from one number for the whole garden, so a kind of weather is found by trying.
const WEATHER_TRIES := 4000


## Does what a line says and returns the answer.
static func run(line: String) -> String:
	var words := line.strip_edges().to_lower().split(" ", false)
	if words.is_empty():
		return ""
	var verb := words[0]
	words.remove_at(0)
	if verb in SHORTCUTS:
		words.insert(0, verb)
		verb = "give"
	if not HELP.has(verb):
		return "There is no command \"%s\". Type help for the list." % verb
	match verb:
		"help":
			return _help(words)
		"list":
			return _list(_name(words))
	if not Session.is_active():
		return "Open a garden first."
	if not Session.is_host():
		return "Only the host can use the console."
	if Session._curtain_left > 0.0:
		return "Wait until you arrive."
	match verb:
		"give":
			return _give(words)
		"unlock":
			return _unlock(_name(words))
		"go":
			return _go(_name(words))
		"sleep":
			return _sleep(words)
		"date":
			return _date(words)
		"time":
			return _time("".join(words))
		"weather":
			return _weather(_name(words))
		"grow":
			return _grow()
		"water":
			return _water()
	return ""


## Everything the last word of an unfinished line could become.
static func endings(line: String) -> Array[String]:
	var words := line.to_lower().split(" ", false)
	if line.ends_with(" ") or words.is_empty():
		words.append("")
	var start := words[-1]
	var choices: Array = []
	if words.size() == 1:
		choices = HELP.keys() + SHORTCUTS
	elif words.size() == 2:
		match words[0]:
			"give":
				choices = GIFTS + materials().keys() + decorations().keys() + plants().keys() + varieties().values().map(_plain)
			"unlock":
				choices = UNLOCKS + gardens().keys() + gates().keys()
			"go":
				choices = gardens().keys()
			"date":
				choices = _seasons()
			"weather":
				choices = kinds_of_weather().keys()
			"list":
				choices = LISTS
			"help":
				choices = HELP.keys()
	elif words.size() == 3 and words[0] == "give" and words[1] == "crop":
		choices = plants().keys()
	var found: Array[String] = []
	found.assign(choices.filter(func(choice: String) -> bool: return choice.begins_with(start)))
	return found


# --- Names -------------------------------------------------------------------------------

# Each of these is id -> what it is called.

static func gardens() -> Dictionary:
	var found := {}
	for place in Place.all():
		found[place.id] = place.title
	return found


## Only those that cost something. The rest are never closed.
static func gates() -> Dictionary:
	var found := {}
	for place in Place.all():
		if Market.GROUNDS.has(place):
			for ground: String in place.land["grounds"]:
				if place.land["grounds"][ground]["cost"] > 0:
					found[Market.GROUNDS.key(place, ground)] = place.land["grounds"][ground]["name"].trim_prefix("the ")
	return found


static func plants() -> Dictionary:
	var found := {}
	for species in Species.all():
		found[species.id] = species.title
	return found


## Packet -> name, for the special kinds such as "honey drop".
static func varieties() -> Dictionary:
	var found := {}
	for variety in Variety.all():
		found[variety.packet] = variety.title
	for variety in Variety.own_in(Session.garden.market):
		found[variety.packet] = variety.title
	return found


static func materials() -> Dictionary:
	var found := {}
	for material in RawMaterial.all():
		found[material.id] = material.title
	return found


## Only what can be crafted, because the rest is never kept in the inventory.
static func decorations() -> Dictionary:
	var found := {}
	for kind in PieceKind.all():
		if not kind.craft.is_empty():
			found[kind.id] = kind.title
	return found


## A vase comes with flowers in it, and a drying rack with herbs.
static func _filled(id: String) -> String:
	if not PieceKind.find(id).has_choice():
		return id
	return id + ("/marigold" if PieceKind.find(id + "/marigold") else "/thyme")


static func kinds_of_weather() -> Dictionary:
	var found := {}
	for kind in DayWeather.NAMES:
		found[_plain(kind)] = kind
	return found


static func _seasons() -> Array:
	return GardenCalendar.SEASON_NAMES.map(func(season: String) -> String: return season.to_lower())


static func _name(words: PackedStringArray) -> String:
	return "_".join(words)


static func _plain(text: String) -> String:
	return text.to_lower().replace("'", "").replace(" ", "_").replace("-", "_")


## The id that is meant: exactly this id or name, or else the only one that starts with it. Gates
## also answer to their own name without the garden. "" when none or several fit.
static func pick(from: Dictionary, wanted: String) -> String:
	wanted = _plain(wanted)
	if wanted == "":
		return ""
	var near: Array[String] = []
	for id: String in from:
		var names: Array[String] = [id, _plain(from[id]), id.get_slice("/", 1)]
		if wanted in names:
			return id
		if names.any(func(called: String) -> bool: return called.begins_with(wanted)):
			near.append(id)
	return near[0] if near.size() == 1 else ""


static func _unknown(what: String, wanted: String, from: Array) -> String:
	if wanted == "":
		return "Which %s? There is %s." % [what, ", ".join(from)] if from.size() <= 20 else "Which %s?" % what
	var close := from.filter(func(id: String) -> bool: return id.contains(wanted) or id.similarity(wanted) > 0.5)
	return "There is no %s \"%s\".%s" % [what, wanted, "" if close.is_empty() else " Did you mean %s?" % " or ".join(close.slice(0, 5))]


# --- Reading -------------------------------------------------------------------------------

static func _help(words: PackedStringArray) -> String:
	if not words.is_empty() and HELP.has(words[0]):
		return "%s\n    %s" % [HELP[words[0]][0], HELP[words[0]][1]]
	var lines := PackedStringArray()
	for verb in HELP:
		lines.append("%s\n    %s" % [HELP[verb][0], HELP[verb][1]])
	return "\n".join(lines)


static func _list(what: String) -> String:
	var from := {}
	match what:
		"gardens": from = gardens()
		"gates": from = gates()
		"plants": from = plants()
		"materials": from = materials()
		"decorations": from = decorations()
		"weather": from = kinds_of_weather()
		_: return "List what? There is %s." % ", ".join(LISTS)
	return ", ".join(from.keys())


# --- Giving --------------------------------------------------------------------------------

static func _give(words: PackedStringArray) -> String:
	var count := 0
	var is_counted := not words.is_empty() and words[-1].is_valid_int()
	if is_counted:
		count = clampi(words[-1].to_int(), -MOST, MOST)
		words.remove_at(words.size() - 1)
	var what := _name(words)
	if not is_counted:
		count = DEFAULT_COINS if what == "coins" else DEFAULT_COUNT
	var market := Session.garden.market
	var answer := ""
	if what == "coins":
		market.coins = clampi(market.coins + count, 0, MOST * 100)
		answer = "%s coins, so you have %s." % [_signed(count), Market.GROUNDS.thousands(market.coins) if market.coins < MOST else str(market.coins)]
	elif what == "compost":
		market.compost = maxi(market.compost + count, 0)
		answer = "%s compost, so you have %d." % [_signed(count), market.compost]
	elif what == "seeds":
		for id: String in plants():
			_add(market.seeds, id, count)
		answer = "%s seeds of all %d plants." % [_signed(count), plants().size()]
	elif what == "materials":
		for id: String in materials():
			_add(market.materials, id, count)
		answer = "%s of every material." % _signed(count)
	elif what == "decorations":
		for id: String in decorations():
			market.store(_filled(id), count)
		answer = "%s of every decoration that can be crafted." % _signed(count)
	elif what == "crop" or what.begins_with("crop_"):
		return _give_crop(what.trim_prefix("crop").trim_prefix("_"), count)
	elif pick(materials(), what) != "":
		var id := pick(materials(), what)
		_add(market.materials, id, count)
		answer = "%s %s, so you have %d." % [_signed(count), materials()[id], market.materials[id]]
	elif pick(decorations(), what) != "":
		var id := pick(decorations(), what)
		market.store(_filled(id), count)
		answer = "%s %s, so you have %d." % [_signed(count), decorations()[id], market.crafted.get(_filled(id), 0)]
	elif pick(plants(), what) != "":
		var species := Species.find(pick(plants(), what))
		_add(market.seeds, species.id, count)
		answer = "%s %s, so you have %d." % [_signed(count), species.starts_name(), market.seeds[species.id]]
	elif pick(varieties(), what) != "":
		var variety := Variety.in_packet(pick(varieties(), what))
		_add(market.seeds, variety.packet, count)
		answer = "%s %s seeds, so you have %d." % [_signed(count), variety.title, market.seeds[variety.packet]]
	else:
		return _unknown("gift", what, GIFTS + materials().keys() + decorations().keys() + plants().keys() + varieties().values().map(_plain))
	_share_market()
	return answer


static func _give_crop(what: String, count: int) -> String:
	var id := pick(plants(), what)
	if id == "":
		return _unknown("crop", what, plants().keys())
	var market := Session.garden.market
	if count > 0:
		market.add_produce(id, count, 1.0)
	elif count < 0:
		market._take_from_basket(id, mini(-count, market.count_of(id)))
	_share_market()
	return "%s %s, so there are %d in the basket." % [_signed(count), Species.find(id).plural, market.count_of(id)]


static func _add(to: Dictionary, id: String, count: int) -> void:
	to[id] = maxi(to.get(id, 0) + count, 0)


static func _signed(count: int) -> String:
	return "%+d" % count


# --- Unlocking -----------------------------------------------------------------------------

static func _unlock(what: String) -> String:
	var answers := PackedStringArray()
	if what in ["all", "regions"]:
		for id: String in gardens():
			Session.garden.market.gardens[id] = true
		for id: String in gates():
			_open_gate(id)
		answers.append("All %d gardens and their %d gates are open." % [gardens().size(), gates().size()])
	if what in ["all", "plants"]:
		answers.append(_unlock_plants())
	if what in ["all", "tools"]:
		for upgrade in Upgrade.all():
			Session.garden.market.levels[upgrade.id] = upgrade.steps.size()
		answers.append("Every tool is at its best, and you have the almanac.")
	if what in ["all", "plans"]:
		var market := Session.garden.market
		market.prizes = (1 << GardenCalendar.SEASONS_PER_YEAR) - 1
		market.fireflies = Market.ALL_LIGHTS
		market.butterflies |= 1
		answers.append("Every decoration that has to be earned can be built.")
	if answers.is_empty():
		var garden := pick(gardens(), what)
		var gate := pick(gates(), what)
		if garden != "":
			Session.garden.market.gardens[garden] = true
			answers.append("The way to %s is open. Its gates are unlocked one by one, or with: unlock regions" % gardens()[garden])
		elif gate != "":
			Session.garden.market.gardens[gate.get_slice("/", 0)] = true
			_open_gate(gate)
			answers.append("The gate to the %s in %s is open." % [gates()[gate], gardens()[gate.get_slice("/", 0)]])
		else:
			return _unknown("region", what, UNLOCKS + gardens().keys() + gates().keys())
	_share_market()
	return "\n".join(answers)


static func _open_gate(id: String) -> void:
	var market := Session.garden.market
	if market.grounds.has(id):
		return
	market.grounds[id] = true
	Market.GROUNDS.WORK[id.get_slice("/", 0)].prepare(id.get_slice("/", 1), market)


## Plants come into stock by what has been picked, so the record has to say that some were.
static func _unlock_plants() -> String:
	var market := Session.garden.market
	var kinds := 0
	var rare_kinds := 0
	for species in Species.all():
		market.pickings = maxi(market.pickings, species.unlock_after)
		kinds = maxi(kinds, species.unlock_kinds)
		rare_kinds = maxi(rare_kinds, species.unlock_rare)
	var marked := 0
	for tier: String in ["rare", "common"]:
		for species in Species.all():
			var is_enough := market.kinds_grown("rare") >= rare_kinds if tier == "rare" else market.kinds_grown() >= kinds
			if is_enough:
				break
			if species.tier == tier and market.harvested.get(species.id, 0) == 0:
				market.harvested[species.id] = 1
				marked += 1
	market.new_on_the_shelf()
	return "Every plant is in stock.%s" % (" For that, the journal now counts %d more kinds as grown." % marked if marked else "")


# --- Traveling and time --------------------------------------------------------------------

static func _go(what: String) -> String:
	var id := pick(gardens(), what)
	if id == "":
		return _unknown("garden", what, gardens().keys())
	if id == Place.here.id:
		return "You are in %s already." % gardens()[id]
	if Session.is_in_bed(Session.own_id()):
		return "Get out of bed first."
	Session.garden.market.gardens[id] = true
	_share_market()
	if not Session.trip.is_empty() and Session.trip["to"] != id:
		Session._call_off_trip("The trip is off.")
	Session.suggest_trip(id)
	# With friends here, the host's second yes sets out without waiting for theirs.
	if Session._curtain_left <= 0.0:
		Session.answer_trip(true)
	return "Off to %s." % gardens()[id]


static func _sleep(words: PackedStringArray) -> String:
	var nights := 1
	if not words.is_empty():
		if not words[0].is_valid_int() or words[0].to_int() < 1 or words[0].to_int() > MOST_NIGHTS:
			return "Between 1 and %d nights." % MOST_NIGHTS
		nights = words[0].to_int()
	# The scene only has to see the last morning.
	Session.set_block_signals(true)
	for night in nights:
		if night == nights - 1:
			Session.set_block_signals(false)
		Session.clock.start_next_day()
		Session._start_new_day()
	return "Good morning. It is %s." % GardenCalendar.label(Session.clock.day)


static func _date(words: PackedStringArray) -> String:
	var season := -1
	var seasons := _seasons()
	for i in seasons.size():
		if not words.is_empty() and (seasons[i] as String).begins_with(words[0]) and words[0].length() > 1:
			season = i
	var date := 1
	if words.size() > 1:
		date = words[1].to_int() if words[1].is_valid_int() else 0
	if words.size() > 0 and words[0] == "fall":
		season = GardenCalendar.Season.AUTUMN
	if season < 0 or date < 1 or date > GardenCalendar.DAYS_PER_SEASON:
		return "A season and a day from 1 to %d, such as: date summer 5" % GardenCalendar.DAYS_PER_SEASON
	var day := (GardenCalendar.year_of(Session.clock.day) - 1) * GardenCalendar.DAYS_PER_YEAR + season * GardenCalendar.DAYS_PER_SEASON + date
	if day == Session.clock.day:
		return "It is %s already." % GardenCalendar.label(day)
	if day < Session.clock.day:
		day += GardenCalendar.DAYS_PER_YEAR
	_jump_to(day)
	return "It is %s." % GardenCalendar.label(day)


static func _jump_to(day: int) -> void:
	var garden := Session.garden
	Session._clear_trail()
	Session.clock.day = day
	Session.clock.hour = DayClock.DAY_START_HOUR
	garden.current_day = day
	garden.rained = 0.0
	garden.festival_stops = 0
	if Place.here.id == Place.HOME:
		Session._select_outing(garden, Session.weather)
	Session._scatter_nodes()
	Session.sleepers.clear()
	var notes: Array[String] = []
	for id in Session._guest_ids():
		Session._begin_day.rpc_id(id, day, Session.clock.hour, garden.to_dictionary(), notes, Session.visits)
	Session.save_garden()
	Session.garden_replaced.emit()
	Session.sleepers_changed.emit()
	Session.day_started.emit(day, notes)


## Reads "18", "18:30", "6pm" or "6:30pm". Returns -1 for anything else.
static func read_hour(text: String) -> float:
	var form := RegEx.create_from_string("^(\\d{1,2})(?::(\\d{2}))?(am|pm)?$").search(text)
	if form == null:
		return -1.0
	var hour := form.get_string(1).to_int()
	var minutes := form.get_string(2).to_int()
	if minutes > 59 or (form.get_string(3) != "" and (hour < 1 or hour > 12)):
		return -1.0
	if form.get_string(3) != "":
		hour = hour % 12 + (12 if form.get_string(3) == "pm" else 0)
	return hour + minutes / 60.0


static func _time(text: String) -> String:
	var hour := read_hour(text)
	if hour < DayClock.DAY_START_HOUR or hour >= DayClock.DAY_END_HOUR:
		return "A time from 6 AM to midnight, such as 14, 18:30 or 9pm. For the next morning: sleep"
	Session.clock.hour = minf(hour, LAST_HOUR)
	Session._send_clock()
	return "It is %s." % Session.clock.time_label()


static func _weather(what: String) -> String:
	var name := pick(kinds_of_weather(), what)
	if name == "":
		return _unknown("weather", what, kinds_of_weather().keys())
	if Session.roster.size() > 1:
		return "The weather can only be changed while you are alone."
	var kind := kinds_of_weather().keys().find(name)
	var day := Session.clock.day
	for i in WEATHER_TRIES:
		var other := Weather.new(Weather.new_seed(), Place.here.climate)
		if other.on(day).kind != kind:
			continue
		Session.weather = other
		Session.garden.rained = 0.0
		Session.save_garden()
		Session.garden_replaced.emit()
		var today := other.on(day)
		return "%s today%s." % [today.name_text(), "" if today.ends <= today.starts else ", from %s to %s" % [_clock_text(today.starts), _clock_text(today.ends)]]
	return "%s never has that on %s. Try another date first, such as: date %s" % [Place.here.title, GardenCalendar.label(day), "winter 10" if name == "snow" else "summer 10"]


static func _clock_text(hour: float) -> String:
	var clock := DayClock.new()
	clock.hour = hour
	return clock.time_label()


# --- The garden ----------------------------------------------------------------------------

static func _grow() -> String:
	var garden := Session.garden
	var changed := {}
	for id in garden.plants:
		if garden.stage_of(id) in [Garden.Stage.SPENT, Garden.Stage.RIPE]:
			continue
		var plant := garden.plants[id]
		plant["growth"] = garden.species_of(id).days
		plant["ripe_nights"] = 0
		plant["asleep"] = false
		changed[id] = plant.duplicate()
	if changed.is_empty():
		return "Nothing here is still growing."
	_share({"plants": changed})
	return "%d %s ready to harvest." % [changed.size(), "plant is" if changed.size() == 1 else "plants are"]


static func _water() -> String:
	var garden := Session.garden
	for square in garden.soil:
		garden.soil[square]["moisture"] = 1.0
		garden.soil[square]["nutrients"] = 1.0
	_share({"soil": garden.soil.duplicate(true)})
	return "All the soil is wet and rich."


static func _share_market() -> void:
	_share({"market": Session.garden.market.to_dictionary()})


static func _share(patch: Dictionary) -> void:
	Session._spread_patch(patch)
	Session.save_garden()
