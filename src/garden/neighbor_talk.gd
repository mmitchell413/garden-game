class_name NeighborTalk
extends RefCounted
## Picks what a neighbor says. An empty line in the words starts a new page. The lines are in data/talk, each with what has to be true for it: the
## season, the sky, the hour, the place, what was picked, who came along, how well you know each other.
##
##   season, sky     any of these ("sky" as in DayWeather.Kind, in small letters)
##   at              any of stall, road, home, garden
##   from, to        hours of the day
##   bond            friendship from 0 up, see Market.friendship
##   festival        soon, now or after
##   picked, medal   lately; "crop" in curly brackets in the line is what it was
##   grows, bare     in the garden you stand in; "plant" in curly brackets is what grows
##   pal, hat        a companion who has moved in, the number of the hat you wear
##   flag            the message on the flag by the bell
##   letter          a letter that has come in the last month
##   snow, frost     lying now, or coming tonight
##   days            days since the first
##   replies         what you can say back, each with the answer to it
##   nod             a word in passing, for when you come by again and again on one day

const LINES := {
	"bramble": preload("res://data/talk/bramble.json"),
	"pip": preload("res://data/talk/pip.json"),
	"burdock": preload("res://data/talk/burdock.json"),
	"wren": preload("res://data/talk/wren.json"),
}
## Nights that a crop or a medal stays worth talking about.
const LATELY := 3
const FESTIVAL_NEAR := 3
## Lines with at least this weight are about the moment, not only about the season.
const ABOUT_NOW := 5.0
const NEEDS: Array[String] = ["say", "replies"]
## Whole lines in a day before a word in passing will do, and how many have to be left for other days.
const CHATS := 3
const KEPT := 6


## What is true for this neighbor now, for the player on this computer.
static func here_and_now(who: String) -> Dictionary:
	var garden := Session.garden
	var market := garden.market
	var folk := market.folk
	var day := Session.clock.day
	var date := GardenCalendar.day_of_season(day)
	var today := Session.today()
	var look: Dictionary = Session.roster.get(Session.own_id(), {})
	var facts := {
		"day": day, "night": market.nights, "hour": Session.clock.hour, "bond": market.friendship(who),
		"season": GardenCalendar.season_name(day), "sky": (DayWeather.Kind.keys()[today.kind] as String).to_lower(),
		"at": (NeighborDay.At.keys()[NeighborDay.now(who)["at"]] as String).to_lower(),
		"snow": Session.snow_depth() > 0.2, "frost": today.has_frost(),
		# They remark on its color too, so only on a hat that still has its own.
		"hat": look.get("hat", -1) if look.get("hat_dye", Garment.OWN) == Garment.OWN else -1,
		"pals": market.COMPANIONS.keys().filter(func(id: String) -> bool: return market.has_companion(id)),
		"crop": "", "medal": "", "plant": "", "bare": garden.plants.is_empty(), "festival": "", "flag": folk.flag,
		"letters": market.post.sent.keys().filter(func(id: String) -> bool: return market.nights - market.post.sent[id] <= 28),
		"memories": market.project.memories(who) if market.project else [],
	}
	if date >= GardenCalendar.FESTIVAL_START - FESTIVAL_NEAR and date <= GardenCalendar.FESTIVAL_END + FESTIVAL_NEAR:
		facts["festival"] = "now" if GardenCalendar.festival_open(day) else "soon" if date < GardenCalendar.FESTIVAL_START else "after"
	if folk.picked and market.nights - folk.picked_on <= LATELY:
		facts["crop"] = Species.find(folk.picked).title
	if folk.medal and market.nights - folk.medal_on <= LATELY:
		facts["medal"] = Species.find(folk.medal).title
	var grown := garden.plants.keys()
	if not grown.is_empty():
		facts["plant"] = garden.species_of(grown[(day * 7) % grown.size()]).title
	return facts


static func fits(line: Dictionary, facts: Dictionary) -> bool:
	for need: String in ["season", "sky", "at"]:
		if line.has(need) and facts[need] not in line[need]:
			return false
	for need: String in ["snow", "frost", "bare"]:
		if line.has(need) and line[need] != facts[need]:
			return false
	return (facts["hour"] >= line.get("from", 0.0) and facts["hour"] < line.get("to", 25.0) and facts["bond"] >= line.get("bond", 0)
		and facts["day"] >= line.get("days", 0) and (not line.has("days") or facts["day"] < line["days"] + 7)
		and (not line.has("festival") or facts["festival"] == line["festival"])
		and (not line.has("pal") or line["pal"] in facts["pals"]) and (not line.has("hat") or facts["hat"] == int(line["hat"]))
		and (not line.has("flag") or facts["flag"] == line["flag"])
		and (not line.has("letter") or line["letter"] in facts["letters"])
		and (not line.has("picked") or facts["crop"] != "") and (not line.has("medal") or facts["medal"] != "")
		and (not line.has("grows") or facts["plant"] != ""))


## How much a line is about this very moment. The rarer it can be said, the sooner it is.
static func weight(line: Dictionary) -> float:
	var sum := 1.0
	for need: String in line:
		if need not in NEEDS:
			sum += {"days": 40.0, "medal": 14.0, "flag": 14.0, "letter": 12.0, "snow": 6.0, "festival": 7.0, "sky": 5.0, "frost": 5.0, "at": 4.0, "grows": 8.0, "bare": 6.0,
				"picked": 6.0, "pal": 2.0, "bond": 3.0}.get(need, 1.5)
	return sum


static func key_of(who: String, line: Dictionary) -> int:
	return hash(who + line["say"])


## The line for now: one that has not been said for two weeks, more likely one that suits the moment.
## After a few in one day, only something about the moment brings a new one. Then it is a word in
## passing. With "brief" in the facts it is a short one, as they have something to ask after it.
static func pick(who: String, facts: Dictionary, folk: Folk) -> Dictionary:
	var fresh: Array[Dictionary] = []
	var oldest := {}
	var nods: Array[Dictionary] = []
	var is_again: bool = folk.last_chat(who) == facts["night"]
	var chats := folk.chats_today(who, facts["night"])
	var lines: Array = LINES[who].data
	if not facts["memories"].is_empty():
		lines = lines + facts["memories"].map(func(memory: String) -> Dictionary: return {"say": memory})
	for line: Dictionary in lines:
		if not fits(line, facts):
			continue
		if line.has("nod"):
			nods.append(line)
			continue
		if facts.get("brief", false) and (line.has("replies") or line["say"].contains("\n\n")):
			continue
		var key := key_of(who, line)
		if folk.is_fresh(key, facts["night"]):
			fresh.append(line)
		elif oldest.is_empty() or folk.heard[key] < folk.heard[key_of(who, oldest)]:
			oldest = line
	var general := fresh.filter(func(line: Dictionary) -> bool: return weight(line) < ABOUT_NOW).size()
	if is_again and (chats >= CHATS or general <= KEPT):
		fresh = fresh.filter(func(line: Dictionary) -> bool: return weight(line) >= ABOUT_NOW)
	if fresh.is_empty():
		return nods[chats % nods.size()] if is_again else oldest
	var total := 0.0
	for line in fresh:
		total += weight(line)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([who, facts["day"], folk.heard.size(), facts["at"]])
	var left := dice.randf() * total
	for line in fresh:
		left -= weight(line)
		if left <= 0.0:
			return line
	return fresh[-1]


static func words(text: String, facts: Dictionary, line: Dictionary) -> String:
	return text.format({"crop": facts["medal"] if line.has("medal") else facts["crop"], "plant": facts["plant"]})
