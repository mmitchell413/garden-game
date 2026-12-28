class_name Roamer
extends Wildlife.Guest
## One wandering animal and its whole day, planned in the morning: every walk, flight and rest
## from when it comes until it leaves. Where it is follows from the clock alone, so a friend who
## joins late sees it in the same place, and the host can look up where it was when a picture
## was taken.

enum Go { REST, WALK, FLY, HOP, CLIMB }

## One stretch of the day, in seconds since the morning.
class Leg:
	var go := Go.REST
	var from := 0.0
	var to := 0.0
	var line := PackedVector3Array()
	## How far along the line each point is.
	var marks := PackedFloat32Array()
	## Away from the bark, for each point of a climb.
	var outs := PackedVector3Array()
	var act := FaunaModel.STILL
	## Which way it faces when it starts, and while it rests.
	var before := Basis.IDENTITY
	var face := Basis.IDENTITY
	var size := Vector2.ONE
	var glides := false
	## Whether it goes backward, with a ball that it has rolled so far already.
	var is_backing := false
	var rolled := 0.0
	## A crab goes to its left with -1 and to its right with 1.
	var sidestep := 0.0
	## Falls with its wings drawn in, and does not brake.
	var dives := false
	## Whether it has something in its mouth, see "hauls" in fauna_model.gd.
	var carries := false

	func length() -> float:
		return marks[-1] if not marks.is_empty() else 0.0


const TURN_TIME := 0.7
## Anyone this close to the ground steps up onto the stones of a path.
const STEP_REACH := 0.35
## Birds come from beyond the trees.
const FAR := 52.0
## Whoever lives beside a stream keeps this near to the water.
const DAMP := 1.6
## How high up a trunk a flying squirrel jumps off.
const GLIDE_TOP := 4.4
const SKY := 15.0
const ENTER := 0.9
## A rock pool: how far around its middle there is room, how high the sand lies, and the water.
const POOL := {"wide": 0.78, "floor": 0.07, "water": 0.42}
## Rings on the water for this long after a splash, and how many there can be at once.
const SPLASH := 1.8
## A perch counts as free when nobody else comes for this many seconds.
const LONG_STAY := 50.0
## How far from the end of its tracks an animal goes.
const TRAIL := 7.0
const RINGS := 5

var id := ""
var kind := {}
## Which one of several of its kind.
var number := 0
var model: FaunaModel
var legs: Array[Leg] = []
## Whether it is in the garden at the moment, and not in its den or beyond the trees.
var is_here := false
var _haunts: Haunts
var _homes: Array[String] = []
var _rng := RandomNumberGenerator.new()
var _now := 0.0
var _at := Vector3.ZERO
var _facing := Basis.IDENTITY
var _end := 0.0
var _grid: AStarGrid2D
var _ground := ""
var _seconds := 50.0
var _last := 0
var _den: Node3D
var _shown: VisibleOnScreenNotifier3D
## Loose soil over a tunnel, and the second at which each heap of it rises.
var _ridge: Array[Node3D] = []
var _raised := PackedFloat32Array()
## Where it hits the water, as [second, place, size].
var _splashes: Array = []
var _booking: Array = []
var _rings: Array[MeshInstance3D] = []
## The rock pool that it is in for this stretch of the day.
var _pool := 0


func title() -> String:
	return kind["name"]


func recorded() -> bool:
	return Session.garden.market.finds.has(id)


func is_due() -> bool:
	return Session.garden.market.met_on.get(id, -1) != Session.garden.market.nights


func reach() -> float:
	return Fauna.photo_range(id)


## Trunks and posts are wider to bump into than they look, most of all where bark is climbed.
func slack() -> float:
	return 1.1 if model.is_climbing else 0.5


func center() -> Vector3:
	return body.global_position + body.global_basis.y.normalized() * height * 0.5


func center_at(hour: float) -> Vector3:
	var spot := _pose_at((hour - DayClock.DAY_START_HOUR) * _seconds)
	return Vector3.INF if spot.is_empty() else spot["at"] + (spot["basis"] as Basis).y * height * 0.5


# --- Planning -------------------------------------------------------------------------------------

func plan(animal: String, which: int, haunts: Haunts, homes: Array[String], day: int, seconds_per_hour: float, parent: Node3D) -> void:
	id = animal
	number = which
	kind = Fauna.KINDS[id]
	bird = kind["group"] == Fauna.BIRD
	height = kind["tall"]
	_haunts = haunts
	_homes = homes
	_seconds = seconds_per_hour
	model = FaunaModel.of(id)
	model.mood = number * 2.1 + day * 0.7
	body = model
	parent.add_child(model)
	body.hide()
	_shown = VisibleOnScreenNotifier3D.new()
	_shown.aabb = AABB(Vector3(-1, -0.5, -1) * height * 1.6, Vector3(2, 2, 2) * height * 1.6)
	model.add_child(_shown)
	var spans := _spans()
	for i in spans.size():
		# Those who walk in one line share one walk.
		_rng.seed = hash("%s %d %d %s %d" % [id, 0 if kind["way"] == "file" else number, day, haunts.place_id, i])
		var span: Array = spans[i]
		_pool = span[2] if span.size() > 2 else 0
		_now = (span[0] - DayClock.DAY_START_HOUR) * _seconds
		_end = (span[1] - DayClock.DAY_START_HOUR) * _seconds
		# They do not all come and go on the hour.
		if span[0] > DayClock.DAY_START_HOUR:
			_now += _rng.randf() * minf((_end - _now) * 0.12, 30.0)
		if span[1] < DayClock.DAY_END_HOUR:
			_end -= _rng.randf() * minf((_end - _now) * 0.12, 30.0)
		var first := legs.size()
		call("_plan_" + kind["way"])
		_book()
		_fit(first)


## The hours between which it is about. Rock pools go by the tide.
func _spans() -> Array:
	if _is_called():
		return [Fauna.CALLED]
	return kind["hours"] if kind["way"] != "pool" else Market.GROUNDS.SEASIDE.pool_hours(id, Session.garden.market.nights)


## Whether tracks in the snow lead to it today. Then it stays near the end of them all day.
func _is_called() -> bool:
	return Fauna.is_called(id, _haunts.place_id, Session.clock.day, Session.garden.market)


## A place to be in one of its haunts.
func _open_ground(haunt: String, rng: RandomNumberGenerator) -> Vector2:
	if _is_called():
		var end: Vector2 = Market.GROUNDS.WORK["alpine"].trail_end()
		for i in 60:
			var spot := end + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.0, TRAIL)
			if _haunts.fits(spot, haunt):
				return spot
	return _haunts.open_ground(haunt, rng)


## Cuts off what runs past the end of the last stretch.
func _fit(first: int) -> void:
	while legs.size() > first and legs[-1].from > _end + 90.0:
		legs.pop_back()


func _is_time_left() -> bool:
	return _now < _end and legs.size() < 900


func _pick(list: Array) -> Variant:
	return list[_rng.randi() % list.size()]


func _rest_time() -> float:
	return float(kind.get("rest", 10.0)) * _rng.randf_range(0.6, 1.5)


func _act() -> StringName:
	return _pick(kind.get("acts", [&"look", &"look", &"preen"]))


func _leg(go: Go, seconds: float) -> Leg:
	var leg := Leg.new()
	leg.go = go
	leg.from = _now
	leg.to = _now + seconds
	leg.before = _facing
	leg.face = _facing
	_now = leg.to
	legs.append(leg)
	return leg


static func _measure(leg: Leg) -> void:
	leg.marks.clear()
	var along := 0.0
	for i in leg.line.size():
		if i:
			along += leg.line[i].distance_to(leg.line[i - 1])
		leg.marks.append(along)


static func _toward(way: Vector3, up := Vector3.UP) -> Basis:
	var ahead := way - up * way.dot(up)
	return Basis.looking_at(ahead, up) if ahead.length() > 0.001 else Basis.IDENTITY


## Stays where it is and does something for a while.
func _stay(seconds: float, act: StringName, face := Basis()) -> Leg:
	if bird:
		# It makes room before the next one lands.
		seconds = clampf(_haunts.free_for(_at, _now) - 1.0, minf(seconds, 0.4), seconds)
		if _booking.is_empty() or _booking[0] != _at or _booking[2] < _now - 0.1:
			_book()
			_booking = [_at, _now, _now]
		_booking[2] = _now + seconds
	var leg := _leg(Go.REST, seconds)
	leg.line = PackedVector3Array([_at])
	leg.act = act
	if face != Basis():
		leg.face = face
		_facing = face
	return leg


## Tells the others when it sat where. Its own stays do not count while it is still there.
func _book() -> void:
	if not _booking.is_empty():
		_haunts.book(_booking[0], _booking[1], _booking[2])
	_booking = []


func _is_free(perch: Vector3) -> bool:
	return not bird or _haunts.free_for(perch, _now) > LONG_STAY


func _follow(line: PackedVector3Array, pace: float, go := Go.WALK) -> Leg:
	var far := 0.0
	for i in line.size() - 1:
		far += line[i].distance_to(line[i + 1])
	var leg := _leg(go, maxf(far / pace, 0.15))
	leg.line = line
	_measure(leg)
	_at = line[-1]
	var way := line[-1] - line[maxi(line.size() - 3, 0)]
	if way.length() > 0.001:
		var ahead := _toward(way, Vector3.UP if bird else _haunts.slope(_at))
		if kind.get("sideways", false) and go == Go.WALK:
			# With whichever side is nearer to the way it wants to go.
			leg.sidestep = 1.0 if (ahead * Basis(Vector3.UP, PI * 0.5)).z.dot(_facing.z) > 0.0 else -1.0
			ahead = ahead * Basis(Vector3.UP, PI * 0.5 * leg.sidestep)
		_facing = ahead
	leg.face = _facing
	return leg


func _is_damp(point: Vector2, haunt: String) -> bool:
	return not haunt.ends_with("_stream") or _haunts.map.streams[0].distance(point) < DAMP


## Walks there if there is a way.
func _go_to(point: Vector2) -> bool:
	var line := _haunts.walk(_grid, Haunts.flat(_at), point)
	if line.size() < 2:
		return false
	var leg := _follow(line, float(kind["pace"]) * _rng.randf_range(0.85, 1.15))
	return leg != null


## A short jump with an arc.
func _jump(to: Vector3, rise: float, seconds: float, face: Basis) -> Leg:
	var line := PackedVector3Array()
	for i in 13:
		var t := i / 12.0
		line.append(_at.lerp(to, t) + Vector3.UP * rise * 4.0 * t * (1.0 - t))
	var leg := _leg(Go.HOP, seconds)
	leg.line = line
	_measure(leg)
	leg.face = face
	_at = to
	_facing = face
	return leg


## Flies there, and lands facing "face" or the way it came.
func _fly(to: Vector3, face := Basis(), arc := -1.0) -> Leg:
	var far := _at.distance_to(to)
	var speed: float = kind["speed"]
	if arc < 0.0:
		arc = clampf(far * 0.13, 0.25 if bird else 0.18, 3.2)
	var side := (to - _at).cross(Vector3.UP).normalized() * _rng.randf_range(-0.14, 0.14) * minf(far, 22.0)
	var line := PackedVector3Array()
	var steps := clampi(ceili(far * 1.4), 12, 110)
	for i in steps + 1:
		var t := float(i) / steps
		var lift := sin(PI * t)
		var point := _at.lerp(to, t) + Vector3.UP * arc * lift + side * lift
		if kind.get("bounding", false) and far > 7.0:
			point.y += 0.30 * sin(far * t * 1.1) * lift
		# Over a rise in the ground, not through it.
		var clear := _haunts.map.height_at(point.x, point.z) + minf(0.5, minf(t, 1.0 - t) * far * 0.35)
		if t > 0.0 and t < 1.0:
			point.y = maxf(point.y, clear)
		line.append(point)
	return _air(line, face, 1.0 + far / speed)


func _air(line: PackedVector3Array, face := Basis(), seconds := -1.0) -> Leg:
	var leg := _leg(Go.FLY, 1.0)
	leg.line = line
	_measure(leg)
	leg.to = leg.from + (seconds if seconds > 0.0 else leg.length() / float(kind["speed"]))
	_now = leg.to
	_at = line[-1]
	var way := line[-1] - line[-3]
	_facing = face if face != Basis() else _toward(Vector3(way.x, 0, way.z))
	leg.face = _facing
	return leg


## Looks into the garden from a perch, where the light and the gnomes are.
func _look_in(at: Vector3) -> Basis:
	return Basis(Vector3.UP, atan2(at.x, at.z) + _rng.randf_range(-0.9, 0.9))


