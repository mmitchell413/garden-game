extends RefCounted
## The letters in the mailbox. A week of them stays there, and enclosures wait as long as they need
## to. The letters are in data/letters.json:
##
##   from, title, body   as it is read. "name" in curly brackets is the crop, flower or flag it is about
##   gift, count         what is enclosed, if anything
##   sky, season         an everyday letter for this weather or time of year
##   only                never by chance: the welcome, and Pip's seed catalog. See winter_evening.gd
##   event               sent once, on the morning after something happened. See _has_happened
##   thread              the next chapter of a longer exchange. "replies" are two short answers, and
##                       "then" opens a chapter: for the first answer, the second, or none

const FILE := preload("res://data/letters.json")
const WEEK := 7
## Nights before an everyday letter can come again, as long as there are others.
const REST := 30
## The night a thread begins, and how many nights pass between chapters.
const THREADS := {"teasel": 9, "dot": 14}
const CHAPTER_EVERY := 6

static var LETTERS: Dictionary = FILE.data

## Newest first. An entry has an id, a day and a place, and sometimes "name", "reply" or "keep".
var letters: Array[Dictionary] = []
## Kept for good: what happened once, the threads, and any other letter you like.
var box: Array[Dictionary] = []
var pending: Dictionary[String, int] = {}
## Letter id -> the night it was last sent.
var sent: Dictionary[String, int] = {}
## Whether the newest letter has not been looked at.
var is_unread := false


## A postscript belongs to the original letter, even long after the gift is collected.
func body(entry: Dictionary) -> String:
	var letter: Dictionary = LETTERS[entry.id]
	var text: String = letter.body
	if letter.has("then"):
		text = letter.then[entry.get("then", 2)] + "\n\n" + text
	if entry.id == "welcome" and entry.place == Place.HOME and entry.day == 2:
		text += "\n\nP.S. I saw a blue feather by your mailbox. Have a peek under the leaves on the way to the gate!"
	return text.format({"name": entry.get("name", "")})


static func gift_of(id: String) -> String:
	return LETTERS[id].get("gift", "")


static func is_keepsake(id: String) -> bool:
	return LETTERS[id].has("event") or LETTERS[id].has("thread")


func is_only_gift(index: int) -> bool:
	var letter: Dictionary = LETTERS[letters[index].id]
	return index == 0 and letter.has("gift") and pending.size() == 1 and pending.get(letter.gift) == int(letter.count)


## The replies you can still send with this letter. The next chapter closes the question.
func replies(entry: Dictionary) -> Array:
	var letter: Dictionary = LETTERS[entry.id]
	if not letter.has("replies") or entry.has("reply") or sent.has(_next(entry.id)):
		return []
	return letter.replies


func find(day: int) -> Dictionary:
	for entry in letters + box:
		if entry.day == day:
			return entry
	return {}


func answer(day: int, choice: int) -> bool:
	var entry := find(day)
	if entry.is_empty() or choice < 0 or choice >= replies(entry).size():
		return false
	entry["reply"] = choice
	return true


## Puts an everyday letter in the box, or takes it out again.
func keep(day: int) -> bool:
	var entry := find(day)
	if entry.is_empty() or is_keepsake(entry.id):
		return false
	if entry.has("keep"):
		entry.erase("keep")
		box.erase(entry)
	else:
		entry["keep"] = true
	return true


## Everything that is kept, newest first, including what is still in the mailbox.
func keepsakes() -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	for entry in letters:
		if entry.has("keep") or is_keepsake(entry.id):
			kept.append(entry)
	return kept + box


func deliver(day: DayWeather, place: String, night: int, market: Market = null) -> String:
	var id := _choose(day, night, market)
	var entry := {"id": id, "day": day.day, "place": place}
	var name := _name_for(LETTERS[id].get("event", ""), market)
	if id == "catalog":
		WinterEvening.print_catalog(market, day.day)
	elif id == "catalog_seeds":
		var seeds := WinterEvening.order(market.folk)
		for what: String in seeds:
			pending[what] = pending.get(what, 0) + WinterEvening.GIFT_SEEDS
		name = _listed(seeds.map(func(what: String) -> String: return Species.find(what).starts_text(WinterEvening.GIFT_SEEDS)))
		market.folk.catalog["sent"] = true
	if name != "":
		entry["name"] = name
	if LETTERS[id].has("then"):
		entry["then"] = 2
		for past in letters + box:
			if _next(past.id) == id:
				entry["then"] = past.get("reply", 2)
	letters.push_front(entry)
	sent[id] = night
	is_unread = true
	if letters.size() > WEEK:
		var last: Dictionary = letters.pop_back()
		if last.has("keep") or is_keepsake(last.id):
			box.push_front(last)
	var letter: Dictionary = LETTERS[id]
	if letter.has("gift"):
		pending[letter.gift] = pending.get(letter.gift, 0) + int(letter.count)
	return letter.from


