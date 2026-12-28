class_name WinterEvening
extends RefCounted
## Evenings by the stone hearth: the fire, the kettle and who comes in from the snow for tea. Then the
## three pots on the sunny windowsill in winter, and Pip's seed catalog. The words are in data/fireside.json.
##
## Everything is kept in Folk. "fire" is today's fire: its hearth ("id"), "day" and "place", the hour the
## "kettle" went on, or -1, who had a cup ("cups", by player), the "guest", or "", where they are ("seat",
## or "stand" and "yaw"), whether somebody "came" at all today and whether they have told their "tale". A pot on the sill has "what", the nights it
## has "grown" and whether it is "wet". "catalog" has its "year", what is "on" the page and the "circles".

const FILE := preload("res://data/fireside.json")
const HEARTH := "stone_hearth"
const REACH := 1.95
## Hours from hanging the kettle to the whistle, about twenty seconds alone.
const BOILS := 0.4
## On a snowy winter day a neighbor sees the smoke, if the kettle is on between these hours.
const GUESTS_FROM := 14.0
const GUESTS_UNTIL := 20.5
const GUEST_LEAVES := 21.5
## Where a guest without a seat can stand, counted from the hearth, and where animals curl up.
const STANDS: Array[Vector3] = [Vector3(1.25, 0, 0.75), Vector3(-1.25, 0, 0.75), Vector3(0.95, 0, 1.45), Vector3(-0.95, 0, 1.45), Vector3(0, 0, 1.9)]
const WARM: Array[Vector3] = [Vector3(-0.42, 0, 0.95), Vector3(0.5, 0, 1.0), Vector3(0.02, 0, 1.75)]
const GUEST_ROOM := 0.32
const GUEST_CLEAR := 1.05
const SEAT_REACH := 2.9

## The windowsill is the ledge of the round window across from the bed, counted from the middle of the room.
const SILL := Vector3(3.75, 1.22, 0.0)
const POTS: Array[float] = [-0.38, 0.0, 0.38]
const SILL_REACH := 1.75
const HERBS: Array[String] = ["parsley", "chives"]
const FLOWERS: Array[String] = ["blue", "pink", "white"]
## Nights with a drink until it is ready.
const NIGHTS := {"lettuce": 4, "parsley": 6, "chives": 6, "hyacinth": 8}
## How long a hyacinth stays in flower.
const FLOWER_NIGHTS := 8

## Pip's catalog comes in the middle of winter, and the seeds with the first post of spring.
const CATALOG_DAY := 10
const ON_PAGE := 8
const CIRCLES := 3
const GIFT_SEEDS := 4

static var WORDS: Dictionary = FILE.data


static func is_winter(day: int) -> bool:
	return GardenCalendar.season_name(day) == "winter"


## Whether today's fire was lit here.
static func is_lit(folk: Folk, place: String, day: int) -> bool:
	return not folk.fire.is_empty() and folk.fire["day"] == day and folk.fire["place"] == place


## Whether this hearth burns: from dusk by itself, or as soon as somebody lights it.
static func burns(garden: Garden, place: String, id: int, day: int, hour: float) -> bool:
	if not garden.layout.pieces.has(id) or garden.layout.pieces[id]["kind"] != HEARTH:
		return false
	return SkyRig.darkness(hour) > BuildView.FIRE_LIT or (is_lit(garden.market.folk, place, day) and garden.market.folk.fire["id"] == id)


## What to do at this hearth now: "light", "kettle", "wait", "pour", or "" when there is nothing. There is
## one tea fire in a day, so a second hearth just burns at dusk.
static func step(garden: Garden, place: String, id: int, day: int, hour: float, who: int) -> String:
	if is_lit(garden.market.folk, place, day) and garden.market.folk.fire["id"] != id and garden.layout.pieces.has(garden.market.folk.fire["id"]):
		return ""
	if not burns(garden, place, id, day, hour):
		return "light"
	var fire := garden.market.folk.fire
	if not is_lit(garden.market.folk, place, day) or fire["id"] != id or fire["kettle"] < 0.0:
		return "kettle"
	if hour < fire["kettle"] + BOILS:
		return "wait"
	return "" if who in fire["cups"] else "pour"


static func act(garden: Garden, place: String, id: int, day: int, hour: float, who: int, what: String, weather: Weather, taken: Array) -> Dictionary:
	if not garden.layout.pieces.has(id) or garden.layout.pieces[id]["kind"] != HEARTH or step(garden, place, id, day, hour, who) != what or what in ["wait", ""]:
		return {}
	var folk := garden.market.folk
	if not is_lit(folk, place, day) or folk.fire["id"] != id:
		var came: bool = not folk.fire.is_empty() and folk.fire["day"] == day and folk.fire["came"]
		folk.fire = {"id": id, "day": day, "place": place, "kettle": -1.0, "cups": [], "guest": "", "came": came, "seat": Session.NO_SEAT, "stand": Vector3.ZERO, "yaw": 0.0, "tale": false}
	match what:
		"kettle":
			folk.fire["kettle"] = hour
			var guest := who_sees(folk, day, hour, weather)
			if guest != "" and not folk.fire["came"] and _find_room(garden, id, taken):
				folk.fire["guest"] = guest
				folk.fire["came"] = true
		"pour":
			folk.fire["cups"].append(who)
	return {"folk": folk.to_dictionary(), "fireside": what, "by": who}