func _beyond(near: Vector3) -> Vector3:
	var way := Vector3(near.x, 0, near.z).normalized().rotated(Vector3.UP, _rng.randf_range(-0.6, 0.6))
	var far := near + way * FAR
	# Over the mountains, where there are any.
	return Vector3(far.x, maxf(near.y + SKY, _haunts.map.height_at(far.x, far.z) + 5.0), far.z)


## Sets it down at the first place of its day, flying in unless it has been here since dawn.
func _arrive(at: Vector3, face: Basis) -> void:
	if not kind.has("speed"):
		_at = at
		_facing = face
		_stay(2.0, &"look").size = Vector2(0.05, 1.0)
		return
	if _now <= 0.5:
		_at = at
		_facing = face
	else:
		_at = _beyond(at)
		_facing = _toward(at - _at)
		_fly(at, face, 0.0)


func _depart() -> void:
	if not kind.has("speed"):
		_stay(2.0, &"look").size = Vector2(1.0, 0.05)
		return
	if _end < 18.0 * _seconds - 1.0:
		_fly(_beyond(_at), Basis(), 1.0)


## The nearest few of a list, so that an animal does not cross the whole garden each time.
func _near(list: Array, count: int, least := 1.0) -> Array:
	var sorted := list.filter(func(point: Vector3) -> bool: return point.distance_to(_at) > least and _is_free(point))
	sorted.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(_at) < b.distance_squared_to(_at))
	return sorted.slice(0, count)


## One it can fly to in the open.
func _next_perch(list: Array, count := 7) -> Vector3:
	var near := _near(list, count)
	for i in 6:
		if near.is_empty():
			break
		var perch: Vector3 = _pick(near)
		var middle := _at.lerp(perch, 0.5) + Vector3.UP * clampf(_at.distance_to(perch) * 0.13, 0.25, 3.2)
		if _haunts.sees(_at + Vector3.UP * 0.4, middle) and _haunts.sees(middle, perch + Vector3.UP * 0.4):
			return perch
		near.erase(perch)
	return _pick_free(list)


func _pick_free(list: Array) -> Vector3:
	var free := list.filter(_is_free)
	return _pick(free if not free.is_empty() else list)


# --- Ways to spend the day: birds -----------------------------------------------------------------

func _perches() -> Array:
	var found: Array[Vector3] = []
	for haunt in _homes:
		found.append_array(_haunts.landings(haunt))
	return found


## Sits, looks about, and moves on to the next bough or post.
func _plan_perch() -> void:
	var list := _perches()
	if list.is_empty():
		return
	var family: int = kind.get("count", 1)
	if list.size() > family * 2:
		# Each keeps to perches of its own.
		var own := []
		for i in range(number, list.size(), family):
			own.append(list[i])
		list = own
	var first := _pick_free(list)
	_arrive(first, _look_in(first))
	while _is_time_left():
		for i in _rng.randi_range(1, 3):
			_stay(_rest_time() * 0.6, _act(), _look_in(_at) if i else _facing)
		var next := _next_perch(list)
		_fly(next, _look_in(next))
	_depart()


## Rides the warm air in wide circles, then rests on a bough.
func _plan_soar() -> void:
	var list := _perches()
	if list.is_empty():
		return
	var middle := Vector3.ZERO
	_at = _beyond(_pick(list))
	_facing = _toward(-_at)
	while _is_time_left():
		var turn := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(6.0, 20.0)
		middle = Vector3(turn.x, 0, turn.y)
		var wide := _rng.randf_range(12.0, 17.0)
		var high := _rng.randf_range(13.0, 19.0)
		var way := 1.0 if _rng.randf() < 0.5 else -1.0
		var start := atan2(_at.z - middle.z, _at.x - middle.x)
		var rounds := _rng.randf_range(2.6, 4.4)
		var line := PackedVector3Array()
		var enter := middle + Vector3(cos(start), 0, sin(start)) * wide + Vector3.UP * high * 0.72
		var steps := roundi(rounds * 28)
		# Meet the circle at a slant, not at a corner.
		var ahead := Vector3(-sin(start), 0, cos(start)) * way
		for i in 24:
			var t := i / 24.0
			line.append(_at.bezier_interpolate(_at.lerp(enter, 0.5), enter - ahead * minf(wide, _at.distance_to(enter) * 0.5), enter, t))
		for i in steps:
			var t := float(i) / steps
			var a := start + way * t * rounds * TAU
			line.append(middle + Vector3(cos(a), 0, sin(a)) * wide * (1.0 - 0.12 * sin(t * 9.0)) + Vector3.UP * high * lerpf(0.72, 1.0, t))
		_air(line).glides = true
		if not _is_time_left():
			break
		var near := _near(list, 6)
		var perch := _pick_free(near if not near.is_empty() else list)
		var over := line[-1] - line[-2]
		var slope_down := PackedVector3Array()
		for i in 41:
			var t := i / 40.0
			slope_down.append(_at.bezier_interpolate(_at + over.normalized() * 12.0, perch + Vector3.UP * 2.0 + (_at - perch).normalized() * 6.0, perch, t))
		_air(slope_down, _look_in(perch)).glides = true
		_stay(_rng.randf_range(16.0, 30.0), &"look", _facing)
		_stay(_rng.randf_range(4.0, 8.0), &"preen")
	_depart()


## Floats low over the long grass, turning at the end of each beat, and rests on a post.
func _plan_quarter() -> void:
	var list := _perches()
	if list.is_empty():
		return
	var ground := Haunts.ground_of(_homes[0])
	var first := _pick_free(list)
	_arrive(first, _look_in(first))
	while _is_time_left():
		_stay(_rest_time(), &"look", _facing)
		var stops := [_at]
		for i in _rng.randi_range(4, 6):
			var spot := _haunts.open_ground(_homes[0], _rng)
			if spot.is_finite() and spot.distance_to(Haunts.flat(stops[-1])) > 6.0:
				stops.append(_haunts.map.on_ground(spot) + Vector3.UP * _rng.randf_range(1.3, 2.1))
		var next := _pick_free(list.filter(func(at: Vector3) -> bool: return at.distance_to(_at) > 1.0))
		stops.append(next)
		var line := PackedVector3Array()
		for i in stops.size() - 1:
			var a: Vector3 = stops[maxi(i - 1, 0)]
			var b: Vector3 = stops[i]
			var c: Vector3 = stops[i + 1]
			var d: Vector3 = stops[mini(i + 2, stops.size() - 1)]
			for k in 14:
				var point := b.cubic_interpolate(c, a, d, k / 14.0)
				# Never through a rise in the ground.
				point.y = maxf(point.y, _haunts.map.height_at(point.x, point.z) + (1.0 if i > 0 or k > 6 else 0.4))
				if _haunts.map.ground_at(Haunts.flat(point)) != ground:
					point.y = maxf(point.y, 4.0)
				line.append(point)
		line.append(next)
		_air(line, _look_in(next))
	_depart()


## Lands on the ground, walks or hops about to feed, and flies on.
func _plan_ground() -> void:
	var haunt := _homes[0]
	var trunks: Array = []
	for other in _homes:
		if other == "trunks":
			trunks = _haunts.trunks_in(other)
	var spot := _open_ground(haunt, _rng)
	if not spot.is_finite():
		return
	var gathers: bool = kind.get("gathers", false)
	var posts: Array = _perches() if "posts" in _homes or "rocks" in _homes else []
	if gathers:
		# All of them come to the same spot, each to its own side of it.
		var together := RandomNumberGenerator.new()
		together.seed = hash("%s %s" % [id, haunt])
		var middle := _open_ground(haunt, together)
		for i in 20:
			var beside := middle + Vector2.from_angle(number * 2.4 + _rng.randf()) * _rng.randf_range(1.8, 3.4)
			if _haunts.is_walkable(beside, Haunts.ground_of(haunt)):
				spot = beside
				break
	_arrive(_haunts.map.on_ground(spot), Basis(Vector3.UP, _rng.randf() * TAU))
	while _is_time_left():
		_grid = _haunts.paths_around(Haunts.flat(_at), 5.0, _haunts.map.ground_at(Haunts.flat(_at)))
		for i in _rng.randi_range(4, 8):
			_stay(_rest_time() if gathers else _rng.randf_range(2.5, 6.0), _act(), Basis(Vector3.UP, _rng.randf() * TAU) if gathers else Basis())
			var near := Haunts.flat(_at) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.7, 2.4)
			if near.distance_to(_grid.offset) < 4.5 and _is_damp(near, haunt):
				_go_to(near)
		if not trunks.is_empty() and _rng.randf() < 0.55:
			_visit_trunk(_pick(trunks), 2)
		if gathers:
			continue
		if not posts.is_empty() and _rng.randf() < 0.4:
			var post := _next_perch(posts)
			_fly(post, _look_in(post))
			for i in _rng.randi_range(1, 3):
				_stay(_rest_time(), _pick([&"look", &"look", &"preen"]), _look_in(_at) if i else _facing)
		var next := _open_ground(haunt, _rng)
		if next.is_finite():
			_fly(_haunts.map.on_ground(next), Basis(), 1.6)
	_depart()


## Stands by its own front door, takes a walk around it, and flies up to a post now and then.
func _plan_doorstep() -> void:
	if not _settle(_pick_haunt(), kind["range"]):
		return
	_home = _at
	_add_den(height)
	if _now > 0.5:
		_facing = _den_facing()
		_pass_door(true)
	else:
		_at = _haunts.map.on_ground(_doorstep(_at))
		_facing = _den_facing()
	var door := _at
	var posts := _perches().filter(func(at: Vector3) -> bool: return at.distance_to(door) < 26.0)
	while _is_time_left():
		for i in _rng.randi_range(2, 3):
			_stay(_rest_time(), _act(), _look_in(_at) if i else _facing)
		if not posts.is_empty() and _rng.randf() < 0.2:
			_fly(_next_perch(posts), Basis())
			_stay(_rest_time() * 2.0, &"look", _look_in(_at))
			_fly(door, _den_facing())
			continue
		_go_to(Haunts.flat(door) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.2, float(kind["range"]) - 1.0))
		_stay(_rest_time() * 0.7, _act())
		if _rng.randf() < 0.6:
			_go_to(Haunts.flat(door))
	if _end < 18.0 * _seconds - 1.0:
		_go_to(Haunts.flat(door))
		_pass_door(false)


## A family on foot, one behind the other. All of them plan the same walk, and each keeps its
## own distance behind the first.
func _plan_file() -> void:
	var gap: float = kind.get("gap", 0.95)
	var haunt := _pick_haunt()
	var reach_out: float = kind["range"]
	var own := RandomNumberGenerator.new()
	own.seed = hash("%s %d %f" % [id, number, _now])
	var behind := number * gap
	var lead: float = gap * kind["count"] + 0.5
	if not _settle(haunt, reach_out):
		return
	var middle := Haunts.flat(_at)
	var line := PackedVector3Array()
	var stops := PackedFloat32Array()
	var along := 0.0
	var from := middle
	for i in 400:
		if stops.size() > 90:
			break
		var to := middle + Vector2.from_angle(_rng.randf() * TAU) * reach_out * sqrt(_rng.randf_range(0.1, 0.8))
		if to.distance_to(from) < (lead if stops.is_empty() else 2.0) or (_haunts.is_thick(to) and stops.is_empty()):
			continue
		var more := _haunts.walk(_grid, from, to)
		if more.size() < 2:
			continue
		for point in more:
			if not line.is_empty():
				along += line[-1].distance_to(point)
			line.append(point)
		from = Haunts.flat(more[-1])
		stops.append(along)
	if stops.is_empty():
		return
	var trail := Leg.new()
	trail.line = line
	_measure(trail)
	var place := stops[0] - behind
	var first := _point(trail, place)
	_arrive(first, _toward(_point(trail, place + 0.3) - first))
	# They land one after another, and wait for the last.
	_now += (stops.size() % 3) * 0.1
	for stop in stops:
		if not _is_time_left():
			break
		var goal := stop - behind
		if goal > place + 0.05:
			var part := PackedVector3Array()
			var steps := ceili((goal - place) / 0.3)
			for i in steps + 1:
				part.append(_point(trail, lerpf(place, goal, float(i) / steps)))
			var leg := _follow(part, 1.0)
			# In step with the first, however long its own line is.
			_now = leg.from + (goal - place) / float(kind["pace"])
			leg.to = _now
			place = goal
		var wait := _rest_time()
		var acts: Array = kind["acts"]
		var share := own.randf_range(0.35, 0.65)
		_stay(wait * share, acts[own.randi() % acts.size()])
		_stay(wait * (1.0 - share), acts[own.randi() % acts.size()])
	_depart()


