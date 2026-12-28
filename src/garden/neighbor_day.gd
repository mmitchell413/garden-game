class_name NeighborDay
extends RefCounted
## Where each neighbor is through the day: at their stall, on the way, at home, by your garden gate,
## out together on a festival evening or by your fire on a snowy one.
##
## It all follows from the clock and the evening that everyone shares, so co-op needs no messages for it. The ways
## they walk are in data/walks.json, which tools/walks makes from the finished land.

enum At { STALL, ROAD, HOME, GARDEN, FEAST, TEA }

const WALKS := preload("res://data/walks.json")
## When a neighbor is at the stall, from and until.
const HOURS := {"bramble": [7.0, 19.2], "pip": [7.4, 18.6], "burdock": [7.2, 19.0], "wren": [7.6, 19.5]}
## Steps in a second.
const PACE := 1.7
## You know each other a little before anybody drops by.
const FIRST_VISIT := 8
const VISIT_EVERY := 3
const VISIT_LEAVES := 13.5
const VISIT_ENDS := 16.5
const VISIT_SKIES: Array[DayWeather.Kind] = [DayWeather.Kind.SUN, DayWeather.Kind.CLOUD, DayWeather.Kind.FOG, DayWeather.Kind.WIND]
## From here on they rest on the bench at home, and leave the other half for you.
const EVENING := 21.0
## Where they are busy at home, counted from the middle of the floor, and the way they face.
const AT_HOME := {
	"bramble": [Vector3(-0.91, 0.5, -0.96), -0.75],
	"pip": [Vector3(1.02, 0.0, -1.28), 0.0],
	"burdock": [Vector3(1.0, 0.0, -1.3), 0.0],
	"wren": [Vector3(-1.5, 0.0, -0.86), 1.35],
}
## Seats for a guest and the host, the same way. Session numbers them below zero.
const SEATS := {
	"bramble": [[Vector3(0.91, 0.5, -0.96), 0.75], [Vector3(2.86, 0.54, 2.4), 0.0], [Vector3(2.02, 0.54, 2.4), 0.0]],
	"pip": [[Vector3(-2.02, 0.54, 2.4), 0.0], [Vector3(-2.86, 0.54, 2.4), 0.0]],
	"burdock": [[Vector3(-2.02, 0.54, 2.4), 0.0], [Vector3(-2.86, 0.54, 2.4), 0.0]],
	"wren": [[Vector3(2.02, 0.54, 2.4), 0.0], [Vector3(2.86, 0.54, 2.4), 0.0]],
}
const ROOM_HALF := Vector2(4.0, 3.2)

static var _ways: Dictionary[String, PackedVector2Array] = {}


## Where a neighbor is now. "at" is one of At, "spot" is on the ground and "ahead" is the way they
## face. On the road, "goal" says where to: a stall, home or the garden.
static func of(id: String, place: Place, day: int, hour: float, gardens: int, weather: Weather) -> Dictionary:
	var home := way(place, id, "home")
	var folk := Session.garden.market.folk
	if WinterEvening.guest(folk, place.id, day, hour) == id:
		var pose := WinterEvening.guest_pose(folk, Session.garden.layout)
		return {"at": At.TEA, "spot": Vector2(pose.origin.x, pose.origin.z), "ahead": Vector2(-pose.basis.z.x, -pose.basis.z.z), "goal": At.TEA}
	if FestivalEvening.is_on(folk, place, day) and hour >= folk.evening["hour"]:
		home = way(place, id, FestivalEvening.about(day)["at"])
		if hour < FestivalEvening.ENDS:
			var middle := place.map().pond if FestivalEvening.about(day)["at"] == "pond" else FestivalEvening.middle(place.map(), day)
			return {"at": At.FEAST, "spot": home[0], "ahead": home[0].direction_to(middle), "goal": At.FEAST}
		var stroll := _hours(home, gardens)
		if hour < FestivalEvening.ENDS + stroll:
			return _along(home, (hour - FestivalEvening.ENDS) / stroll, false, At.HOME)
		return {"at": At.HOME, "spot": home[-1], "ahead": Vector2.UP, "goal": At.HOME}
	var walk := _hours(home, gardens)
	var opens: float = HOURS[id][0]
	var closes: float = HOURS[id][1]
	if hour < opens - walk or hour >= closes + walk:
		return {"at": At.HOME, "spot": home[-1], "ahead": Vector2.UP, "goal": At.HOME}
	if hour < opens:
		return _along(home, (opens - hour) / walk, true, At.STALL)
	if hour >= closes:
		return _along(home, (hour - closes) / walk, false, At.HOME)
	if visitor(day, weather) == id and hour >= VISIT_LEAVES and hour < VISIT_ENDS:
		var gate := way(place, id, "gate")
		var stroll := _hours(gate, gardens)
		if hour < VISIT_LEAVES + stroll:
			return _along(gate, (hour - VISIT_LEAVES) / stroll, false, At.GARDEN)
		if hour >= VISIT_ENDS - stroll:
			return _along(gate, (VISIT_ENDS - hour) / stroll, true, At.STALL)
		return {"at": At.GARDEN, "spot": gate[-1], "ahead": gate[-1].direction_to(Vector2.ZERO), "goal": At.GARDEN}
	return {"at": At.STALL, "spot": home[0], "ahead": home[0].direction_to(place.map().market), "goal": At.STALL}