## Who comes in from the snow when the kettle goes on now, or "". The one who has been here least.
static func who_sees(folk: Folk, day: int, hour: float, weather: Weather) -> String:
	if _is_festive(folk, day, hour) or not is_winter(day) or weather.on(day).kind != DayWeather.Kind.SNOW or hour < GUESTS_FROM or hour > GUESTS_UNTIL:
		return ""
	var known: Array = NeighborDay.HOURS.keys().filter(func(id: String) -> bool: return folk.met.has(id))
	if known.is_empty():
		return ""
	var least: int = known.map(func(id: String) -> int: return folk.tales.get(id, 0)).min()
	var next := known.filter(func(id: String) -> bool: return folk.tales.get(id, 0) == least)
	return next[absi(hash("tea on day %d" % day)) % next.size()]


## Whether everybody is out at the festival, or was tonight. The bell calls a guest away from the fire too.
static func _is_festive(folk: Folk, day: int, hour: float) -> bool:
	return not folk.evening.is_empty() and folk.evening["day"] == day and hour >= folk.evening["hour"]


## The guest who needs this hearth or chair to stay where it is, or is on the way to it, or "".
static func keeper(folk: Folk, place: String, piece: int, day: int, hour: float) -> String:
	if not is_lit(folk, place, day) or hour >= GUEST_LEAVES or _is_festive(folk, day, hour):
		return ""
	return folk.fire["guest"] if piece in [folk.fire["id"], folk.fire["seat"].x] else ""


## The guest who is in the cottage at this hour, or "".
static func guest(folk: Folk, place: String, day: int, hour: float) -> String:
	if not is_lit(folk, place, day) or folk.fire["guest"] == "" or _is_festive(folk, day, hour) or hour < folk.fire["kettle"] + BOILS or hour >= GUEST_LEAVES:
		return ""
	return folk.fire["guest"]


static func guest_sits(folk: Folk, layout: Layout) -> bool:
	var seat: Vector2i = folk.fire["seat"]
	return seat != Session.NO_SEAT and layout.pieces.has(seat.x) and seat.y < PieceKind.find(layout.pieces[seat.x]["kind"]).seats.size()


## Where the guest is, in the world.
static func guest_pose(folk: Folk, layout: Layout) -> Transform3D:
	if guest_sits(folk, layout):
		var piece: Dictionary = layout.pieces[folk.fire["seat"].x]
		return BuildView.pose_of(piece) * DecorSpots.seat_of(PieceKind.find(piece["kind"]), folk.fire["seat"].y)
	return Transform3D(Basis(Vector3.UP, folk.fire["yaw"]), MapData.ROOM + folk.fire["stand"])


## A second seat near the fire, or else a free bit of floor. The last seat is left for you.
static func _find_room(garden: Garden, id: int, taken: Array) -> bool:
	var fire := garden.market.folk.fire
	var hearth := DecorSpots.place_of(garden.layout.pieces[id])
	var seats: Array[Vector2i] = []
	for other in garden.layout.pieces:
		var piece := garden.layout.pieces[other]
		if not DecorSpots.is_free(piece) or not piece["inside"] or DecorSpots.place_of(piece).distance_to(hearth) > SEAT_REACH:
			continue
		for seat in PieceKind.find(piece["kind"]).seats.size():
			if Vector2i(other, seat) not in taken:
				seats.append(Vector2i(other, seat))
	if seats.size() > 1:
		fire["seat"] = seats[-1]
		return true
	var turn := Basis(Vector3.UP, garden.layout.pieces[id]["turn"])
	for spot in STANDS:
		var stand := hearth - MapData.ROOM + turn * spot
		if is_open(garden, stand, GUEST_ROOM):
			var toward := turn * (Vector3(0, 0, 0.5) - spot)
			fire["stand"] = Vector3(stand.x, 0.0, stand.z)
			fire["yaw"] = atan2(-toward.x, -toward.z)
			return true
	return false