## Stands in the shallows, and moves on a few slow steps at a time.
func _plan_wade() -> void:
	if _homes[0] in Haunts.WATERS:
		_wade_in_sea()
		return
	var in_pond := "pond" in _homes
	var ground := Haunts.ground_of(_homes[0])
	var spot := _haunts.pond_edge(_rng) if in_pond else _haunts.on_bank(ground, _rng, 0.2)
	if not spot.is_finite():
		return
	_arrive(_haunts.map.on_ground(spot), Basis(Vector3.UP, _rng.randf() * TAU))
	while _is_time_left():
		var water := _haunts.map.pond if in_pond else Haunts.flat(_at)
		for i in _rng.randi_range(2, 4):
			var over := Vector3(water.x - _at.x, 0, water.y - _at.z)
			var face := _toward(over).rotated(Vector3.UP, _rng.randf_range(-0.7, 0.7)) if over.length() > 0.5 else _facing
			# Whole rounds of waiting and striking.
			_stay(8.0 * _rng.randi_range(2, 4), &"fish", face)
			_stay(_rng.randf_range(3.0, 7.0), _pick([&"look", &"preen"]))
			if in_pond:
				var next := _haunts.pond_edge(_rng, Haunts.flat(_at))
				if next.is_finite():
					var line := PackedVector3Array()
					for k in 9:
						# Along the bank, not across the deep water.
						var way := (Haunts.flat(_at) - water).normalized().slerp((next - water).normalized(), k / 8.0)
						line.append(_haunts.map.on_ground(water + way * (_haunts.map.pond_radius - 0.35)))
					_follow(line, kind["pace"])
		var far := _haunts.pond_edge(_rng) if in_pond else _haunts.on_bank(ground, _rng, 0.2)
		if far.is_finite():
			_fly(_haunts.map.on_ground(far), Basis(), 2.6)
	_depart()


## The same in the sea, where the bottom slopes away slowly. A pair keeps together.
func _wade_in_sea() -> void:
	var haunt := _homes[0]
	var deepest := minf(height * 0.24, 0.62)
	var together := RandomNumberGenerator.new()
	together.seed = hash("%s %s %f" % [id, haunt, _end - _now])
	var family: int = kind.get("count", 1)
	var middle := _haunts.in_water(haunt, together, 0.16, deepest)
	# Each has a side of its own, so that nobody stands in anybody else.
	var spot := func(around: Vector2, near: Vector2, reach_out: float) -> Vector2:
		for i in 12:
			var point := _haunts.in_water(haunt, _rng, 0.16, deepest, near, reach_out)
			var out := point - around
			if point.is_finite() and (family == 1 or (out.length() > height * 0.6 and absf(out.angle_to(Vector2.from_angle(number * TAU / family))) < PI / family * 0.75)) and _haunts.is_clear(_haunts.map.on_ground(point), height * 0.45, _now, _now + LONG_STAY):
				return point
		return Vector2.INF
	if not middle.is_finite():
		return
	var first: Vector2 = spot.call(middle, middle, 3.0)
	if not first.is_finite():
		first = middle + Vector2.from_angle(number * TAU / family) * height * 0.4
	_arrive(_haunts.map.on_ground(first), Basis(Vector3.UP, _rng.randf() * TAU))
	while _is_time_left():
		for i in _rng.randi_range(3, 6):
			for k in _rng.randi_range(1, 3):
				_stay(_rest_time(), _act())
			var next: Vector2 = spot.call(middle, Haunts.flat(_at), 3.0)
			if not next.is_finite() or next.distance_to(Haunts.flat(_at)) < 0.8 or next.distance_to(middle) > 7.0:
				continue
			var line := PackedVector3Array()
			var is_wet := true
			for k in 9:
				var point := Haunts.flat(_at).lerp(next, k / 8.0)
				is_wet = is_wet and _haunts.is_wet(point, haunt, 0.05, deepest + 0.2)
				line.append(_haunts.map.on_ground(point))
			if is_wet:
				_follow(line, kind["pace"])
		# Both take off at about the same time, and come down side by side.
		middle = _haunts.in_water(haunt, together, 0.16, deepest)
		var far: Vector2 = spot.call(middle, middle, 3.0) if middle.is_finite() else Vector2.INF
		if far.is_finite():
			_fly(_haunts.map.on_ground(far), Basis(), 2.6)
	_depart()


## Watches the water from a post, climbs, folds its wings and drops on a fish.
func _plan_dive() -> void:
	var list := _perches()
	if list.is_empty():
		return
	if list.size() > int(kind.get("count", 1)) * 2:
		var own := []
		for i in range(number, list.size(), int(kind.get("count", 1))):
			own.append(list[i])
		list = own
	var first := _pick_free(list)
	_arrive(first, _look_in(first))
	var floats: float = kind.get("floats", 0.0)
	while _is_time_left():
		for i in _rng.randi_range(2, 4):
			_stay(_rest_time(), _act(), _look_in(_at) if i else _facing)
		var haunt := "mangrove_deep" if _haunts.map.ground_at(Haunts.flat(_at)) == "mangroves" else "reef_sea"
		var target := _haunts.in_water(haunt, _rng, float(kind.get("sinks", 0.3)) + 0.2, 9.0, Haunts.flat(_at), 13.0)
		if target.is_finite() and target.distance_to(Haunts.flat(_at)) > 4.0:
			_drop_on(Vector3(target.x, _haunts.surface(haunt), target.y), floats)
		var next := _next_perch(list)
		_fly(next, _look_in(next))
	_depart()


func _drop_on(target: Vector3, floats: float) -> void:
	var way := Vector3(target.x - _at.x, 0, target.z - _at.z).normalized()
	var over := target - way * 2.6 + Vector3.UP * _rng.randf_range(5.5, 7.5)
	# Up and round, so that it comes to its spot with the water below it.
	var line := PackedVector3Array()
	var side := way.cross(Vector3.UP) * _rng.randf_range(3.0, 5.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
	for i in 41:
		var t := i / 40.0
		line.append(_at.bezier_interpolate(_at + way * 3.0 + side + Vector3.UP * 3.5, over - way * 4.5 + side * 0.5, over, t))
	_air(line)
	legs[-1].face = _toward(way)
	var drop := PackedVector3Array()
	var deep := target + Vector3.DOWN * float(kind.get("sinks", 0.3))
	for i in 21:
		var t := i / 20.0
		drop.append(_at.bezier_interpolate(_at + way * 1.6, deep + Vector3.UP * 3.0 - way * 0.4, deep, t))
	_facing = _toward(way)
	var fall := _air(drop, _toward(way), 1.15)
	fall.dives = true
	_splashes.append([fall.to - 0.06, target, height * 0.55])
	if floats > 0.0:
		# It bobs up, drains its pouch, and sits on the water for a while.
		_jump(target + Vector3.DOWN * floats, 0.0, 0.7, _toward(way))
		for i in _rng.randi_range(2, 3):
			_stay(_rng.randf_range(4.0, 9.0), _pick([&"look", &"preen", &"eat"]))
	else:
		_stay(0.7, &"look")
	_splashes.append([_now + 0.2, Vector3(_at.x, target.y, _at.z), height * 0.4])


## Where a bird holds on to a trunk, or nothing where a limb is in the way.
func _hold(wood: MeshInstance3D, height_up: float, turn: float) -> Dictionary:
	var spot := Haunts.bark(wood, height_up, turn)
	if spot.is_empty() or (spot["at"] as Vector3 - wood.global_position).slide(Vector3.UP).length() > (3.0 if wood.has_meta(&"crag") else 1.4):
		return {}
	return spot


func _facing_bark(out: Vector3) -> Basis:
	return Basis.looking_at(-out, Vector3.UP)


func _visit_trunk(wood: MeshInstance3D, hops: int) -> void:
	var turn := atan2(-wood.global_position.z, -wood.global_position.x) + _rng.randf_range(-1.7, 1.7)
	var is_rock := wood.has_meta(&"crag")
	var up := _rng.randf_range(0.7, 1.3) if not is_rock else _rng.randf_range(0.0, 0.3)
	var spot := _hold(wood, up, turn)
	if spot.is_empty():
		return
	_fly(spot["at"], _facing_bark(spot["out"]))
	var highest := minf(4.4, wood.mesh.get_aabb().end.y * wood.global_basis.get_scale().y * 0.42)
	highest = minf(highest, _haunts.bare_height(wood) + 0.4 - height)
	if is_rock:
		highest = wood.mesh.get_aabb().end.y * wood.global_basis.get_scale().y * 0.75
	for i in hops:
		var rest := _stay(_rest_time() * 0.7, _act())
		rest.outs = PackedVector3Array([spot["out"]])
		# A few hops up and around.
		var line := PackedVector3Array()
		var outs := PackedVector3Array()
		var goal := up + _rng.randf_range(0.35, 0.9) * (0.5 if is_rock else 1.0)
		var round_by := _rng.randf_range(0.5, 1.1) if kind.get("spirals", false) else _rng.randf_range(-0.35, 0.35)
		if goal > highest:
			break
		for k in 9:
			var next := _hold(wood, lerpf(up, goal, k / 8.0), turn + round_by * k / 8.0)
			if next.is_empty():
				break
			line.append(next["at"])
			outs.append(next["out"])
		if line.size() < 9:
			break
		_climb(line, outs, 0.32)
		spot = {"at": line[-1], "out": outs[-1]}
		up = goal
		turn += round_by
	var last := _stay(_rest_time() * 0.6, _act())
	last.outs = PackedVector3Array([spot["out"]])


func _climb(line: PackedVector3Array, outs: PackedVector3Array, pace: float) -> Leg:
	var leg := _follow(line, pace, Go.CLIMB)
	leg.outs = outs
	_facing = _facing_bark(outs[-1]) if bird else _on_bark(line[-1] - line[-2], outs[-1])
	leg.face = _facing
	return leg


## Up one trunk, then over to the next.
func _plan_trunks() -> void:
	var list: Array = []
	for haunt in _homes:
		list.append_array(_haunts.trunks_in(haunt))
	# A big woodpecker needs more bare trunk to be seen under the boughs.
	var tall := list.filter(func(wood: MeshInstance3D) -> bool: return _haunts.bare_height(wood) > 1.4 + height)
	if not tall.is_empty():
		list = tall
	if list.is_empty():
		return
	var wood: MeshInstance3D = _pick(list)
	_at = _beyond(wood.global_position) if _now > 0.5 else wood.global_position + Vector3(9, 5, 0)
	_facing = _toward(wood.global_position - _at)
	var posts := _perches()
	while _is_time_left():
		if not posts.is_empty() and _rng.randf() < 0.3:
			_fly(_next_perch(posts))
			for i in 2:
				_stay(_rest_time(), _pick([&"look", &"preen"]), _look_in(_at))
		_visit_trunk(wood, _rng.randi_range(3, 6) if kind.get("spirals", false) else _rng.randi_range(2, 4))
		var near := list.filter(func(other: MeshInstance3D) -> bool: return other != wood)
		near.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool: return a.global_position.distance_squared_to(_at) < b.global_position.distance_squared_to(_at))
		if near.is_empty():
			break
		wood = _pick(near.slice(0, 5))
	_depart()


# --- Ways to spend the day: mammals ---------------------------------------------------------------

## Digs out a home at the first spot, and says whether there was room for one.
func _settle(haunt: String, reach_out: float) -> bool:
	_ground = Haunts.ground_of(haunt)
	var home_rng := RandomNumberGenerator.new()
	# A family shares one home, and keeps it all season.
	home_rng.seed = hash("%s %s %d" % [id, haunt, GardenCalendar.season_of(Session.clock.day)])
	var spot := _open_ground(haunt, home_rng)
	# A den needs a dry doorstep.
	for i in 12:
		if not kind.has("den") or not spot.is_finite() or _haunts.is_walkable(_doorstep(_haunts.map.on_ground(spot)), _ground):
			break
		spot = _open_ground(haunt, home_rng)
	if not spot.is_finite():
		return false
	_grid = _haunts.paths_around(spot, reach_out, _ground)
	_at = _haunts.map.on_ground(spot)
	return true


func _add_den(size: float) -> void:
	if _den or number > 0 or not kind.has("den"):
		return
	_den = Dens.build(kind["den"], size)
	model.get_parent().add_child(_den)
	_den.position = _at
	_den.basis = Basis(Quaternion(Vector3.UP, _haunts.slope(_at, 0.8))) * _den_facing()


func _den_facing() -> Basis:
	return Basis(Vector3.UP, atan2(_at.x, _at.z))


