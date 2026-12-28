class_name Folk
extends RefCounted
## What the neighborhood remembers: what was said and when, and what happened in the garden lately.
## Shared by the whole group and carried between gardens with the market.

## Nights before a neighbor may say the same thing again.
const REST := 14

## Line key -> the night it was last said. See neighbor_talk.gd.
var heard: Dictionary[int, int] = {}
## Neighbor id -> true once somebody has said hello.
var met: Dictionary[String, bool] = {}
## Neighbor id -> the night of the last chat, and how many there have been since the morning.
var chats: Dictionary[String, Vector2i] = {}
## The last crop that was picked, the night count then, and the night of the last medal and what for.
var picked := ""
var picked_on := -99
var medal := ""
var medal_on := -99
## Wren's wind wheels: whether she has told you about the messages, the flag that is up and the first
## one ever, and the last one whose answer she passed on. See wind_signal.gd.
var signal_asked := false
var flag := ""
var first_flag := ""
var flag_told := ""
## The latest festival evening, how many there have been in each season, and the last thing somebody
## brought from the basket. See festival_evening.gd.
var evening: Dictionary = {}
var evenings: Dictionary[String, int] = {}
var brought := ""
## The fire in the hearth, how many tales each neighbor has told beside it, the pots on the windowsill,
## how many herbs and bulbs there have been, and Pip's seed catalog. See winter_evening.gd.
var fire: Dictionary = {}
var tales: Dictionary[String, int] = {}
var sill: Array[Dictionary] = [{}, {}, {}]
var sown := 0
var bulbs := 0
var catalog: Dictionary = {}


func note(who: String, key: int, night: int) -> void:
	met[who] = true
	chats[who] = Vector2i(night, chats_today(who, night) + 1)
	if key:
		heard[key] = night
	for old: int in heard.keys():
		if night - heard[old] > REST:
			heard.erase(old)


func last_chat(who: String) -> int:
	return chats[who].x if chats.has(who) else -99


func chats_today(who: String, night: int) -> int:
	return chats[who].y if last_chat(who) == night else 0


func is_fresh(key: int, night: int) -> bool:
	return not heard.has(key) or night - heard[key] > REST


func to_dictionary() -> Dictionary:
	return {"heard": heard.duplicate(), "met": met.duplicate(), "chats": chats.duplicate(), "picked": picked, "picked_on": picked_on, "medal": medal, "medal_on": medal_on,
		"signal_asked": signal_asked, "flag": flag, "first_flag": first_flag, "flag_told": flag_told,
		"evening": evening.duplicate(true), "evenings": evenings.duplicate(), "brought": brought,
		"fire": fire.duplicate(true), "tales": tales.duplicate(), "sill": sill.duplicate(true), "sown": sown, "bulbs": bulbs, "catalog": catalog.duplicate(true)}


func restore(raw: Variant) -> void:
	if not raw is Dictionary:
		return
	heard.clear()
	met.clear()
	if raw.get("heard") is Dictionary:
		for key: Variant in raw["heard"]:
			if key is int and raw["heard"][key] is int:
				heard[key] = raw["heard"][key]
	if raw.get("met") is Dictionary:
		for who: Variant in raw["met"]:
			if who is String and Neighbor.find(who) and is_same(raw["met"][who], true):
				met[who] = true
	chats.clear()
	if raw.get("chats") is Dictionary:
		for who: Variant in raw["chats"]:
			if who is String and Neighbor.find(who) and raw["chats"][who] is Vector2i:
				chats[who] = raw["chats"][who]
	signal_asked = is_same(raw.get("signal_asked"), true)
	for key: String in ["flag", "first_flag", "flag_told"]:
		set(key, raw[key] if raw.get(key) is String and WindSignal.MESSAGES.has(raw[key]) else "")
	evening = FestivalEvening.read(raw.get("evening"))
	evenings.clear()
	if raw.get("evenings") is Dictionary:
		for season: Variant in raw["evenings"]:
			if FestivalEvening.ALL.has(season) and raw["evenings"][season] is int:
				evenings[season] = maxi(0, raw["evenings"][season])
	brought = raw["brought"] if raw.get("brought") is String and Species.find(raw["brought"]) else ""
	fire = WinterEvening.read_fire(raw.get("fire"))
	sill = WinterEvening.read_sill(raw.get("sill"))
	catalog = WinterEvening.read_catalog(raw.get("catalog"))
	sown = maxi(0, raw["sown"]) if raw.get("sown") is int else 0
	bulbs = maxi(0, raw["bulbs"]) if raw.get("bulbs") is int else 0
	tales.clear()
	if raw.get("tales") is Dictionary:
		for who: Variant in raw["tales"]:
			if who is String and Neighbor.find(who) and raw["tales"][who] is int:
				tales[who] = maxi(0, raw["tales"][who])
	for key: String in ["picked", "medal"]:
		if raw.get(key) is String and Species.find(raw[key]):
			set(key, raw[key])
			set(key + "_on", raw[key + "_on"] if raw.get(key + "_on") is int else -99)