func _choose(day: DayWeather, night: int, market: Market) -> String:
	if letters.is_empty() and not sent.has("welcome"):
		return "welcome"
	if market:
		if WinterEvening.wants_catalog(market.folk, day.day):
			return "catalog"
		if not WinterEvening.is_winter(day.day) and not WinterEvening.order(market.folk).is_empty():
			return "catalog_seeds"
		for id: String in LETTERS:
			if LETTERS[id].has("event") and not sent.has(id) and _has_happened(LETTERS[id].event, market, day):
				return id
	for thread: String in THREADS:
		var chapter := _next_chapter(thread, night)
		if chapter != "":
			return chapter
	var kind := (DayWeather.Kind.keys()[day.kind] as String).to_lower()
	var season := GardenCalendar.season_name(day.day)
	var about_today: Array[String] = []
	var others: Array[String] = []
	for id: String in LETTERS:
		var letter: Dictionary = LETTERS[id]
		if letter.has("event") or letter.has("thread") or letter.has("only") or (letter.has("season") and season not in letter.season):
			continue
		if letter.has("sky"):
			if kind in letter.sky and night - sent.get(id, -99) > WEEK:
				about_today.append(id)
		elif night - sent.get(id, -99) > REST:
			others.append(id)
		elif night - sent.get(id, -99) > WEEK and others.is_empty():
			about_today.append(id)
	# A letter about the weather comes first, one that has never been sent before any other.
	var choices := about_today.filter(func(id: String) -> bool: return LETTERS[id].has("sky"))
	if choices.is_empty():
		choices = others if not others.is_empty() else about_today
	var newest := choices.filter(func(id: String) -> bool: return not sent.has(id))
	if not newest.is_empty():
		choices = newest
	return choices[hash([night, day.kind]) % choices.size()]


func _next_chapter(thread: String, night: int) -> String:
	var latest := -99
	for number in range(1, 20):
		var id := "%s_%d" % [thread, number]
		if not LETTERS.has(id):
			return ""
		if sent.has(id):
			latest = sent[id]
		elif night >= THREADS[thread] and night - latest >= CHAPTER_EVERY:
			return id
		else:
			return ""
	return ""


static func _next(id: String) -> String:
	return "%s_%d" % [LETTERS[id].thread, id.get_slice("_", 1).to_int() + 1] if LETTERS[id].has("thread") else ""


static func _has_happened(event: String, market: Market, day: DayWeather) -> bool:
	match event:
		"harvest": return market.pickings > 0
		"gold": return _gold(market) != ""
		"named": return not market.names.is_empty()
		"snow": return day != null and day.kind == DayWeather.Kind.SNOW
		"year": return market.nights >= GardenCalendar.DAYS_PER_YEAR
		"flag": return market.folk.first_flag != ""
	if event.begins_with("evening_"):
		return market.folk.evenings.has(event.trim_prefix("evening_"))
	return market.has_companion(event)


static func _gold(market: Market) -> String:
	for id in market.sizes:
		if market.size_tier(Species.find(id)) == CropSize.Tier.GOLD:
			return id
	return ""


static func _name_for(event: String, market: Market) -> String:
	match event:
		"harvest": return Species.find(market.folk.picked if market.folk.picked != "" else market.harvested.keys()[0]).item
		"gold": return Species.find(market.folk.medal if market.folk.medal != "" and market.size_tier(Species.find(market.folk.medal)) == CropSize.Tier.GOLD else _gold(market)).item
		"named": return market.names.values()[-1]
		"evening_autumn": return Species.find(market.folk.brought).item if market.folk.brought != "" else "company"
		"flag": return WindSignal.title(market.folk.first_flag)
	return ""


static func _listed(words: Array) -> String:
	return words[0] if words.size() == 1 else ", ".join(words.slice(0, -1)) + " and " + words[-1]


## An older garden has seen a good deal already. Nobody writes about that as if it were news.
func catch_up(market: Market) -> void:
	for id: String in LETTERS:
		if LETTERS[id].has("event") and _has_happened(LETTERS[id].event, market, null):
			sent[id] = 0
	if market.nights > GardenCalendar.DAYS_PER_SEASON * 4:
		sent["first_snow"] = 0


func to_dictionary() -> Dictionary:
	return {"letters": letters.duplicate(true), "box": box.duplicate(true), "pending": pending.duplicate(), "sent": sent.duplicate(), "unread": is_unread}


func restore(raw: Variant) -> void:
	letters.clear()
	box.clear()
	pending.clear()
	sent.clear()
	is_unread = false
	if not raw is Dictionary or not raw.get("letters") is Array:
		return
	_read(raw.letters, letters)
	letters.resize(mini(letters.size(), WEEK))
	if raw.get("box") is Array:
		_read(raw.box, box)
	if raw.get("sent") is Dictionary:
		for id: Variant in raw.sent:
			if id is String and LETTERS.has(id) and raw.sent[id] is int:
				sent[id] = raw.sent[id]
	is_unread = is_same(raw.get("unread"), true) and not letters.is_empty()
	if not letters.is_empty() and raw.get("pending") is Dictionary:
		for gift: Variant in raw.pending:
			var amount: Variant = raw.pending[gift]
			if gift is String and (gift in ["coins", "compost"] or Species.find(gift)) and amount is int and amount > 0:
				pending[gift] = amount


static func _read(from: Array, into: Array[Dictionary]) -> void:
	for entry: Variant in from:
		if not (entry is Dictionary and LETTERS.has(entry.get("id")) and entry.get("day") is int and entry.get("place") is String and Place.find(entry.place) != null):
			continue
		var kept := {"id": entry.id, "day": entry.day, "place": entry.place}
		if entry.get("name") is String:
			kept["name"] = (entry.name as String).left(120)
		for key: String in ["reply", "then"]:
			if entry.get(key) is int and entry[key] >= 0 and entry[key] <= (1 if key == "reply" else 2):
				kept[key] = entry[key]
		if is_same(entry.get("keep"), true):
			kept["keep"] = true
		into.append(kept)
