extends RefCounted
## What there is to do in the grounds beyond the old edge of a bigger garden: gates that open for
## coins and stay open, and small things to look at or to do each day, which differ from garden
## to garden. Nothing is lost by staying away.

const GATE_REACH := 3.2
## Where the side walls between two grounds have a gate, measured from the middle of the garden.
const SIDE_GATE := 56.0
const SEASIDE := preload("res://src/garden/grounds/seaside.gd")
## What each garden's own grounds offer. See ground_work.gd.
const WORK := {
	"alpine": preload("res://src/garden/grounds/alpine.gd"),
	"hollow": preload("res://src/garden/grounds/hollow.gd"),
	"lagoon": preload("res://src/garden/grounds/lagoon.gd"),
	"mossy": preload("res://src/garden/grounds/mossy.gd"),
	"prairie": preload("res://src/garden/grounds/prairie.gd"),
	"seaside": SEASIDE,
}


static func hour_text(hour: float) -> String:
	var whole := roundi(hour)
	return "%d %s" % [(whole + 11) % 12 + 1, "AM" if whole % 24 < 12 else "PM"]


static func key(place: Place, ground: String) -> String:
	return "%s/%s" % [place.id, ground]


static func has(place: Place) -> bool:
	return place.land.has("grounds")


static func is_open(place: Place, ground: String, market: Market) -> bool:
	return place.land["grounds"][ground]["cost"] == 0 or market.grounds.has(key(place, ground))


static func gate(place: Place, ground: String) -> Vector2:
	return Vector2.from_angle(deg_to_rad(place.land["grounds"][ground]["gate"])) * MapData.EDGE_RADIUS


## Every spot in the open grounds, without the "land/do/" in front.
static func open_spots(place: Place, market: Market) -> Array:
	return WORK[place.id].SPOTS.keys().filter(func(what: String) -> bool: return is_open(place, WORK[place.id].SPOTS[what][0], market))


## Everything there is to do, as [action, spot, how near to stand].
static func choices(place: Place, day: int, hour: float, market: Market) -> Array:
	var found := []
	if not has(place):
		return found
	for ground: String in place.land["grounds"]:
		if not is_open(place, ground, market):
			found.append(["land/open/" + ground, gate(place, ground), GATE_REACH])
	for what: String in open_spots(place, market):
		if WORK[place.id].is_offered(what, day, hour, market):
			var spot: Array = WORK[place.id].SPOTS[what]
			found.append(["land/do/" + what, spot[1], spot[2]])
	return found


## The action and the spot of the nearest thing to do, or an empty array.
static func nearby(place: Place, day: int, hour: float, market: Market, feet: Vector2) -> Array:
	var best := []
	for choice: Array in choices(place, day, hour, market):
		var gap := feet.distance_to(choice[1])
		if gap <= choice[2] and (best.is_empty() or gap < feet.distance_to(best[1])):
			best = choice
	return best


static func prompt(place: Place, action: String, day: int, hour: float, market: Market) -> String:
	if action.begins_with("land/open/"):
		var ground: Dictionary = place.land["grounds"][action.get_slice("/", 2)]
		return "Open %s   ·   %s coins" % [ground["name"], thousands(ground["cost"])]
	return WORK[place.id].prompt(action.trim_prefix("land/do/"), day, hour, market)


## What to say near a spot where there is nothing to do right now, such as a pool under the
## tide, or "".
static func hint(place: Place, day: int, hour: float, market: Market, feet: Vector2) -> String:
	if not has(place):
		return ""
	var nearest := ""
	var gap := INF
	for what: String in open_spots(place, market):
		var spot: Array = WORK[place.id].SPOTS[what]
		var far := feet.distance_to(spot[1])
		if far < minf(spot[2], gap) and not WORK[place.id].is_offered(what, day, hour, market):
			nearest = what
			gap = far
	if nearest != "":
		return WORK[place.id].hint(nearest, day, hour, market)
	for side: Array in place.land["sides"]:
		if side[3] and feet.distance_to(Vector2.from_angle(deg_to_rad(side[0])) * SIDE_GATE) < GATE_REACH:
			for ground: String in [side[1], side[2]]:
				if not is_open(place, ground, market):
					return "This opens with the gate to %s." % place.land["grounds"][ground]["name"]
	return ""


## The price of what is still closed, for the Places page. "" for a garden without gates.
static func summary(place: Place, market: Market) -> String:
	if not has(place):
		return ""
	var open := PackedStringArray()
	var closed := PackedStringArray()
	for ground: String in place.land["grounds"]:
		var about: Dictionary = place.land["grounds"][ground]
		var title: String = about["name"].trim_prefix("the ")
		if is_open(place, ground, market):
			open.append(title)
		else:
			closed.append("%s, %s coins" % [title, thousands(about["cost"])])
	return "Open: %s." % ", ".join(open) + ("" if closed.is_empty() else "  Behind gates: %s." % "; ".join(closed))


static func thousands(coins: int) -> String:
	return "%d,%03d" % [coins / 1000, coins % 1000] if coins >= 1000 else str(coins)


## Checks a request and returns what changed, or an empty dictionary.
static func act(action: String, place: Place, day: int, hour: float, market: Market, feet: Vector2, may_spend: bool) -> Dictionary:
	for choice: Array in choices(place, day, hour, market):
		if choice[0] == action and feet.distance_to(choice[1]) <= choice[2] + 0.4:
			if action.begins_with("land/open/"):
				return _open(place, action.get_slice("/", 2), hour, market) if may_spend else {}
			return WORK[place.id].act(action.trim_prefix("land/do/"), day, hour, market)
	return {}


static func _open(place: Place, ground: String, hour: float, market: Market) -> Dictionary:
	var about: Dictionary = place.land["grounds"][ground]
	if market.coins < about["cost"]:
		return {}
	market.coins -= about["cost"]
	market.grounds[key(place, ground)] = true
	WORK[place.id].prepare(ground, market)
	return {"market": market.to_dictionary(), "find": "ground", "ground": ground,
		"discovery": "%s %s open!\n%s" % [about["name"].replace("the ", "The "), "are" if about["name"].ends_with("s") else "is", WORK[place.id].opened(ground, hour, market)]}


## The morning news from the grounds, or "".
static func news(place: Place, market: Market, day: int, weather: Weather) -> String:
	if not has(place):
		return ""
	var open: Array = place.land["grounds"].keys().filter(func(ground: String) -> bool: return is_open(place, ground, market))
	return "\n".join(WORK[place.id].news(open, day, market, weather))


## Pieces of driftwood that the sea left this morning.
static func drift(place: Place, weather: Weather, day: int) -> int:
	return SEASIDE.drift(weather, day) if place.id == SEASIDE.GARDEN else 0


## Marks from another computer or a saved game, without the ones that do not add up.
static func known_grounds(raw: Dictionary) -> Dictionary:
	var found := {}
	for place in Place.all():
		if has(place):
			for ground: String in place.land["grounds"]:
				if is_same(raw.get(key(place, ground)), true):
					found[key(place, ground)] = true
	return found


static func known_jobs(raw: Dictionary) -> Dictionary:
	var found := {}
	for garden: String in WORK:
		for what: String in WORK[garden].SPOTS.keys() + WORK[garden].RECORDS:
			var mark: Variant = raw.get("%s/%s" % [garden, what])
			if mark is int:
				found["%s/%s" % [garden, what]] = mark
	return found