## Whether there is nothing but floor or a rug here. Counted from the middle of the room.
static func is_open(garden: Garden, at: Vector3, around: float) -> bool:
	if absf(at.x) > DecorSpots.ROOM_HALF.x - around or absf(at.z) > DecorSpots.ROOM_HALF.y - around:
		return false
	var foot := DecorSpots.Foot.new(Vector2(at.x, at.z), Vector2.ONE * around * 2.0)
	if foot.overlaps(DecorSpots.Foot.new(DecorSpots.ROOM_BED.get_center(), DecorSpots.ROOM_BED.size)):
		return false
	for id in garden.layout.pieces:
		var piece := garden.layout.pieces[id]
		if DecorSpots.is_free(piece) and piece["inside"] and not PieceKind.find(piece["kind"]).is_rug and piece["stand"].y < 1.0 and foot.overlaps(DecorSpots.foot_of(piece)):
			return false
	return true


## The places in front of a fire where an animal can curl up, in the world. Not at the feet of a guest,
## who would be hard to see.
static func warm_spots(garden: Garden, id: int) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var piece := garden.layout.pieces[id]
	var visitor := guest(garden.market.folk, Place.here.id, Session.clock.day, Session.clock.hour)
	var stand := guest_pose(garden.market.folk, garden.layout).origin - MapData.ROOM if visitor != "" else Vector3.ZERO
	var feet := Vector2(stand.x, stand.z)
	for spot in WARM:
		var at: Vector3 = piece["stand"] + Basis(Vector3.UP, piece["turn"]) * spot
		if is_open(garden, at, 0.28) and (visitor == "" or Vector2(at.x, at.z).distance_to(feet) > GUEST_CLEAR):
			spots.append(MapData.ROOM + at)
	return spots


## The pages of the guest's next tale, or none once it has been told.
static func tale(folk: Folk) -> Array:
	var who: String = folk.fire["guest"]
	var tales: Array = WORDS["tales"][who]
	return tales[folk.tales.get(who, 0) % tales.size()]


## Counts a tale that was heard to the end. The evening makes you closer.
static func hear_tale(market: Market, place: String, day: int, hour: float) -> Dictionary:
	var folk := market.folk
	var who := guest(folk, place, day, hour)
	if who == "" or folk.fire["tale"]:
		return {}
	folk.fire["tale"] = true
	folk.tales[who] = folk.tales.get(who, 0) + 1
	return {"folk": folk.to_dictionary(), "tale": who}


# The windowsill.


static func sill_is_out(folk: Folk, day: int) -> bool:
	return is_winter(day) or folk.sill.any(func(pot: Dictionary) -> bool: return not pot.is_empty())


## What would go into an empty pot: greens, a herb that takes turns, and a hyacinth.
static func plant_for(folk: Folk, pot: int) -> String:
	return ["lettuce", HERBS[folk.sown % HERBS.size()], "hyacinth"][pot]


static func is_ready(pot: Dictionary) -> bool:
	return not pot.is_empty() and pot["grown"] >= NIGHTS[pot["what"]]


static func is_over(pot: Dictionary) -> bool:
	return is_ready(pot) and pot["what"] == "hyacinth" and pot["grown"] >= NIGHTS["hyacinth"] + FLOWER_NIGHTS


## The model of a pot at its stage.
static func model_of(pot: Dictionary) -> String:
	var name: String = {"lettuce": "greens"}.get(pot["what"], pot["what"])
	if is_ready(pot):
		return "sill_hyacinth_" + pot["color"] if name == "hyacinth" else "sill_%s_2" % name
	var share: float = pot["grown"] / float(NIGHTS[pot["what"]])
	var stage := int(share > 0.0) + int(share > 0.6) if name == "hyacinth" else int(share >= 0.3)
	return "sill_%s_%d" % [name, stage]


## What to do with a pot: "sow", "water", "pick", "smell", "clear", or "" until tomorrow.
static func chore(folk: Folk, pot: int, day: int) -> String:
	var one: Dictionary = folk.sill[pot]
	if one.is_empty():
		return "sow" if is_winter(day) else ""
	if is_over(one):
		return "clear"
	if is_ready(one):
		return "smell" if one["what"] == "hyacinth" else "pick"
	return "" if one["wet"] else "water"


static func tend(market: Market, pot: int, what: String, day: int) -> Dictionary:
	var folk := market.folk
	if pot < 0 or pot >= POTS.size() or what == "" or what == "smell" or chore(folk, pot, day) != what:
		return {}
	var patch := {"sill": what, "pot": pot}
	match what:
		"sow":
			folk.sill[pot] = {"what": plant_for(folk, pot), "grown": 0, "wet": true}
			if pot == 2:
				folk.sill[pot]["color"] = FLOWERS[folk.bulbs % FLOWERS.size()]
				folk.bulbs += 1
			elif pot == 1:
				folk.sown += 1
			patch["what"] = folk.sill[pot]["what"]
		"water":
			folk.sill[pot]["wet"] = true
			patch["what"] = folk.sill[pot]["what"]
		"pick":
			var species := Species.find(folk.sill[pot]["what"])
			market.put_in_basket(species, 1, 1.0)
			patch["what"] = species.id
			patch["market"] = {}
			folk.sill[pot] = {}
		"clear":
			market.compost += 1
			patch["what"] = "hyacinth"
			patch["market"] = {}
			folk.sill[pot] = {}
	if patch.has("market"):
		patch["market"] = market.to_dictionary()
	patch["folk"] = folk.to_dictionary()
	return patch