## Where somebody stands who has just come out of a den at "hole". It looks toward the garden.
func _doorstep(hole: Vector3) -> Vector2:
	return Haunts.flat(hole) - Haunts.flat(hole).normalized() * (0.7 + height * 0.7)


## In or out of the den: it grows out of the dark of the entrance.
func _pass_door(out: bool) -> void:
	var hole := _at
	var mouth := _haunts.map.on_ground(_doorstep(_at))
	var line := PackedVector3Array([hole + Vector3.DOWN * height * 0.25, mouth])
	if not out:
		line = PackedVector3Array([_at, _home + Vector3.DOWN * height * 0.25])
	var leg := _follow(line, maxf(float(kind["pace"]) * 0.6, 0.3))
	leg.size = Vector2(0.15, 1.0) if out else Vector2(1.0, 0.1)


var _home := Vector3.ZERO


func _pick_haunt() -> String:
	return _homes[(hash(id) + Session.clock.day) % _homes.size()]


## Comes out, wanders from one bite to the next, and goes home.
func _plan_graze() -> void:
	var reach_out: float = kind["range"]
	if not _settle(_pick_haunt(), reach_out):
		return
	_home = _at
	_add_den(height)
	_now += number * 4.0 + _rng.randf() * 3.0
	_facing = _den_facing()
	_pass_door(true)
	var door := _at
	while _is_time_left():
		for i in _rng.randi_range(1, 2):
			_stay(_rest_time() * 0.6, _act())
		for i in 8:
			var point := Haunts.flat(_home) + Vector2.from_angle(_rng.randf() * TAU) * reach_out * sqrt(_rng.randf_range(0.08, 0.85))
			if point.distance_to(Haunts.flat(_at)) > 1.0 and not _haunts.is_thick(point) and _go_to(point):
				break
	if _end < 18.0 * _seconds - 1.0:
		_go_to(Haunts.flat(door))
		_pass_door(false)


## Runs out for a mouthful of grass and flowers, and brings it home to its haystack.
func _plan_haul() -> void:
	var reach_out: float = kind["range"]
	if not _settle(_pick_haunt(), reach_out):
		return
	_home = _at
	_add_den(height)
	var door := _doorstep(_at)
	_facing = _den_facing()
	_pass_door(true)
	while _is_time_left():
		if _rng.randf() < 0.5:
			_stay(_rest_time(), _act())
		for i in 8:
			var point := door + Vector2.from_angle(_rng.randf() * TAU) * reach_out * sqrt(_rng.randf_range(0.2, 0.9))
			if not _haunts.is_thick(point) and _go_to(point):
				break
		for i in _rng.randi_range(1, 2):
			_stay(_rng.randf_range(2.5, 4.5), &"eat")
		if _go_to(door):
			legs[-1].carries = true
			_stay(_rng.randf_range(1.6, 2.6), &"sniff", _toward(_home - _at, _haunts.slope(_at)))
	if _end < 18.0 * _seconds - 1.0:
		_go_to(door)
		_pass_door(false)


## Sits on a high bough, lets itself down by its tail and eats head down.
func _plan_hang() -> void:
	const DROP := 1.18
	var list := _perches().filter(func(at: Vector3) -> bool: return at.y - _haunts.map.height_at(at.x, at.z) > 2.7)
	if list.is_empty():
		return
	_at = _pick(list)
	_facing = _look_in(_at)
	_stay(2.0, &"look").size = Vector2(0.05, 1.0)
	while _is_time_left():
		for i in _rng.randi_range(1, 2):
			_stay(_rest_time(), _act())
		var seat := _at
		var upright := _facing
		var out := -_facing.z
		# Its head is down, and its back is where it looked before.
		_jump(seat - Vector3.UP * DROP - out * height * 0.55, 0.0, 1.6, Basis(out.cross(Vector3.UP), out, Vector3.UP).orthonormalized())
		for i in _rng.randi_range(2, 4):
			_stay(_rest_time(), _pick([&"nibble", &"look", &"nibble"]))
		_jump(seat, 0.0, 1.8, upright)
		if list.size() > 1:
			_stay(_rng.randf_range(2.0, 4.0), &"look")
			var next := _near(list, 3)
			if not next.is_empty():
				var to: Vector3 = _pick(next)
				var far := _at.distance_to(to)
				if far < 5.0 and _haunts.sees(_at + Vector3.UP * 0.5, to + Vector3.UP * 0.5):
					_jump(to, 0.12 * far, 0.5 + far * 0.12, _toward(to - _at))
	_stay(2.0, &"look").size = Vector2(1.0, 0.05)


## Holds on to one trunk all day, and moves a hand's breadth at a time.
func _plan_cling() -> void:
	var list := _haunts.trunks_in(_pick_haunt())
	var way: Array = []
	var wood: MeshInstance3D
	var turn := 0.0
	var top := 3.4
	for i in 40:
		if list.is_empty():
			return
		wood = _pick(list)
		top = minf(wood.mesh.get_aabb().end.y * wood.global_basis.get_scale().y * 0.45, 3.4)
		turn = _side_to_path(wood) + _rng.randf_range(-0.7, 0.7)
		way = _bark_line(wood, 1.6, top, turn, 0.2)
		if not way.is_empty() and top > 2.0:
			break
	if way.is_empty():
		return
	var up := _rng.randf_range(1.6, maxf(top - 0.3, 1.7))
	var spot := _hold(wood, up, turn)
	_at = spot["at"]
	_facing = _on_bark(Vector3.UP, spot["out"])
	while _is_time_left():
		for i in _rng.randi_range(1, 3):
			_stay(_rest_time(), _act()).outs = PackedVector3Array([spot["out"]])
		var goal := clampf(up + _rng.randf_range(-0.9, 0.9), 1.5, top)
		if absf(goal - up) < 0.25:
			continue
		way = _bark_line(wood, up, goal, turn, 0.0)
		if way.is_empty():
			continue
		var climb := _climb(way[0], way[1], kind["pace"])
		if goal < up:
			# It lets itself down backward.
			climb.is_backing = true
			climb.face = _on_bark(Vector3.UP, way[1][-1])
			_facing = climb.face
		up = goal
		spot = {"at": way[0][-1], "out": way[1][-1]}


## The side of a trunk that people on the nearest path look at.
func _side_to_path(wood: MeshInstance3D) -> float:
	var at := Haunts.flat(wood.global_position)
	var best := 0.0
	var least := INF
	for i in 16:
		var turn := TAU * i / 16.0
		var from := at + Vector2.from_angle(turn) * 2.5
		var far := _haunts.map.path_distance(from) + (3.0 if _haunts.is_thick(from) else 0.0)
		if far < least:
			least = far
			best = turn
	return best


## Pushes up one molehill after another.
func _plan_burrow() -> void:
	var reach_out: float = kind["range"]
	if not _settle(_pick_haunt(), 6.0):
		return
	var first := _at
	var hills: Array[Vector3] = [first]
	for i in 30:
		var point := Haunts.flat(first) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(2.2, 5.0)
		if hills.size() < 4 and _haunts.is_walkable(point, _ground) and hills.all(func(hill: Vector3) -> bool: return Haunts.flat(hill).distance_to(point) > 1.8):
			hills.append(_haunts.map.on_ground(point))
	if not _den:
		_den = Node3D.new()
		model.get_parent().add_child(_den)
		for hill in hills:
			var heap := Dens.build("molehill", 0.8 + 0.35 * fposmod(hill.x, 1.0))
			_den.add_child(heap)
			heap.position = hill
			heap.basis = Basis(Quaternion(Vector3.UP, _haunts.slope(hill))) * Basis(Vector3.UP, hill.z)
	while _is_time_left():
		_at = _pick(hills)
		var turn := _rng.randf() * TAU
		_facing = Basis(Vector3.UP, turn)
		var way := _facing * Vector3(0, 0, -1)
		var top := _at + Vector3.UP * 0.20
		var rise := _follow(PackedVector3Array([_at + Vector3.DOWN * 0.45, top]), 0.22, Go.HOP)
		_facing = Basis(Vector3.UP, turn)
		rise.face = _facing
		rise.before = _facing
		rise.act = &"dig"
		_stay(_rng.randf_range(4.0, 8.0), &"dig")
		_stay(_rng.randf_range(2.0, 4.0), &"sniff")
		var hill := _at
		var out := _haunts.map.on_ground(Haunts.flat(_at + way * 0.75))
		_follow(PackedVector3Array([_at, out]), 0.25)
		for i in _rng.randi_range(1, 3):
			_stay(_rest_time() * 0.5, _act())
			_go_to(Haunts.flat(hill) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.8, reach_out))
		_go_to(Haunts.flat(hill + way * 0.75))
		_follow(PackedVector3Array([_at, hill]), 0.25)
		var down := _follow(PackedVector3Array([hill, _at + Vector3.DOWN * 0.7]), 0.3, Go.HOP)
		_facing = down.before
		down.face = down.before
		down.act = &"dig"
		# Under the ground for a while.
		_now += _rng.randf_range(5.0, 12.0)


## Swims along just under the grass and leaves a ridge of loose soil behind it. At the end of
## each run it breaks through and looks out.
func _plan_ridge() -> void:
	var reach_out: float = kind["range"]
	if not _settle(_pick_haunt(), reach_out + 1.0):
		return
	var middle := Haunts.flat(_at)
	var deep := Vector3.DOWN * height * 0.62
	_at += deep
	if not _den:
		_den = Node3D.new()
		model.get_parent().add_child(_den)
	# No more soil than one garden can hold.
	var most := _ridge.size() + 160
	while _is_time_left() and _ridge.size() < most:
		var to := middle + Vector2.from_angle(_rng.randf() * TAU) * reach_out * sqrt(_rng.randf_range(0.15, 0.95))
		if to.distance_to(Haunts.flat(_at)) < 1.6:
			continue
		var over := _haunts.walk(_grid, Haunts.flat(_at), to)
		if over.size() < 2:
			continue
		var line := PackedVector3Array()
		for point in over:
			line.append(point + deep)
		var run := _follow(line, kind["pace"])
		run.act = &"dig"
		var far := 0.12
		while far < run.length():
			_heap(_point(run, far) - deep, lerpf(run.from, run.to, far / run.length()), 0.25 + 0.04 * sin(far * 21.0))
			far += 0.16
		# Up through the soil for a look round.
		var way := _facing * Vector3(0, 0, -1)
		var out := _haunts.map.on_ground(Haunts.flat(_at + way * 0.42))
		_heap(_haunts.map.on_ground(Haunts.flat(_at + way * 0.16)), _now + 0.4, 0.30)
		var up := _follow(PackedVector3Array([_at, out]), 0.16)
		up.act = &"dig"
		_stay(_rest_time() * 0.6, &"dig")
		_stay(_rest_time(), &"sniff")
		_follow(PackedVector3Array([_at, _haunts.map.on_ground(Haunts.flat(_at + way * 0.35)) + deep]), 0.16).act = &"dig"


func _heap(at: Vector3, when: float, size: float) -> void:
	var heap := Dens.build("molehill", size)
	_den.add_child(heap)
	heap.position = at - Vector3.UP * 0.01
	heap.basis = Basis(Quaternion(Vector3.UP, _haunts.slope(at))) * Basis(Vector3.UP, _ridge.size() * 2.4)
	heap.hide()
	_ridge.append(heap)
	_raised.append(when)


## The soil that its tunnel has lifted by now.
func _raise(seconds: float) -> void:
	for i in _ridge.size():
		var share := smoothstep(-0.8, 1.6, seconds - _raised[i])
		_ridge[i].visible = share > 0.0
		_ridge[i].scale = Vector3.ONE * maxf(share, 0.01)