static func now(id: String) -> Dictionary:
	return of(id, Place.here, Session.clock.day, Session.clock.hour, Session.garden.market.gardens.size(), Session.weather)


## Who drops by the garden today, or "".
static func visitor(day: int, weather: Weather) -> String:
	if day < FIRST_VISIT or weather.on(day).kind not in VISIT_SKIES:
		return ""
	var luck := absi(hash("a visit on day %d" % day))
	return HOURS.keys()[(luck / VISIT_EVERY) % HOURS.size()] if luck % VISIT_EVERY == 0 else ""


## Whether a neighbor minds the stall, or the honesty box does.
static func is_at_stall(id: String) -> bool:
	return now(id)["at"] == At.STALL


## The neighbor close enough to talk to in person, or "". Rooms lie deep below the ground.
static func near(at: Vector3) -> String:
	var resident := MapData.resident_at(at.y)
	if resident != "":
		var spot := MapData.room_origin(resident) + home_pose(resident).origin
		return resident if now(resident)["at"] == At.HOME and Vector2(at.x - spot.x, at.z - spot.z).length() < MapData.TALK_DISTANCE else ""
	if at.y < -20.0:
		var guest := WinterEvening.guest(Session.garden.market.folk, Place.here.id, Session.clock.day, Session.clock.hour)
		return guest if guest != "" and Vector2(at.x, at.z).distance_to(now(guest)["spot"]) < MapData.TALK_DISTANCE else ""
	var feet := Vector2(at.x, at.z)
	var found := ""
	var nearest := MapData.TALK_DISTANCE
	for id: String in HOURS:
		var where := now(id)
		if where["at"] in [At.HOME, At.TEA]:
			continue
		var gap := feet.distance_to(Place.here.map().stalls[id] if where["at"] == At.STALL else where["spot"])
		if gap < nearest:
			nearest = gap
			found = id
	return found


## Whether the host lets somebody at this place deal with a neighbor. The stall always will do, as
## a guest's clock can run a moment behind.
static func can_meet(id: String, feet: Vector2, map: MapData) -> bool:
	if map.neighbor_near(feet) == id:
		return true
	var where := now(id)
	if where["at"] in [At.HOME, At.TEA]:
		var room := (feet - Vector2(MapData.ROOM.x, MapData.ROOM.z)).abs()
		return room.x < ROOM_HALF.x and room.y < ROOM_HALF.y
	return feet.distance_to(where["spot"]) < MapData.TALK_DISTANCE + 1.5


## Where a neighbor is in the room at home. "is_sitting" is for home_sits.
static func home_pose(id: String) -> Transform3D:
	var spot: Array = AT_HOME[id]
	if rests(id):
		spot = SEATS[id][-1]
	return Transform3D(Basis(Vector3.UP, spot[1]), spot[0])


static func home_sits(id: String) -> bool:
	return id == "bramble" or rests(id)


## Bramble keeps to the kitchen table, where the soup is.
static func rests(id: String) -> bool:
	return id != "bramble" and Session.clock.hour >= EVENING and not Session.seated.values().has(seat_place(id, SEATS[id].size() - 1))


## How Session names a seat at a neighbor's.
static func seat_place(id: String, seat: int) -> Vector2i:
	return Vector2i(-1 - HOURS.keys().find(id), seat)


static func has_seat(place: Vector2i) -> bool:
	return place.x < 0 and -1 - place.x < HOURS.size() and place.y >= 0 and place.y < SEATS[HOURS.keys()[-1 - place.x]].size()


static func seat_pose(place: Vector2i) -> Transform3D:
	var id: String = HOURS.keys()[-1 - place.x]
	var seat: Array = SEATS[id][place.y]
	return Transform3D(Basis(Vector3.UP, seat[1]), MapData.room_origin(id) + seat[0])


## From behind the counter to the porch ("home") or to just inside the garden ("gate"), or home from a
## festival evening on the "green" or by the "pond".
static func way(place: Place, id: String, to: String) -> PackedVector2Array:
	var key := "%s/%s/%s" % [place.id, id, to]
	if not _ways.has(key):
		var numbers: Array = WALKS.data[place.id][id][to]
		var line := PackedVector2Array()
		for i in range(0, numbers.size(), 2):
			line.append(Vector2(numbers[i], numbers[i + 1]))
		_ways[key] = line
	return _ways[key]


static func length(line: PackedVector2Array) -> float:
	var sum := 0.0
	for i in line.size() - 1:
		sum += line[i].distance_to(line[i + 1])
	return sum


static func _hours(line: PackedVector2Array, gardens: int) -> float:
	return DayClock.hours_in(length(line) / PACE, gardens)


static func _along(line: PackedVector2Array, share: float, is_back: bool, goal: At) -> Dictionary:
	var gone := share * length(line)
	var spot := _point(line, gone)
	var next := _point(line, gone + (-0.5 if is_back else 0.5))
	var ahead := spot.direction_to(next) if spot.distance_to(next) > 0.01 else spot.direction_to(line[0] if is_back else line[-1])
	return {"at": At.ROAD, "spot": spot, "ahead": ahead, "goal": goal}


static func _point(line: PackedVector2Array, gone: float) -> Vector2:
	var left := maxf(gone, 0.0)
	for i in line.size() - 1:
		var step := line[i].distance_to(line[i + 1])
		if left <= step:
			return line[i].move_toward(line[i + 1], left)
		left -= step
	return line[-1]