## Everything that had a drink grows overnight. A dry pot just waits.
static func pass_night(folk: Folk) -> void:
	for pot in folk.sill:
		if not pot.is_empty() and (pot["wet"] or is_ready(pot)):
			pot["grown"] += 1
			pot["wet"] = false


# The seed catalog.


## Prints this winter's page: seeds to sow in spring, the ones you have grown least first.
static func print_catalog(market: Market, day: int) -> void:
	var year := GardenCalendar.year_of(day)
	var choices := Species.all().filter(func(species: Species) -> bool:
		return market.is_unlocked(species) and "spring" in species.seasons and not species.is_pond_plant() and not species.wants_glass)
	choices.sort_custom(func(a: Species, b: Species) -> bool:
		return [market.harvested.get(a.id, 0) + market.seeds.get(a.id, 0), hash([a.id, year])] < [market.harvested.get(b.id, 0) + market.seeds.get(b.id, 0), hash([b.id, year])])
	market.folk.catalog = {"year": year, "on": choices.slice(0, ON_PAGE).map(func(species: Species) -> String: return species.id), "circles": [], "sent": false}


static func wants_catalog(folk: Folk, day: int) -> bool:
	return is_winter(day) and GardenCalendar.day_of_season(day) >= CATALOG_DAY and folk.catalog.get("year", 0) != GardenCalendar.year_of(day)


## Whether the page can still be marked. In spring the order has gone out.
static func is_open_catalog(folk: Folk, day: int) -> bool:
	return is_winter(day) and folk.catalog.get("year", 0) == GardenCalendar.year_of(day)


static func circle(folk: Folk, what: String, day: int) -> Dictionary:
	if not is_open_catalog(folk, day) or what not in folk.catalog["on"]:
		return {}
	var circles: Array = folk.catalog["circles"]
	if what in circles:
		circles.erase(what)
	elif circles.size() < CIRCLES:
		circles.append(what)
	else:
		return {}
	return {"folk": folk.to_dictionary(), "circle": what}


## The seeds that come with the first post of spring. Pip chooses for you when nothing is circled.
static func order(folk: Folk) -> Array:
	if folk.catalog.is_empty() or folk.catalog.get("sent", false):
		return []
	return folk.catalog["circles"] if not folk.catalog["circles"].is_empty() else folk.catalog["on"].slice(0, 2)


# Reading what was saved or sent.


static func read_fire(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not raw.get("id") is int or not raw.get("day") is int or not raw.get("place") is String or not raw.get("cups") is Array:
		return {}
	var who: Variant = raw.get("guest")
	return {
		"id": raw.id, "day": raw.day, "place": raw.place, "kettle": raw.kettle if raw.get("kettle") is float else -1.0,
		"cups": raw.cups.filter(func(by: Variant) -> bool: return by is int), "guest": who if who is String and Neighbor.find(who) else "",
		"came": is_same(raw.get("came"), true) or (who is String and who != ""),
		"seat": raw.seat if raw.get("seat") is Vector2i else Session.NO_SEAT, "stand": raw.stand if raw.get("stand") is Vector3 else Vector3.ZERO,
		"yaw": raw.yaw if raw.get("yaw") is float else 0.0, "tale": is_same(raw.get("tale"), true)}


static func read_sill(raw: Variant) -> Array[Dictionary]:
	var sill: Array[Dictionary] = [{}, {}, {}]
	if raw is Array and raw.size() == POTS.size():
		for i in POTS.size():
			var pot: Variant = raw[i]
			if pot is Dictionary and NIGHTS.has(pot.get("what")) and pot.get("grown") is int:
				sill[i] = {"what": pot.what, "grown": maxi(0, pot.grown), "wet": is_same(pot.get("wet"), true)}
				if pot.what == "hyacinth":
					sill[i]["color"] = pot.color if pot.get("color") in FLOWERS else FLOWERS[0]
	return sill


static func read_catalog(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not raw.get("year") is int or not raw.get("on") is Array or not raw.get("circles") is Array:
		return {}
	var on: Array = raw.on.filter(func(id: Variant) -> bool: return id is String and Species.find(id) != null)
	return {"year": raw.year, "on": on, "circles": raw.circles.filter(func(id: Variant) -> bool: return id in on).slice(0, CIRCLES), "sent": is_same(raw.get("sent"), true)}