## Climbs down out of its hollow tree, and feels about in the shallows from one bank to the next.
func _plan_shallows() -> void:
	var haunt := _homes[0]
	_ground = Haunts.ground_of(haunt)
	var water := _haunts.map.streams[0]
	var list := _haunts.trunks_in(haunt).filter(func(wood: MeshInstance3D) -> bool: return water.distance(Haunts.flat(wood.global_position)) < 11.0)
	var way: Array = []
	var wood: MeshInstance3D
	var turn := 0.0
	for i in 30:
		if list.is_empty():
			return
		wood = _pick(list)
		turn = _rng.randf() * TAU
		way = _bark_line(wood, 3.4, 0.5, turn, 0.5)
		if not way.is_empty():
			break
	if way.is_empty():
		return
	var reach_out: float = kind["range"]
	var home := Haunts.flat(wood.global_position)
	_grid = _haunts.paths_around(home, reach_out, _ground)
	_climb(way[0], way[1], 0.7).size = Vector2(0.2, 1.0)
	turn += 0.5
	var foot := _foot_of(wood, turn)
	_jump(foot, 0.1, 0.5, _toward(Vector3(cos(turn), 0, sin(turn)), _haunts.slope(foot)))
	while _is_time_left():
		var bank := _haunts.on_bank(_ground, _rng, 1.1)
		if not bank.is_finite() or bank.distance_to(home) > reach_out - 1.0 or bank.distance_to(Haunts.flat(_at)) < 1.5 or not _go_to(bank):
			_now += 0.05
			continue
		# Down to the edge, with its front paws in the water.
		var down := Haunts.flat(_at)
		var wet := down
		var best := water.distance(down)
		for i in 16:
			var point := down + Vector2.from_angle(i * TAU / 16.0) * 1.5
			if water.distance(point) < best:
				best = water.distance(point)
				wet = point
		var steps := PackedVector3Array()
		for i in 9:
			var point := down.lerp(wet, i / 8.0)
			steps.append(_haunts.map.on_ground(point))
			if water.distance(point) < height * 0.42:
				break
		if steps.size() > 1:
			_follow(steps, float(kind["pace"]) * 0.6)
		for i in _rng.randi_range(2, 4):
			_stay(_rest_time(), _act())
		if steps.size() > 1:
			steps.reverse()
			_follow(steps, float(kind["pace"]) * 0.6)


## Along the hedge from one end of its round to the other.
func _plan_patrol() -> void:
	var reach_out: float = kind["range"]
	if not _settle(_pick_haunt(), reach_out):
		return
	var middle := Haunts.flat(_at)
	var turn := middle.angle()
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var gate := func(way: float) -> Vector2: return Vector2.from_angle(turn + way * (reach_out - 3.0) / middle.length()) * 42.5
	var start: Vector2 = gate.call(side)
	var inside := _haunts.walk(_grid, start, middle)
	if inside.is_empty():
		return
	_at = _haunts.map.on_ground(start.normalized() * 45.0)
	_follow(PackedVector3Array([_at, inside[0]]), 1.4).size = Vector2(0.2, 1.0)
	while _is_time_left():
		var next := Vector2.from_angle(turn + _rng.randf_range(-1.0, 1.0) * (reach_out - 4.0) / middle.length()) * _rng.randf_range(33.0, 43.0)
		if next.distance_to(Haunts.flat(_at)) > 6.0 and _go_to(next):
			_stay(_rest_time(), _act())
		else:
			_now += 0.05
	if _end < 18.0 * _seconds - 1.0 and _go_to(gate.call(-side)):
		_follow(PackedVector3Array([_at, _haunts.map.on_ground(Haunts.flat(_at).normalized() * 45.0)]), 1.4).size = Vector2(1.0, 0.2)


func _on_bark(along: Vector3, out: Vector3) -> Basis:
	return _toward(along, out)


## A line on the bark from one height to another.
func _bark_line(wood: MeshInstance3D, from: float, to: float, turn: float, twist: float) -> Array:
	var line := PackedVector3Array()
	var outs := PackedVector3Array()
	for k in 13:
		var spot := _hold(wood, lerpf(from, to, k / 12.0), turn + twist * k / 12.0)
		if spot.is_empty():
			return []
		line.append(spot["at"])
		outs.append(spot["out"])
	return [line, outs]


## On the ground beside a trunk, clear of its roots.
func _foot_of(wood: MeshInstance3D, turn: float) -> Vector3:
	var out := Vector3(cos(turn), 0, sin(turn))
	var root := Haunts.hit(wood, wood.global_position + out * 3.0 + Vector3.UP * 0.2, -out)
	var far := 1.35
	if not root.is_empty():
		far = maxf(far, Haunts.flat(root["at"] - wood.global_position).length() + 0.5)
	return _haunts.map.on_ground(Haunts.flat(wood.global_position + out * far))


## Up and down the trunks, and over the ground between them.
func _plan_climb() -> void:
	var haunt := _pick_haunt()
	_ground = Haunts.ground_of(haunt)
	var list := _haunts.trunks_in(haunt)
	if list.is_empty():
		return
	var stays_up: bool = kind.get("stays_up", false)
	var pace: float = kind["pace"]
	var low := 0.35 if not stays_up else 1.1
	var wood: MeshInstance3D
	var turn := 0.0
	var high := 0.0
	var way: Array = []
	# A tree with a trunk to climb. It comes down out of the leaves.
	for i in 12:
		wood = _pick(list)
		turn = atan2(-wood.global_position.z, -wood.global_position.x) + _rng.randf_range(-1.4, 1.4)
		high = minf(wood.mesh.get_aabb().end.y * wood.global_basis.get_scale().y * 0.5, 4.6)
		high = minf(high, _haunts.bare_height(wood))
		while high > 1.7 and way.is_empty():
			high -= 0.3
			way = _bark_line(wood, high, low, turn, 0.5)
		if not way.is_empty():
			break
	if way.is_empty():
		return
	_grid = _haunts.paths_around(Haunts.flat(wood.global_position), float(kind["range"]) + 3.0, _ground)
	var top := high
	_climb(way[0], way[1], pace * 0.6).size = Vector2(0.3, 1.0)
	turn += 0.5
	var up := low
	while _is_time_left():
		var out := Vector3(cos(turn), 0, sin(turn))
		if not stays_up:
			# Off the trunk and over the ground.
			var foot := _foot_of(wood, turn)
			_jump(foot, 0.12, 0.4, _toward(out, _haunts.slope(foot)))
			for i in _rng.randi_range(2, 4):
				_stay(_rest_time(), _act())
				_go_to(Haunts.flat(wood.global_position) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.6, float(kind["range"])))
			turn = atan2(_at.z - wood.global_position.z, _at.x - wood.global_position.x)
			_go_to(Haunts.flat(_foot_of(wood, turn)))
			var grip := _hold(wood, low, turn)
			if grip.is_empty():
				continue
			_jump(grip["at"], 0.1, 0.35, _on_bark(Vector3.UP, grip["out"]))
		var goal := _rng.randf_range(1.5, maxf(top - 0.4, 1.6))
		var twist := _rng.randf_range(-1.3, 1.3)
		way = _bark_line(wood, up, goal, turn, twist)
		if way.is_empty():
			_stay(3.0, &"look")
			continue
		_climb(way[0], way[1], pace * 0.7)
		_stay(_rest_time() * 0.7, _pick([&"look", &"sniff"])).outs = PackedVector3Array([way[1][-1]])
		var down := _bark_line(wood, goal, low, turn + twist, -twist * 0.4)
		if down.is_empty():
			# Back the way it came.
			way[0].reverse()
			way[1].reverse()
			twist = 0.0
		else:
			way = down
		_climb(way[0], way[1], pace * 0.7)
		if stays_up:
			_stay(_rest_time(), _pick([&"look", &"sniff"])).outs = PackedVector3Array([way[1][-1]])
		turn += twist * 0.6
	if _end < 18.0 * _seconds - 1.0:
		way = _bark_line(wood, low, top, turn, 0.4)
		if not way.is_empty():
			_climb(way[0], way[1], pace * 0.7).size = Vector2(1.0, 0.3)


## Climbs a trunk in the dark, spreads its skin and sails down to the next.
func _plan_glide() -> void:
	var list: Array = []
	for haunt in _homes:
		list.append_array(_haunts.trunks_in(haunt))
	if list.size() < 2:
		return
	var pace: float = kind["pace"]
	var wood: MeshInstance3D
	var turn := 0.0
	var way: Array = []
	for i in 20:
		wood = _pick(list)
		turn = atan2(-wood.global_position.z, -wood.global_position.x) + _rng.randf_range(-1.0, 1.0)
		way = _bark_line(wood, _glide_top(wood), 1.8, turn, 0.4)
		if not way.is_empty() and not _glide_from(wood, list).is_empty():
			break
		way = []
	if way.is_empty():
		return
	_climb(way[0], way[1], pace).size = Vector2(0.2, 1.0)
	turn += 0.4
	while _is_time_left():
		for i in _rng.randi_range(1, 3):
			_stay(_rest_time(), _act()).outs = PackedVector3Array([way[1][-1]])
			var low := _at.y - wood.global_position.y
			var twist := _rng.randf_range(-0.8, 0.8)
			var further := _bark_line(wood, low, _rng.randf_range(1.3, _glide_top(wood) - 0.6), turn, twist)
			if not further.is_empty():
				way = further
				_climb(way[0], way[1], pace)
				turn += twist
		var flight := _glide_from(wood, list)
		if flight.is_empty():
			continue
		var off: float = flight["off"]
		var up := _bark_line(wood, _at.y - wood.global_position.y, _glide_top(wood), turn, wrapf(off - turn, -PI, PI))
		if up.is_empty():
			continue
		_climb(up[0], up[1], pace)
		_stay(1.2, &"look").outs = PackedVector3Array([up[1][-1]])
		var to: Dictionary = flight["to"]
		var sail := _follow(_glide_line(_at, to["at"]), 4.2, Go.FLY)
		sail.face = _on_bark(Vector3.UP, to["out"])
		_facing = sail.face
		wood = flight["wood"]
		turn = flight["turn"]
		way = [PackedVector3Array([to["at"]]), PackedVector3Array([to["out"]])]
	if _end < 18.0 * _seconds - 1.0:
		way = _bark_line(wood, _at.y - wood.global_position.y, _glide_top(wood), turn, 0.3)
		if not way.is_empty():
			_climb(way[0], way[1], pace).size = Vector2(1.0, 0.2)


## A trunk with nothing in between, the side to leave from and where to land.
func _glide_from(wood: MeshInstance3D, list: Array) -> Dictionary:
	var from := wood.global_position
	var near := list.filter(func(other: MeshInstance3D) -> bool:
		var far := other.global_position.distance_to(from)
		return far > 4.0 and far < 16.0)
	for i in near.size():
		if near.is_empty():
			break
		var next: MeshInstance3D = _pick(near)
		near.erase(next)
		var off := atan2(next.global_position.z - from.z, next.global_position.x - from.x)
		var start := _hold(wood, _glide_top(wood), off)
		var end := _hold(next, _rng.randf_range(1.2, 1.7), off + PI)
		if start.is_empty() or end.is_empty() or end["at"].y > start["at"].y - 1.0:
			continue
		if _haunts.sees(start["at"] + start["out"], end["at"] + end["out"]) and _haunts.is_open_air(_glide_line(start["at"], end["at"])):
			return {"off": off, "wood": next, "turn": off + PI, "to": end}
	return {}


## It dives first, then flattens out, and swings upward to land on its feet.
static func _glide_line(from: Vector3, to: Vector3) -> PackedVector3Array:
	var line := PackedVector3Array()
	for k in 25:
		var t := k / 24.0
		var fall := 1.0 - (1.0 - t) * (1.0 - t) + 0.2 * sin(PI * t)
		line.append(Vector3(lerpf(from.x, to.x, t), lerpf(from.y, to.y, fall), lerpf(from.z, to.z, t)))
	return line


func _glide_top(wood: MeshInstance3D) -> float:
	return minf(GLIDE_TOP, _haunts.bare_height(wood) - 0.4)


## Drifts down the stream with its head out, and climbs onto the bank now and then.
func _plan_swim() -> void:
	_ground = Haunts.ground_of(_homes[0])
	var share := _rng.randf()
	var level: float = _haunts.map.streams[0].level - height * 0.42
	var at_share := func(where: float) -> Vector3:
		var point := _haunts.along_stream(_ground, clampf(where, 0.0, 0.999))
		return Vector3(point.x, level, point.y)
	for i in 9:
		_at = at_share.call(share)
		if not _at.is_finite():
			return
		if not _haunts.is_shut(Haunts.flat(_at)):
			break
		share = _rng.randf()
	var is_first := true
	while _is_time_left():
		var next := clampf(share + _rng.randf_range(0.12, 0.4) * (1.0 if _rng.randf() < 0.5 else -1.0), 0.02, 0.98)
		var points := PackedVector2Array()
		var reached := share
		for i in 25:
			var point := Haunts.flat(at_share.call(lerpf(share, next, i / 24.0)))
			if _haunts.is_shut(point):
				break
			points.append(point)
			reached = lerpf(share, next, i / 24.0)
		if points.size() < 4:
			# It turns round in front of the gate.
			_stay(1.0, &"swim")
			continue
		next = reached
		points = Haunts._round_off(points)
		var line := PackedVector3Array()
		for point in points:
			line.append(Vector3(point.x, level, point.y))
		var swim := _follow(line, 1.3)
		swim.act = &"swim"
		if is_first and _now > 5.0:
			swim.size = Vector2(0.1, 1.0)
		is_first = false
		share = next
		var bank := Vector2.INF
		for i in 12:
			var way := Vector2.from_angle(_rng.randf() * TAU)
			var point := Haunts.flat(_at) + way * _rng.randf_range(3.0, 4.2)
			if _haunts.map.streams[0].distance(point) > 0.9 and _haunts.is_walkable(point, _ground):
				bank = point
				break
		if not bank.is_finite():
			continue
		var water := _at
		_follow(_onto_bank(water, bank), 1.1)
		_grid = _haunts.paths_around(bank, 5.0, _ground)
		for i in _rng.randi_range(2, 4):
			_stay(_rest_time(), _act())
			_go_to(bank + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.0, 4.0))
		_go_to(bank)
		var back := _onto_bank(water, bank)
		back.reverse()
		_follow(back, 1.4)
	if _end < 18.0 * _seconds - 1.0:
		_follow(PackedVector3Array([_at, _at + Vector3(0.6, -0.8, 0.6)]), 0.8).size = Vector2(1.0, 0.1)


## Slides or walks a little way at a time, with long rests, and never far from where it began.
func _plan_crawl() -> void:
	var haunt: String = _homes[number % _homes.size()]
	_ground = Haunts.ground_of(haunt)
	var home := _haunts.open_ground(haunt, _rng)
	if not home.is_finite():
		return
	var reach_out: float = kind["range"]
	_grid = _haunts.paths_around(home, reach_out + 1.5, _ground)
	_at = _haunts.map.on_ground(home)
	_facing = _toward(Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU), _haunts.slope(_at))
	_stay(2.0, &"look").size = Vector2(0.05, 1.0)
	while _is_time_left():
		_stay(_rest_time(), _act())
		for i in 8:
			var point := home + Vector2.from_angle(_rng.randf() * TAU) * reach_out * sqrt(_rng.randf_range(0.1, 1.0))
			# It cannot turn on the spot, so it goes on more or less ahead.
			var way := (_haunts.map.on_ground(point) - _at).normalized()
			if point.distance_to(Haunts.flat(_at)) > minf(1.0, reach_out * 0.4) and (way.dot(-_facing.z) > -0.2 or i > 5) and not _haunts.is_thick(point) and _is_damp(point, haunt) and _haunts.is_walkable(point, _ground) and _go_to(point):
				break
	_stay(2.0, &"look").size = Vector2(1.0, 0.05)


## Works its way up the stream, holds still in the current, and lets itself fall back.
func _plan_run() -> void:
	_ground = Haunts.ground_of(_homes[0])
	var water := _haunts.stream_line(_ground)
	if water.size() < 12:
		return
	var walks: bool = kind.get("bed", false)
	var family: int = kind.get("count", 1)
	# Each keeps to a lane of its own.
	var lane := (0.62 if number % 2 else -0.62) * _haunts.map.streams[0].width if walks else ((number + 0.5) / family - 0.5) * 1.1 * _haunts.map.streams[0].width
	var place := func(i: int) -> Vector3:
		var way := (water[mini(i + 1, water.size() - 1)] - water[maxi(i - 1, 0)]).normalized()
		var spot := water[i] + way.orthogonal() * lane
		return Vector3(spot.x, _haunts.map.height_at(spot.x, spot.y) if walks else _haunts.map.streams[0].level - height * 0.80, spot.y)
	var i := _rng.randi_range(3, water.size() - 4)
	_at = place.call(i)
	_facing = _toward(place.call(i - 1) - _at)
	_stay(2.0, &"look").size = Vector2(0.05, 1.0)
	while _is_time_left():
		_stay(_rest_time(), _act())
		# The first point of the line is where the water comes from.
		var goes_up := i > 6 and _rng.randf() < 0.55
		var next := clampi(i - _rng.randi_range(2, 6) if goes_up else i + _rng.randi_range(2, 5), 2, water.size() - 3)
		if next == i:
			continue
		var line := PackedVector2Array()
		for k in absi(next - i) + 1:
			line.append(Haunts.flat(place.call(i + k * signi(next - i))))
		line = Haunts._round_off(Haunts._round_off(line))
		var path := PackedVector3Array()
		for point in line:
			path.append(Vector3(point.x, _haunts.map.height_at(point.x, point.y) if walks else _at.y, point.y))
		path[0] = _at
		var leg := _follow(path, float(kind["pace"]) * (1.0 if goes_up or walks else 0.6))
		if not goes_up and not walks:
			leg.is_backing = true
			leg.face = leg.face * Basis(Vector3.UP, PI)
			_facing = leg.face
		i = next
	_stay(2.0, &"look").size = Vector2(1.0, 0.05)


## Swims about in open water, or goes over its bottom. Those of one family keep together.
func _plan_cruise() -> void:
	var haunt := _homes[0]
	var on_bed: bool = kind.get("bed", false)
	var pace: float = kind["pace"]
	var family: int = kind.get("count", 1)
	var together := RandomNumberGenerator.new()
	together.seed = hash("%s %s %d" % [id, haunt, Session.garden.market.nights])
	var home := Vector2.INF
	var least := height * 0.9 + 0.10
	# In the deepest water that there is, but where it can be seen from a dry place.
	for share: float in [1.0, 0.85, 0.7]:
		home = _haunts.in_water(haunt, together, least * share, maxf(least * 2.2, 1.0))
		if home.is_finite():
			least *= share
			break
	if not home.is_finite():
		return
	var most := maxf(least * 3.0, 1.6)
	var place := func(point: Vector2) -> Vector3:
		var bed := _haunts.map.height_at(point.x, point.y)
		if on_bed:
			return Vector3(point.x, bed, point.y)
		var level := _haunts.surface(haunt)
		return Vector3(point.x, clampf((bed + level - height) * 0.5 + float(kind.get("deep", 0.0)), bed + 0.03, maxf(level - height * 0.85, bed + 0.03)), point.y)
	var start := _haunts.in_water(haunt, _rng, least, most, home, 0.7 + 0.45 * family)
	_at = place.call(start if start.is_finite() else home)
	_facing = Basis(Vector3.UP, _rng.randf() * TAU)
	if on_bed:
		_facing = _toward(-_facing.z, _haunts.slope(_at))
	_stay(2.0, &"look").size = Vector2(0.05, 1.0)
	var reach_out := 2.4 if on_bed else 7.0
	while _is_time_left():
		_stay(_rest_time(), _act())
		if pace == 0.0:
			continue
		for i in 18:
			# After a few tries it makes do with a shorter way and a sharper turn.
			var near := home if i < 6 else Haunts.flat(_at)
			var to := _haunts.in_water(haunt, _rng, least, most, near, reach_out * (1.0 if i < 6 else 1.2 - 0.05 * i))
			if not to.is_finite() or to.distance_to(Haunts.flat(_at)) < minf(0.6, pace * 6.0):
				continue
			var from := Haunts.flat(_at)
			var far := from.distance_to(to)
			if far > pace * 40.0:
				to = from.lerp(to, pace * 40.0 / far)
				far = pace * 40.0
			# It sets off the way it looks, and comes round to where it is going.
			var ahead := Vector2(-_facing.z.x, -_facing.z.z).normalized() if not kind.get("sideways", false) else from.direction_to(to)
			ahead = Vector2.from_angle(lerp_angle(ahead.angle(), from.angle_to_point(to), i / 20.0))
			var line := PackedVector3Array()
			var is_free := true
			for k in 17:
				var t := k / 16.0
				var point := from.bezier_interpolate(from + ahead * far * 0.35, from.lerp(to, 0.6), to, t)
				is_free = is_free and _haunts.is_wet(point, haunt, least * 0.9, most * 1.3)
				line.append(place.call(point))
			if not is_free:
				continue
			var leg := _follow(line, pace)
			if not on_bed:
				leg.act = &"swim"
				_facing = _toward(line[-1] - line[-3])
				leg.face = _facing
			break
	_stay(2.0, &"look").size = Vector2(1.0, 0.05)


## Goes about in the rock pool where the tide has left it.
func _plan_pool() -> void:
	var middle := _haunts.map.on_ground(Market.GROUNDS.SEASIDE.SPOTS["pool/%d" % _pool][1])
	var low := middle + Vector3.UP * (float(POOL.floor) + float(kind.get("swims", 0.0)))
	var room: float = float(POOL.wide) - maxf(height * 0.9, 0.16)
	var family: int = kind.get("count", 1)
	var turn := _rng.randf() * TAU
	var spot := func(share: float) -> Vector3:
		var out := Vector2.from_angle(turn + number * TAU / family + _rng.randf_range(-0.9, 0.9)) * room * share
		return low + Vector3(out.x, 0, out.y)
	_at = spot.call(0.1 if family == 1 else 0.7)
	_facing = Basis(Vector3.UP, _rng.randf() * TAU)
	_stay(2.0, &"look").size = Vector2(0.05, 1.0)
	while _is_time_left():
		_stay(_rest_time(), _act())
		if float(kind["pace"]) == 0.0:
			continue
		turn += _rng.randf_range(-1.6, 1.6)
		var to: Vector3 = spot.call(_rng.randf_range(0.2, 1.0))
		var far := _at.distance_to(to)
		if far < 0.08:
			continue
		# The slow ones only get a part of the way before they rest again.
		to = _at.lerp(to, minf(1.0, float(kind["pace"]) * 25.0 / far))
		var line := PackedVector3Array()
		for k in 7:
			line.append(_at.lerp(to, k / 6.0))
		var leg := _follow(line, kind["pace"])
		leg.act = &"swim"
		_facing = _toward(-_facing.z)
		leg.face = _facing
	_stay(2.0, &"look").size = Vector2(1.0, 0.05)


## Lies in the sun at the edge of the pond, and runs right over the water to the other side.
func _plan_dash() -> void:
	var pond := _haunts.map.pond
	var wide := _haunts.map.pond_radius
	var bank := func(angle: float) -> Vector2: return pond + Vector2.from_angle(angle) * (wide + 0.8)
	var stands := []
	for i in 48:
		if _haunts.is_walkable(bank.call(i * TAU / 48.0), ""):
			stands.append(i * TAU / 48.0)
	if stands.is_empty():
		return
	var angle: float = _pick(stands)
	_at = _haunts.map.on_ground(bank.call(angle))
	_facing = _toward(Vector3(pond.x - _at.x, 0, pond.y - _at.z), _haunts.slope(_at))
	_stay(2.0, &"look").size = Vector2(0.05, 1.0)
	_grid = _haunts.paths_around(pond, wide + 5.0, "")
	while _is_time_left():
		for i in _rng.randi_range(1, 3):
			_stay(_rest_time(), _act())
			for k in 6:
				var point := Haunts.flat(_at) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.0, float(kind["range"]))
				if _haunts.map.pond_distance(point) < 4.0 and _haunts.fits(point, "") and _go_to(point):
					break
		# Back to the edge, and across.
		var near := stands.duplicate()
		near.sort_custom(func(a: float, b: float) -> bool: return (bank.call(a) as Vector2).distance_to(Haunts.flat(_at)) < (bank.call(b) as Vector2).distance_to(Haunts.flat(_at)))
		if not _go_to(bank.call(near[0])):
			continue
		var from := Haunts.flat(_at)
		var far_side := stands.filter(func(a: float) -> bool: return (bank.call(a) as Vector2).distance_to(from) > wide * 0.9 and _is_way_over(from, bank.call(a)))
		if far_side.is_empty():
			continue
		var to: Vector2 = bank.call(_pick(far_side))
		_stay(1.2, &"look", _toward(_haunts.map.on_ground(to) - _at, _haunts.slope(_at)))
		var line := PackedVector3Array()
		var steps := ceili(from.distance_to(to) / 0.25)
		for i in steps + 1:
			var point := from.lerp(to, float(i) / steps)
			line.append(Vector3(point.x, maxf(_haunts.map.height_at(point.x, point.y), MapData.WATER_LEVEL + 0.03), point.y))
		var run := _follow(line, 3.6)
		run.act = &"swim"
		_facing = _toward(-_facing.z, _haunts.slope(_at))
		run.face = _facing
		for i in range(2, steps - 1, 2):
			if line[i].y < MapData.WATER_LEVEL + 0.035:
				var share := run.marks[i] / run.length()
				_splashes.append([lerpf(run.from, run.to, share), Vector3(line[i].x, MapData.WATER_LEVEL + 0.05, line[i].z), 0.32])
	_stay(2.0, &"look").size = Vector2(1.0, 0.05)


## Whether nothing stands in the pond on this way across.
func _is_way_over(from: Vector2, to: Vector2) -> bool:
	var at := func(point: Vector2) -> Vector3: return Vector3(point.x, MapData.WATER_LEVEL + 0.7, point.y)
	return _haunts.sees(at.call(from), at.call(to))


func _onto_bank(water: Vector3, bank: Vector2) -> PackedVector3Array:
	var line := PackedVector3Array()
	for i in 13:
		var point := Haunts.flat(water).lerp(bank, i / 12.0)
		line.append(Vector3(point.x, maxf(_haunts.map.height_at(point.x, point.y), water.y), point.y))
	return line


# --- Ways to spend the day: bugs ------------------------------------------------------------------

## From bloom to bloom. Some walk about on one before they open their wings again.
func _plan_flowers() -> void:
	var list: Array[Vector3] = []
	for haunt in _homes:
		var found := _haunts.landings(haunt)
		if haunt == "path":
			found.clear()
			for i in 5:
				var spot := _haunts.open_ground(haunt, _rng)
				if spot.is_finite():
					found.append(_haunts.map.on_ground(spot) + Vector3.UP * 0.02)
		if not found.is_empty():
			list = found
			if _rng.randf() < 0.6:
				break
	if list.is_empty():
		return
	var first: Vector3 = _pick(list)
	_arrive_low(first)
	while _is_time_left():
		for i in _rng.randi_range(1, 3):
			var act := _act()
			if act == &"walk":
				var middle := _at
				var line := PackedVector3Array()
				var from := _rng.randf() * TAU
				var wide := height * 0.65
				for k in 13:
					var a := from + k * 0.42
					line.append(middle + Vector3(cos(a), 0, sin(a)) * wide - Vector3(cos(from), 0, sin(from)) * wide)
				_follow(line, kind["pace"])
			else:
				_stay(_rest_time() * 0.7, act, Basis(Vector3.UP, _rng.randf() * TAU) if i else _facing)
		var next := _near(list, 6, 0.3)
		if next.is_empty():
			break
		_fly(_pick(next))
	if _end < 18.0 * _seconds - 1.0:
		_fly(_at + Vector3(_rng.randf_range(-1, 1), 0.9, _rng.randf_range(-1, 1)).normalized() * 13.0).size = Vector2(1.0, 0.05)


func _arrive_low(at: Vector3) -> void:
	_at = at + Vector3(_rng.randf_range(-1, 1), 0.7, _rng.randf_range(-1, 1)).normalized() * 11.0
	_facing = _toward(at - _at)
	_fly(at, Basis(), 0.3).size = Vector2(0.05, 1.0)


## A road of ants: out along one side of it and up a trunk, and back on the other with a piece of
## leaf overhead. All of them share one nest and one tree.
func _plan_march() -> void:
	var shared := RandomNumberGenerator.new()
	shared.seed = hash("%s %d" % [id, GardenCalendar.season_of(Session.clock.day)])
	var haunt: String = _homes[shared.randi() % _homes.size()]
	_ground = Haunts.ground_of(haunt)
	var list := _haunts.trunks_in("vanilla" if haunt == "vanilla" else "trunks")
	var road := PackedVector3Array()
	var way: Array = []
	for i in 160:
		if list.is_empty():
			return
		var wood: MeshInstance3D = list[shared.randi() % list.size()]
		var nest := Haunts.flat(wood.global_position) + Vector2.from_angle(shared.randf() * TAU) * shared.randf_range(3.0, 6.5)
		if not _haunts.fits(nest, haunt):
			continue
		var turn := (nest - Haunts.flat(wood.global_position)).angle()
		way = _bark_line(wood, 0.12, 1.9, turn, 0.5)
		if way.is_empty():
			continue
		_grid = _haunts.paths_around(nest, 8.0, _ground)
		var foot := way[0][0] as Vector3
		road = _haunts.walk(_grid, nest, Haunts.flat(_foot_of(wood, turn)))
		if road.size() > 2:
			road.append(_haunts.map.on_ground(Haunts.flat(foot + (way[1][0] as Vector3) * 0.10)))
			break
	if road.size() < 3 or way.is_empty():
		return
	_home = road[0]
	if number == 0 and not _den:
		_den = Dens.build("molehill", 1.15)
		model.get_parent().add_child(_den)
		_den.position = _home + Vector3.DOWN * 0.03
	var lane := func(side: float) -> PackedVector3Array:
		var line := PackedVector3Array()
		for i in road.size():
			var ahead := road[mini(i + 1, road.size() - 1)] - road[maxi(i - 1, 0)]
			var beside := ahead.cross(Vector3.UP).normalized() * side * (0.07 + 0.025 * sin(number * 2.3)) * (1.0 if i > 0 and i < road.size() - 1 else 0.3)
			line.append(_haunts.map.on_ground(Haunts.flat(road[i] + beside)))
		return line
	var trail := Leg.new()
	trail.line = road
	_measure(trail)
	var pace: float = kind["pace"]
	var up: PackedVector3Array = way[0]
	var outs: PackedVector3Array = way[1]
	var climb := 0.0
	for i in up.size() - 1:
		climb += up[i].distance_to(up[i + 1])
	var whole := 2.0 * (trail.length() + climb) / pace + 6.0
	# They are spread out along the whole road from the start.
	_now -= whole * number / float(kind["count"])
	_facing = _toward(road[1] - road[0])
	while _is_time_left():
		var began := _now
		_follow(lane.call(1.0), pace).size = Vector2(0.1, 1.0)
		_climb(up, outs, pace)
		_stay(_rng.randf_range(1.0, 2.0), &"look").outs = PackedVector3Array([outs[-1]])
		var down := up.duplicate()
		var under := outs.duplicate()
		down.reverse()
		under.reverse()
		_climb(down, under, pace).carries = true
		var back: PackedVector3Array = lane.call(-1.0)
		back.reverse()
		var home := _follow(back, pace)
		home.carries = true
		home.size = Vector2(1.0, 0.1)
		_now = maxf(_now, began + whole)


## Sings in one spot, then springs to the next.
func _plan_leap() -> void:
	var haunt: String = _homes[number % _homes.size()]
	_ground = Haunts.ground_of(haunt)
	var home := _haunts.open_ground(haunt, _rng)
	if not home.is_finite():
		return
	_at = _haunts.map.on_ground(home)
	_facing = Basis(Vector3.UP, _rng.randf() * TAU)
	_stay(2.0, &"look").size = Vector2(0.05, 1.0)
	while _is_time_left():
		_stay(_rest_time(), _act())
		var springs := _rng.randi_range(1, 3)
		for i in 12:
			if springs == 0:
				break
			var point := Haunts.flat(_at) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.6, 1.5)
			if point.distance_to(home) > float(kind["range"]) or not _haunts.fits(point, haunt) or not _is_damp(point, haunt):
				continue
			var to := _haunts.map.on_ground(point)
			var far := _at.distance_to(to)
			springs -= 1
			_stay(0.6, &"look", _toward(to - _at, _haunts.slope(_at)))
			var spring := _jump(to, far * 0.42, 0.28 + far * 0.18, _toward(to - _at, _haunts.slope(to)))
			if kind["group"] == Fauna.BUG:
				spring.go = Go.FLY
	_stay(2.0, &"look").size = Vector2(1.0, 0.05)


## On the bark of old trees, a little at a time.
func _plan_bark() -> void:
	var list: Array = []
	for haunt in _homes:
		list.append_array(_haunts.trunks_in(haunt))
		if not list.is_empty():
			break
	if list.is_empty():
		return
	if kind.get("stays", false):
		_keep_to_bark(list)
		return
	var wood: MeshInstance3D = _pick(list)
	_at = wood.global_position + Vector3(-wood.global_position.x, 0, -wood.global_position.z).normalized() * 9.0 + Vector3.UP * 5.0
	_facing = _toward(wood.global_position - _at)
	var is_first := true
	while _is_time_left():
		var turn := atan2(-wood.global_position.z, -wood.global_position.x) + _rng.randf_range(-1.2, 1.2)
		var up := _rng.randf_range(0.4, 0.8)
		var spot := _hold(wood, up, turn)
		if spot.is_empty():
			_now += 0.5
			continue
		var flight := _fly(spot["at"], _on_bark(Vector3.UP, spot["out"]), 0.4)
		if is_first:
			flight.size = Vector2(0.05, 1.0)
		is_first = false
		for i in _rng.randi_range(4, 7):
			_stay(_rest_time(), _act()).outs = PackedVector3Array([spot["out"]])
			var twist := _rng.randf_range(-0.5, 0.5)
			var way := _bark_line(wood, up, minf(up + _rng.randf_range(0.12, 0.4), 2.1), turn, twist)
			if way.is_empty():
				break
			_climb(way[0], way[1], kind["pace"])
			up = way[0][-1].y - wood.global_position.y
			turn += twist
			spot = {"at": way[0][-1], "out": way[1][-1]}
		wood = _pick(list.filter(func(other: MeshInstance3D) -> bool: return other.global_position.distance_to(_at) < 26.0))
	if _end < 18.0 * _seconds - 1.0:
		_fly(_at + Vector3(-_at.x, 0, -_at.z).normalized() * 9.0 + Vector3.UP * 6.0).size = Vector2(1.0, 0.05)


## Up and down one trunk all day.
func _keep_to_bark(list: Array) -> void:
	var wood: MeshInstance3D
	var turn := 0.0
	var up := 0.7
	var spot := {}
	for i in 30:
		wood = _pick(list)
		turn = _rng.randf() * TAU
		spot = _hold(wood, up, turn)
		if not spot.is_empty():
			break
	if spot.is_empty():
		return
	_at = spot["at"]
	_facing = _on_bark(Vector3.UP, spot["out"])
	var first := _stay(2.0, &"look")
	first.size = Vector2(0.05, 1.0)
	first.outs = PackedVector3Array([spot["out"]])
	while _is_time_left():
		_stay(_rest_time(), _act()).outs = PackedVector3Array([spot["out"]])
		var twist := _rng.randf_range(-0.7, 0.7)
		var goal := clampf(up + _rng.randf_range(-0.5, 0.5), 0.45, 1.9)
		var way := _bark_line(wood, up, goal, turn, twist)
		if way.is_empty() or absf(goal - up) < 0.08:
			continue
		_climb(way[0], way[1], kind["pace"])
		up = goal
		turn += twist
		spot = {"at": way[0][-1], "out": way[1][-1]}
	var last := _stay(2.0, &"look")
	last.outs = PackedVector3Array([spot["out"]])
	last.size = Vector2(1.0, 0.05)


## Rolls its ball backward with its hind legs, and stops to look where it is going.
func _plan_roll() -> void:
	var haunt: String = _homes[number % _homes.size()]
	_ground = Haunts.ground_of(haunt)
	var home := _haunts.open_ground(haunt, _rng)
	if not home.is_finite():
		return
	_grid = _haunts.paths_around(home, float(kind["range"]) + 1.0, _ground)
	_at = _haunts.map.on_ground(home)
	_facing = Basis(Vector3.UP, _rng.randf() * TAU)
	_stay(2.0, &"look").size = Vector2(0.05, 1.0)
	var rolled := 0.0
	while _is_time_left():
		var to := home + Vector2.from_angle(_rng.randf() * TAU) * float(kind["range"]) * sqrt(_rng.randf())
		if to.distance_to(Haunts.flat(_at)) < 1.2 or not _haunts.is_walkable(to, _ground) or not _go_to(to):
			_now += 0.05
			continue
		var leg := legs[-1]
		leg.is_backing = true
		leg.rolled = rolled
		leg.face = leg.face * Basis(Vector3.UP, PI)
		_facing = leg.face
		rolled += leg.length()
		_stay(_rest_time(), &"look").rolled = rolled
	_stay(2.0, &"look").size = Vector2(1.0, 0.05)
	legs[-1].rolled = rolled


## Up one tall stem and down again, then on foot to the next.
func _plan_stems() -> void:
	var tips := _haunts.landings(_homes[0])
	if tips.is_empty():
		return
	var tip: Vector3 = tips[(_rng.randi() / 2 * 2 + number) % tips.size()]
	var tall := 0.95
	var hold := func(top: Vector3, share: float, turn: float) -> Vector3:
		var foot := _haunts.map.on_ground(Haunts.flat(top))
		return foot.lerp(top - Vector3.UP * 0.25, share) + Vector3(cos(turn), 0, sin(turn)) * 0.03
	var turn := _rng.randf() * TAU
	var up := tall
	_at = hold.call(tip, up, turn)
	var out := Vector3(cos(turn), 0, sin(turn))
	_facing = _on_bark(Vector3.UP, out)
	var first := _stay(3.0, &"sway")
	first.size = Vector2(0.05, 1.0)
	first.outs = PackedVector3Array([out])
	while _is_time_left():
		for i in _rng.randi_range(2, 4):
			_stay(_rest_time(), _act()).outs = PackedVector3Array([out])
			var goal := _rng.randf_range(0.62, tall)
			if absf(goal - up) > 0.12:
				_climb(PackedVector3Array([_at, hold.call(tip, goal, turn)]), PackedVector3Array([out, out]), kind["pace"])
				up = goal
		var near := _near(tips, 3, 0.2).filter(func(at: Vector3) -> bool: return at.distance_to(tip) > 0.2 and at.distance_to(tip) < 3.0)
		if near.is_empty():
			continue
		var next: Vector3 = _pick(near)
		_climb(PackedVector3Array([_at, hold.call(tip, 0.10, turn)]), PackedVector3Array([out, out]), kind["pace"])
		var to := Haunts.flat(next)
		var from := Haunts.flat(_at)
		var line := PackedVector3Array()
		for i in 11:
			line.append(_haunts.map.on_ground(from.lerp(to, i / 10.0)))
		turn = atan2(from.y - to.y, from.x - to.x)
		out = Vector3(cos(turn), 0, sin(turn))
		line[-1] += out * 0.12
		_follow(line, kind["pace"])
		tip = next
		up = _rng.randf_range(0.7, tall)
		_climb(PackedVector3Array([_at, hold.call(tip, 0.16, turn), hold.call(tip, up, turn)]), PackedVector3Array([out, out, out]), kind["pace"])
	var last := _stay(2.0, &"look")
	last.outs = PackedVector3Array([out])
	last.size = Vector2(1.0, 0.05)


# --- Where it is ----------------------------------------------------------------------------------

func at(hour: float, delta := -1.0) -> Vector3:
	var seconds := (hour - DayClock.DAY_START_HOUR) * _seconds
	var spot := _pose_at(seconds)
	if delta < 0.0:
		return Vector3.INF if spot.is_empty() else spot["at"]
	_raise(seconds)
	_ripple(seconds)
	is_here = not spot.is_empty()
	body.visible = is_here
	if not is_here:
		return Vector3.INF
	body.transform = Transform3D((spot["basis"] as Basis).scaled_local(Vector3.ONE * float(spot["size"])), spot["at"])
	var leg: Leg = spot["leg"]
	var above := body.position.y - _haunts.map.height_at(body.position.x, body.position.z)
	if above < STEP_REACH:
		body.position.y += _haunts.step_up(body.position) * (1.0 - maxf(above, 0.0) / STEP_REACH)
	model.act = leg.act
	model.time = seconds
	model.since = seconds - leg.from
	# Travel through the air must not keep cycling the feet.
	model.speed = 0.0 if leg.go == Go.FLY else spot["speed"]
	model.flying = 1.0 if leg.go == Go.FLY else 0.0
	if bird and leg.go == Go.FLY:
		model.landing = 1.0 - smoothstep(0.12, 0.55, leg.to - seconds)
	model.beating = spot.get("beating", 1.0)
	model.pitch = spot.get("pitch", 0.0)
	model.sidestep = leg.sidestep if leg.go == Go.WALK else 0.0
	model.is_climbing = not leg.outs.is_empty()
	var jumping: bool = leg.go == Go.HOP or (leg.go == Go.FLY and kind.get("leaps", false))
	model.leap = clampf((seconds - leg.from) / maxf(leg.to - leg.from, 0.01), 0.0, 1.0) if jumping else -1.0
	model.rolled = spot.get("rolled", leg.rolled)
	model.is_diving = leg.dives
	model.is_carrying = leg.carries
	return spot["at"]


## Rings run out over the water from where it went in.
func _ripple(seconds: float) -> void:
	if _splashes.is_empty():
		return
	while _rings.size() < RINGS:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.96
		torus.outer_radius = 1.0
		torus.rings = 28
		torus.ring_segments = 5
		var ring := Paint.part(model.get_parent(), torus, Color("e4faf6"))
		ring.material_override = Paint.toon(Color("e4faf6"), Color("9fdcd6"), 0.3)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rings.append(ring)
	var shown := 0
	# The newest first.
	for i in range(_splashes.size() - 1, -1, -1):
		var splash: Array = _splashes[i]
		var since := seconds - float(splash[0])
		if since < 0.0 or since > SPLASH or shown >= RINGS:
			continue
		var share := since / SPLASH
		_rings[shown].visible = true
		_rings[shown].position = splash[1]
		var wide := float(splash[2]) * (0.25 + 1.3 * sqrt(share))
		_rings[shown].scale = Vector3(wide, wide * 0.5 * (1.0 - share) + 0.01, wide)
		shown += 1
	for i in range(shown, _rings.size()):
		_rings[i].visible = false


## Bends the skeleton. Only worth it for one that somebody can see.
func move(delta: float, eyes: Vector3) -> void:
	if not is_here or not _shown.is_on_screen():
		return
	model.gaze = _watch(eyes)
	model.animate(delta)


## It keeps an eye on whoever comes close.
func _watch(eyes: Vector3) -> Vector2:
	if not eyes.is_finite() or model.speed > 0.05 or model.flying > 0.5 or kind["group"] == Fauna.BUG:
		return Vector2.ZERO
	var local := body.global_transform.affine_inverse() * eyes - Vector3.UP * height * 0.8
	var far := local.length()
	if far > 7.0 or (model.act in [&"eat", &"dig", &"probe", &"drum", &"fish"] and far > 3.5):
		return Vector2.ZERO
	var most := 1.9 if bird else 0.8
	var yaw := atan2(-local.x, -local.z)
	return Vector2(clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.5, 0.5), yaw) if absf(yaw) < most else Vector2.ZERO


func _find_leg(seconds: float) -> Leg:
	if legs.is_empty() or seconds < legs[0].from or seconds > legs[-1].to:
		return null
	if _last < legs.size() and legs[_last].from <= seconds and seconds <= legs[_last].to:
		return legs[_last]
	var low := 0
	var high := legs.size() - 1
	while low < high:
		var middle := (low + high + 1) / 2
		if legs[middle].from <= seconds:
			low = middle
		else:
			high = middle - 1
	_last = low
	# Between two legs it is under the ground.
	return legs[low] if seconds <= legs[low].to + 0.001 else null


func _pose_at(seconds: float) -> Dictionary:
	var leg := _find_leg(seconds)
	if leg == null:
		return {}
	var since := seconds - leg.from
	var share := clampf(since / maxf(leg.to - leg.from, 0.001), 0.0, 1.0)
	var size := lerpf(leg.size.x, leg.size.y, smoothstep(0.0, 1.0, share if leg.to - leg.from < 4.0 else (minf(since, 2.0) if leg.size.x < 1.0 else maxf(since - (leg.to - leg.from) + 2.0, 0.0)) / 2.0))
	if leg.go == Go.REST:
		var turned := smoothstep(0.0, 1.0, minf(since / TURN_TIME, 1.0))
		return {"at": leg.line[0], "basis": _ease(leg.before, leg.face, turned), "leg": leg, "size": size, "speed": 0.35 if turned > 0.05 and turned < 0.95 and leg.before.z.dot(leg.face.z) < 0.9 and not leg.outs else 0.0}
	if leg.go == Go.FLY and bird:
		return _in_flight(leg, since, share, size)
	# Soft starts and stops.
	var eased := lerpf(share, smoothstep(0.0, 1.0, share), 0.35)
	var along := eased * leg.length()
	# Derivative of the eased path fraction, for distance-driven strides.
	var pace_factor := 0.65 + 2.1 * share * (1.0 - share)
	var spot := _point(leg, along)
	var ahead := _point(leg, along + 0.18) - _point(leg, along - 0.18)
	var facing := leg.face
	if leg.go == Go.WALK or (leg.go == Go.FLY and not bird):
		facing = _toward(ahead, Vector3.UP if bird or leg.go == Go.FLY or leg.act == &"swim" else _haunts.slope(spot))
		if leg.is_backing:
			facing = facing * Basis(Vector3.UP, PI)
		elif leg.sidestep != 0.0:
			facing = facing * Basis(Vector3.UP, PI * 0.5 * leg.sidestep)
	elif leg.go == Go.CLIMB:
		var out := _out(leg, along)
		facing = _facing_bark(out) if bird else _on_bark(-ahead if leg.is_backing else ahead, out)
	facing = _ease(leg.before, facing, smoothstep(0.0, 1.0, since / 0.35))
	if leg.go == Go.FLY:
		facing = _ease(facing, leg.face, smoothstep(0.85, 1.0, share))
		if kind.has("glides"):
			facing = _ease(leg.before, facing, smoothstep(0.0, 0.12, share))
	return {"at": spot, "basis": facing, "leg": leg, "size": size, "speed": pace_factor * leg.length() / maxf(leg.to - leg.from, 0.01) * (-1.0 if leg.is_backing else 1.0), "pitch": 0.0, "beating": 1.0, "rolled": leg.rolled + (along if leg.is_backing else 0.0)}


func _in_flight(leg: Leg, since: float, share: float, size: float) -> Dictionary:
	# Slow off the perch and slow onto the next.
	var whole := leg.to - leg.from
	var lead := minf(1.2 / whole, 0.35)
	var gone := (share * share / (2.0 * lead) if share < lead else share - lead / 2.0 if share < 1.0 - lead else 1.0 - lead - (1.0 - share) * (1.0 - share) / (2.0 * lead)) / (1.0 - lead)
	if leg.dives:
		# Faster and faster.
		gone = lerpf(share, share * share, 0.75)
	var along := gone * leg.length()
	var spot := _point(leg, along)
	var way := (_point(leg, along + 0.5) - _point(leg, along - 0.5)).normalized()
	var next := _point(leg, along + 2.5) - _point(leg, along + 1.5)
	var level := Vector3(way.x, 0, way.z)
	if level.length() < 0.05:
		level = -leg.face.z
	var bank := 0.0
	if along + 2.5 < leg.length() and Vector2(next.x, next.z).length() > 0.05:
		bank = clampf(-level.signed_angle_to(Vector3(next.x, 0, next.z), Vector3.UP) * (3.2 if not leg.glides else 4.0), -0.65, 0.65)
	var facing := _toward(level) * Basis(Vector3.BACK, -bank)
	facing = _ease(leg.before, facing, smoothstep(0.0, 1.0, since / 0.5))
	facing = _ease(facing, leg.face, smoothstep(whole - 0.55, whole, since))
	var pitch := asin(clampf(way.y, -1.0, 1.0)) * 0.7
	if leg.dives:
		return {"at": spot, "basis": _ease(leg.before, leg.face, smoothstep(0.0, 0.3, since)), "leg": leg, "size": size, "speed": 0.0, "pitch": asin(clampf(way.y, -1.0, 1.0)), "beating": 0.0}
	# Rear up to brake.
	pitch += 0.55 * smoothstep(whole - 1.0, whole - 0.2, since)
	var effort := maxf(1.0 - smoothstep(1.0, 2.2, since), smoothstep(whole - 1.2, whole - 0.7, since))
	effort = maxf(effort, smoothstep(0.06, 0.22, way.y) if not leg.glides else 0.0)
	var easy := 0.0
	if not leg.glides:
		easy = smoothstep(-0.3, 0.3, sin(since * (5.0 if kind.get("bounding", false) else 1.7) + 1.0)) if bool(kind.get("bounding", false)) or bool(kind.get("is_large", false)) else 1.0
		if kind.get("trails", false):
			easy = 0.9
	return {"at": spot, "basis": facing, "leg": leg, "size": size, "speed": 0.0, "pitch": pitch, "beating": maxf(effort, easy)}


static func _ease(a: Basis, b: Basis, share: float) -> Basis:
	return Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), clampf(share, 0.0, 1.0)))


static func _spot_on(leg: Leg, along: float) -> Vector2:
	var i := clampi(leg.marks.bsearch(along) - 1, 0, maxi(leg.marks.size() - 2, 0))
	var gap := leg.marks[i + 1] - leg.marks[i]
	return Vector2(i, clampf((along - leg.marks[i]) / gap, 0.0, 1.0) if gap > 0.0 else 0.0)


static func _point(leg: Leg, along: float) -> Vector3:
	var on := _spot_on(leg, along)
	return leg.line[int(on.x)].lerp(leg.line[int(on.x) + 1], on.y)


static func _out(leg: Leg, along: float) -> Vector3:
	var on := _spot_on(leg, along)
	return leg.outs[int(on.x)].slerp(leg.outs[int(on.x) + 1], on.y).normalized()


func leave() -> void:
	body.queue_free()
	for ring in _rings:
		ring.queue_free()
	if _den:
		_den.queue_free()
