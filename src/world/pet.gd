class_name Pet
extends Node3D
## An animal who keeps the gardeners company. The host's game decides where it goes and passes it on,
## so everybody sees the same animal. It walks where its gnome has walked, which keeps it off walls
## and out of the beds, and picks a dry spot close by to rest. Zen, Junior, Pebble, Hazel and Puddle
## each have habits of their own.

enum Mode { REST, STROLL, TRAIL, LEAD, NEST, LEAVE }

const NEAR := 2.1
## Farther off than this, or through a door, it has found a way of its own.
const LOST := 17.0
const CRUMB := 0.45
const MOST_CRUMBS := 70
const REACH := 1.9
const PET_SECONDS := 3.2
const STRETCH_SECONDS := 1.5
const STEP := 0.4
## One answer is enough for somebody who keeps waving.
const HUSH_SECONDS := 3.0
## The squares of the map that a longer way is planned on.
const CELL := 0.5
## The longest way round the beds back to its gnome, where that ends, and how far it keeps from their edges.
const LONGEST_WALK := 17.0
const BY_ITS_GNOME := 1.3
const BERTH := 0.34
## How much room two animals leave each other.
const ELBOW_ROOM := 1.15
## The places made for the animals. Nobody else lies down there.
const NESTS: Array[String] = ["willow_basket", "dog_cushion", "flowerpot_hide", "hollow_stump", "reed_nest"]
## It goes to its own place when that is this close to its gnome, and stays there until the gnome is
## farther off than the leash.
const NEST_REACH := 7.5
const NEST_LEASH := 10.0
## Seconds before it wants to go there again.
const NEST_WAIT := 50.0

## The name in Market.COMPANIONS.
var id := ""
var model: PetModel
## It gets up and comes along once its gnome is this far away.
var leash := 3.7
var size := 1.0
var half_length := 0.36
## Seconds without a move from its gnome before it lies down, and before it falls asleep.
var lie_after := 26.0
var sleep_after := 55.0
## How fast it strolls, comes along, trots after its gnome and runs to catch up.
var paces: Array[float] = [1.35, 1.6, 3.9, 6.6]
## Where its eyes are, for looking at things.
var eyes_at := Vector3(0.0, 0.95, -0.4)
## Which side of a gnome it likes best: -1 left, 1 right.
var side := -1.0
## A camera this close would look through it.
var too_close := 0.62
## The kind of piece that is its own place to lie, and where it lies on that.
var nest_kind := ""
var nest_spot := Vector3.ZERO
## How close it comes to a turn on its way before it goes on to the next one.
var cuts_corners := 0.35
## Farther off than this it simply turns up beside its gnome.
var lost_at := LOST
## Fast runners can close a long gap and retry a blocked route before reappearing.
var can_sprint := false
var _retry_in := 0.0
var _misses := 0
## How high above the ground it needs an open way.
var needs_open: Array[float] = [0.42, 0.95]
## How it lies in its nest, turned from the front of it.
var nest_turn := PI
## How far in front of its nest it goes in and out, or 0 where every side is open.
var nest_door := 0.0
## How it waits to be met.
var waits_in := PetModel.Pose.SIT
## The other animals, whom it leaves some room.
var others: Array[Pet] = []
## The player it keeps company: whoever last waved to it or stroked it.
var friend := Session.HOST_ID
## Something it looks at instead of its gnome, or infinity.
var stare_at := Vector3.INF

var _mode := Mode.REST
var _is_here := false
var _trails: Dictionary[int, Array] = {}
var _path: Array[Vector3] = []
var _left := 0.0
var _calm := 0.0
var _pet_left := 0.0
var _petter := 0
var _hush := 0.0
## Whom its path leads to.
var _follows := 0
var _speed := 0.0
var _stuck := 0.0
var _slope := 0.0
var _look_again := 0.0
var _glance := 0.0
var _turn_to := NAN
var _nest_id := 0
var _nest_at := Vector3.INF
var _nest_yaw := 0.0
## Whether its place is in front of the hearth.
var _is_by_fire := false
var _nest_wait := 15.0
var _friend_at := Vector3.INF
var _was_at: Dictionary[int, Vector3] = {}
var _state := {}
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	add_child(model)
	model.scale = Vector3.ONE * size
	rest()


## Something to say when somebody calls, and while being stroked.
func _answer() -> void:
	pass


func _enjoy() -> void:
	pass


## What to do next, after sitting around for a while.
func _find_something(gnome: Gnome, map: MapData) -> void:
	_stroll(gnome, map)


## Arriving beside its gnome after a walk.
func _arrive(gnome: Gnome, map: MapData) -> void:
	_stroll(gnome, map)


## A chance to help while it rests beside its gnome. Returns whether it has something to do.
func _notice(_gnome: Gnome, _map: MapData, _delta: float) -> bool:
	return false


## One step of showing its gnome the way.
func _lead(gnome: Gnome, map: MapData, _away: float, _delta: float) -> void:
	_set_off(gnome, map)


## How far its gnome may go before it gets up.
func _leash_now() -> float:
	return leash


## Poses that end once somebody strokes it.
func _is_busy() -> bool:
	return model.pose in [PetModel.Pose.STAND, PetModel.Pose.GROOM, PetModel.Pose.STRETCH, PetModel.Pose.SNIFF, PetModel.Pose.BOW, PetModel.Pose.SHAKE]


## What every computer adds: noises, and how glad it looks.
func _express(_delta: float) -> void:
	pass


## Out of sight, until there is somebody to keep company.
func rest() -> void:
	hide()
	_is_here = false
	_state = {}
	_retry_in = 0.0
	_misses = 0
	_trails.clear()
	_was_at.clear()
	_path.clear()
	_mode = Mode.REST
	_pet_left = 0.0
	_calm = 0.0
	_turn_to = NAN
	stare_at = Vector3.INF
	_nest_at = Vector3.INF
	_nest_wait = 15.0


## Somebody waved, so it comes over.
func call_over(id: int) -> void:
	friend = id
	if not visible:
		return
	if _mode == Mode.NEST:
		_mode = Mode.REST
	if _mode == Mode.REST:
		_calm = 0.0
		_left = 0.0
	if _is_shut_in():
		# It has to find its way out first.
		_settle(PetModel.Pose.STRETCH, STRETCH_SECONDS)
	else:
		_nest_at = Vector3.INF
	_nest_wait = NEST_WAIT
	_glance = 3.0
	if _hush <= 0.0:
		_hush = HUSH_SECONDS
		_answer()


## Everybody sees this, and the host's animal also remembers who it was.
func stroke(id: int) -> void:
	_petter = id
	_pet_left = PET_SECONDS
	friend = id
	_enjoy()


## Whether it is still enjoying the last one.
func is_petted() -> bool:
	return _pet_left > 0.8


## What the host passes on.
func state() -> Dictionary:
	return {"position": position, "yaw": rotation.y, "pose": model.pose, "speed": _speed, "stare": stare_at}


## Guests follow the host's animal.
func follow_state(told: Dictionary) -> void:
	_state = told


func shadow(gnomes: Dictionary[int, Gnome], delta: float) -> void:
	if _state.is_empty():
		hide()
		return
	var to: Vector3 = _state.position
	if not visible or position.distance_to(to) > 5.0:
		position = to
		rotation.y = _state.yaw
		model.pose = _state.pose
		model.snap()
		show()
	var follow := 1.0 - exp(-10.0 * delta)
	position = position.lerp(to, follow)
	rotation.y = lerp_angle(rotation.y, _state.yaw, follow)
	_speed = _state.speed
	stare_at = _state.get("stare", Vector3.INF)
	model.pose = _state.pose
	_finish(gnomes, delta)


## One step of its day, on the host's computer.
func live(gnomes: Dictionary[int, Gnome], map: MapData, delta: float, wait_at := Vector3.INF) -> void:
	if wait_at.is_finite():
		# Keep resting and accepting strokes, even when everyone goes through a door.
		if not _is_here:
			position = wait_at
			_is_here = true
			show()
		_speed = 0.0
		_calm += delta
		_left -= delta
		var pose := PetModel.Pose.SLEEP if _calm >= sleep_after else PetModel.Pose.LIE if _calm >= lie_after else waits_in
		if model.pose in [PetModel.Pose.BELLY, PetModel.Pose.TUCK] and _left > 0.0:
			pose = model.pose
		if _mode != Mode.REST or model.pose != pose:
			_settle(pose, 6.0)
		_turn(delta)
		_finish(gnomes, delta)
		return
	var gnome := _companion(gnomes)
	if not gnome:
		if _is_here:
			_speed = 0.0
			model.pose = PetModel.Pose.SLEEP
			_mode = Mode.REST
			_finish(gnomes, delta)
		return
	for id in gnomes:
		_leave_crumb(id, gnomes[id])
	var before: Vector3 = _was_at.get(gnome.peer_id, gnome.position)
	_was_at[gnome.peer_id] = gnome.position
	_friend_at = gnome.position
	var is_moving := before.distance_to(gnome.position) > 0.6 * delta
	_calm = 0.0 if is_moving else _calm + delta
	var away := _flat(position, gnome.position)
	_retry_in = maxf(0.0, _retry_in - delta)
	if away <= leash:
		_misses = 0
		_retry_in = 0.0
	var through_door := _is_indoors(position) != _is_indoors(gnome.position) if can_sprint else absf(position.y - gnome.position.y) > 5.0
	if not _is_here or away > lost_at or through_door:
		_turn_up(gnome, map)
		away = _flat(position, gnome.position)
	match _mode:
		Mode.REST:
			_stay(gnome, map, away, is_moving, delta)
		Mode.STROLL:
			if away > leash + 1.2:
				_set_off(gnome, map)
			else:
				_walk(delta, paces[0])
		Mode.LEAVE:
			_walk(delta, paces[1])
		Mode.NEST:
			_go_to_nest(gnome, map, away, delta)
		Mode.LEAD:
			_lead(gnome, map, away, delta)
		Mode.TRAIL when _follows != gnome.peer_id:
			# The old way leads to somebody else.
			_set_off(gnome, map)
		Mode.TRAIL:
			_come_along(gnome, map, away, delta)
	_finish(gnomes, delta)


## The gnome it stays with, or another one once they have gone to bed or left.
func _companion(gnomes: Dictionary[int, Gnome]) -> Gnome:
	if gnomes.has(friend) and not Session.is_in_bed(friend):
		return gnomes[friend]
	for id in gnomes:
		if not Session.is_in_bed(id):
			friend = id
			return gnomes[id]
	return null


func _leave_crumb(id: int, gnome: Gnome) -> void:
	if not _trails.has(id):
		_trails[id] = []
	var trail := _trails[id]
	if not trail.is_empty() and trail[-1].distance_to(gnome.position) < CRUMB:
		return
	if not trail.is_empty() and trail[-1].distance_to(gnome.position) > 4.0:
		# Through a door. The old trail leads nowhere now.
		trail.clear()
	trail.append(gnome.position)
	if trail.size() > MOST_CRUMBS:
		trail.pop_front()


## Appears beside its gnome, as animals do.
func _turn_up(gnome: Gnome, map: MapData) -> void:
	_misses = 0
	_retry_in = 0.0
	var spot := _spot_near(gnome, map)
	position = spot if spot.is_finite() else gnome.position + gnome.basis * Vector3(-0.9, 0.0, 0.5)
	rotation.y = _towards(gnome) + 0.5
	_is_here = true
	_nest_at = Vector3.INF
	_path.clear()
	_speed = 0.0
	_settle(PetModel.Pose.SIT, 6.0)
	model.snap()
	show()


func _settle(pose: PetModel.Pose, seconds: float) -> void:
	_mode = Mode.REST
	_path.clear()
	model.pose = pose
	_left = seconds


func _stay(gnome: Gnome, map: MapData, away: float, is_moving: bool, delta: float) -> void:
	_speed = move_toward(_speed, 0.0, 9.0 * delta)
	_left -= delta
	var is_nested := _is_in_nest()
	if is_nested and not _nest_is_there():
		_left = 0.0
		_nest_at = Vector3.INF
		is_nested = false
	_nest_wait -= delta
	var reach := NEST_LEASH if is_nested else _leash_now()
	if _pet_left > 0.0:
		# Nobody gets up in the middle of this.
		_left = maxf(_left, 2.0)
		if model.pose != PetModel.Pose.SLEEP:
			_calm = 0.0
		if _is_busy():
			model.pose = PetModel.Pose.SIT
		if away < reach + 1.0:
			_turn(delta)
			return
	if model.pose == PetModel.Pose.STRETCH:
		# It gets up early for a gnome in a hurry.
		if _left <= 0.0 or away > reach + 1.5:
			_set_off(gnome, map)
		return
	if away > reach:
		if _retry_in > 0.0:
			return
		if model.pose in [PetModel.Pose.LIE, PetModel.Pose.SLEEP] and away < maxf(7.0, reach + 0.5):
			_settle(PetModel.Pose.STRETCH, STRETCH_SECONDS)
		else:
			_set_off(gnome, map)
		return
	if away < 0.55 and is_moving:
		_stroll(gnome, map)
		return
	_turn(delta)
	if _pet_left <= 0.0 and _notice(gnome, map, delta):
		return
	if _left > 0.0:
		return
	var patience := 0.5 if SkyRig.darkness(Session.clock.hour) > 0.5 else 1.0
	if is_nested:
		_doze(patience)
		return
	if _nest_wait <= 0.0 and model.pose not in [PetModel.Pose.BELLY, PetModel.Pose.SHAKE]:
		_nest_wait = 8.0
		if (_calm > lie_after * 0.5 * patience or _dice.randf() < 0.35) and _head_for_nest(gnome, map):
			return
	if _calm > sleep_after * patience:
		_settle(PetModel.Pose.SLEEP, 6.0)
	elif _calm > lie_after * patience:
		_settle(PetModel.Pose.LIE, 8.0)
	else:
		_find_something(gnome, map)


func _is_in_nest() -> bool:
	return _nest_at.is_finite() and _flat(position, _nest_at) < 0.3


## Somebody can pack it up or move it at any time.
func _nest_is_there() -> bool:
	if _is_by_fire:
		return WinterEvening.burns(Session.garden, Place.here.id, _nest_id, Session.clock.day, Session.clock.hour) \
				and WinterEvening.warm_spots(Session.garden, _nest_id).any(func(spot: Vector3) -> bool: return _flat(spot, _nest_at) < 0.05)
	var piece: Dictionary = Session.garden.layout.pieces.get(_nest_id, {})
	return piece.get("kind") == nest_kind and _flat(_lying_on(piece), _nest_at) < 0.05 and absf(angle_difference(piece["turn"] + nest_turn, _nest_yaw)) < 0.05


## Whether it lies in a nest with only one way out. It can also have been told to stay there earlier.
func _is_shut_in() -> bool:
	if nest_door <= 0.0:
		return false
	if _is_in_nest():
		return not _is_by_fire and _nest_is_there()
	for piece_id in Session.garden.layout.pieces:
		var piece := Session.garden.layout.pieces[piece_id]
		if piece["kind"] == nest_kind and _flat(position, _lying_on(piece)) < 0.3 and absf(position.y - _lying_on(piece).y) < 1.0:
			_nest_id = piece_id
			_nest_at = _lying_on(piece)
			_nest_yaw = piece["turn"] + nest_turn
			_is_by_fire = false
			return true
	return false


func _lying_on(piece: Dictionary) -> Vector3:
	return DecorSpots.place_of(piece) + Basis(Vector3.UP, piece["turn"]) * nest_spot


## A warm place in front of a burning hearth in the cottage, near its gnome. "at" is there and "id" is the
## hearth. Empty when there is none.
func _warm_place(gnome: Gnome) -> Dictionary:
	if not _is_indoors(position):
		return {}
	for piece_id in Session.garden.layout.pieces:
		if not WinterEvening.burns(Session.garden, Place.here.id, piece_id, Session.clock.day, Session.clock.hour):
			continue
		for spot in WinterEvening.warm_spots(Session.garden, piece_id):
			if (_flat(spot, gnome.position) > 0.6 and _flat(spot, gnome.position) < NEST_REACH
					and others.all(func(other: Pet) -> bool: return not other.visible or _flat(other.position, spot) > 0.7 and _flat(other._nest_at, spot) > 0.3)):
				return {"id": piece_id, "at": spot}
	return {}


## Sets off to its own place, if that is near its gnome and there is an open way.
func _head_for_nest(gnome: Gnome, map: MapData) -> bool:
	var pieces := Session.garden.layout.pieces
	var nearest := NEST_REACH
	_nest_at = Vector3.INF
	var warm := _warm_place(gnome)
	_is_by_fire = not warm.is_empty()
	if _is_by_fire:
		_nest_id = warm["id"]
		_nest_at = warm["at"]
		# Side on, so that one flank gets the warmth.
		_nest_yaw = pieces[_nest_id]["turn"] + PI * 0.5 * (1.0 if _nest_id % 2 else -1.0)
	for piece_id in pieces:
		if _is_by_fire:
			break
		var piece := pieces[piece_id]
		if piece["kind"] != nest_kind or piece["inside"] != _is_indoors(position):
			continue
		var spot := _lying_on(piece)
		var gap := _flat(spot, gnome.position)
		if gap < nearest and gap > 0.8 and others.all(func(other: Pet) -> bool: return not other.visible or _flat(other.position, spot) > 0.9):
			nearest = gap
			_nest_id = piece_id
			_nest_at = spot
			_nest_yaw = piece["turn"] + nest_turn
	if not _nest_at.is_finite():
		return false
	_nest_at = _ground(_nest_at, _nest_at.y)
	if not _nest_at.is_finite():
		return false
	if nest_door > 0.0 and not _is_by_fire:
		# There is only one way in.
		var door := _door_of(_nest_at, _nest_yaw)
		if not door.is_finite() or not can_walk(position, door, map) or not can_walk(door, _nest_at, map):
			_nest_at = Vector3.INF
			return false
		_path.assign([door, _nest_at])
	elif can_walk(position, _nest_at, map):
		_path.assign([_nest_at])
	elif can_walk(position, gnome.position, map) and can_walk(gnome.position, _nest_at, map):
		_path.assign([gnome.position, _nest_at])
	else:
		_nest_at = Vector3.INF
		return false
	_mode = Mode.NEST
	_stuck = 0.0
	return true


## An open place in front of a nest with walls, on the side it looks out of.
func _door_of(nest: Vector3, yaw: float) -> Vector3:
	return _ground(nest + Vector3.FORWARD.rotated(Vector3.UP, yaw) * nest_door, nest.y)


func _go_to_nest(gnome: Gnome, map: MapData, away: float, delta: float) -> void:
	if away > NEST_LEASH or not _nest_is_there():
		_set_off(gnome, map)
		return
	if _pet_left > 0.0:
		_speed = move_toward(_speed, 0.0, 9.0 * delta)
		model.pose = PetModel.Pose.SIT
		return
	_walk(delta, paces[1])
	if _mode == Mode.REST and _is_in_nest():
		_settle(PetModel.Pose.SIT, 2.2)
		_turn_to = _nest_yaw


## A nap in its own place: it sits, lies down and falls asleep. It sleeps on while its gnome rests.
func _doze(patience: float) -> void:
	if model.pose != PetModel.Pose.SLEEP and absf(angle_difference(rotation.y, _nest_yaw)) > 0.2:
		# Somebody petted it from the side.
		_settle(PetModel.Pose.SIT, 1.8)
		_turn_to = _nest_yaw
		return
	match model.pose:
		PetModel.Pose.LIE:
			_settle(PetModel.Pose.SLEEP, _dice.randf_range(30.0, 50.0))
		PetModel.Pose.SLEEP when _calm < sleep_after * patience:
			_nest_wait = NEST_WAIT
			_settle(PetModel.Pose.STRETCH, STRETCH_SECONDS)
		PetModel.Pose.SLEEP:
			_left = 6.0
		_:
			_settle(PetModel.Pose.LIE, _dice.randf_range(9.0, 15.0))


## A few steps to somewhere else close by.
func _stroll(gnome: Gnome, map: MapData) -> void:
	var spot := _spot_near(gnome, map, position)
	if not spot.is_finite():
		_settle(PetModel.Pose.SIT, 4.0)
		return
	_nest_at = Vector3.INF
	_mode = Mode.STROLL
	_stuck = 0.0
	_path.assign([spot])


## Finds the way to its gnome: straight on if it is open, or else along the gnome's own steps.
func _set_off(gnome: Gnome, map: MapData) -> void:
	if _is_shut_in():
		# Out through the front before anything else.
		var door := _door_of(_nest_at, _nest_yaw)
		if door.is_finite() and can_walk(position, door, map):
			_mode = Mode.LEAVE
			_nest_at = Vector3.INF
			_stuck = 0.0
			_path.assign([door])
			return
	_mode = Mode.TRAIL
	_follows = gnome.peer_id
	_nest_at = Vector3.INF
	model.pose = PetModel.Pose.STAND
	_stuck = 0.0
	_look_again = 0.5
	_path.clear()
	if can_walk(position, gnome.position, map):
		_path.append(gnome.position)
		return
	var trail := _trails[gnome.peer_id]
	for i in range(trail.size() - 1, -1, -2):
		if _flat(position, trail[i]) < 7.0 and can_walk(position, trail[i], map):
			_path.assign(trail.slice(i))
			return
	_path.assign(_way_beside(gnome.position, map, BY_ITS_GNOME, BERTH) if _flat(position, gnome.position) < LONGEST_WALK else [])
	if not _path.is_empty():
		return
	if can_sprint and _misses < 4:
		# A jumping gnome or a busy gateway can leave no safe destination for a moment.
		_misses += 1
		_retry_in = 0.5
		_settle(PetModel.Pose.STAND, _retry_in)
		return
	# No open way from here, so it takes one that nobody else knows.
	_turn_up(gnome, map)


func _come_along(gnome: Gnome, map: MapData, away: float, delta: float) -> void:
	_look_again -= delta
	if _look_again <= 0.0:
		_look_again = 0.4
		if can_walk(position, gnome.position, map):
			_path.assign([gnome.position])
	if _path.is_empty() or _flat(_path[-1], gnome.position) > CRUMB:
		_path.append(gnome.position)
	if away < NEAR:
		_arrive(gnome, map)
		return
	var pace := paces[1] if away < NEAR + 0.6 else paces[2] if away < 5.0 else paces[3]
	if can_sprint:
		pace += 2.4 * smoothstep(5.0, 12.0, away)
	_walk(delta, pace)


func _walk(delta: float, pace: float) -> void:
	while not _path.is_empty() and _flat(position, _path[0]) < (0.12 if _path.size() == 1 else cuts_corners):
		_path.pop_front()
	if _path.is_empty():
		# It turns round to see what its gnome is up to.
		_settle(PetModel.Pose.STAND, 0.6)
		if _friend_at.is_finite():
			_turn_to = _yaw_to(_friend_at) + (0.6 if _dice.randf() < 0.5 else -0.6)
		return
	var way := _path[0] - position
	way.y = 0.0
	var yaw := atan2(-way.x, -way.z)
	var off := absf(angle_difference(rotation.y, yaw))
	rotation.y = rotate_toward(rotation.y, yaw, (4.5 + pace) * delta)
	# It turns before it hurries, and slows down for the last step.
	var wanted := pace * maxf(cos(off), 0.15)
	if _path.size() == 1:
		wanted = minf(wanted, 0.5 + 2.5 * way.length())
	if _is_in_the_way():
		wanted *= 0.4
	_speed = move_toward(_speed, wanted, 11.0 * delta)
	var step := minf(_speed * delta, way.length())
	var next := position + way.normalized() * step
	# A trail can change after it sets off. Never stop inside a bed, even for one step.
	if not _is_indoors(next) and Session.garden.layout.bed_at(MapData.square_at(next)):
		_settle(PetModel.Pose.SIT, 0.5)
		return
	position = next
	if step > 0.2 * delta:
		_misses = 0
	_stuck = _stuck + delta if step < 0.2 * delta else 0.0
	if _stuck > 1.5:
		_settle(PetModel.Pose.SIT, 4.0)
	model.pose = PetModel.Pose.STAND


## The later animal waits for the earlier one, so they don't walk through each other.
func _is_in_the_way() -> bool:
	for other in others:
		var way := other.position - position
		if other.visible and other.get_index() < get_index() and way.length() < ELBOW_ROOM and way.dot(-basis.z) > 0.0 and other._speed > 0.2:
			return true
	return false


func _towards(gnome: Gnome) -> float:
	return _yaw_to(gnome.position)


func _yaw_to(point: Vector3) -> float:
	return atan2(position.x - point.x, position.z - point.z)


## Turns on the spot, with small steps if it is up.
func _turn(delta: float) -> void:
	if is_nan(_turn_to) or model.pose in [PetModel.Pose.SLEEP, PetModel.Pose.LIE, PetModel.Pose.BELLY]:
		return
	var off := angle_difference(rotation.y, _turn_to)
	if absf(off) < 0.05:
		_turn_to = NAN
		return
	rotation.y = rotate_toward(rotation.y, _turn_to, 2.4 * delta)
	if model.pose == PetModel.Pose.STAND:
		_speed = 0.5
		_left = maxf(_left, 0.2)


## What every computer works out for itself: footing, gaze and legs.
func _finish(gnomes: Dictionary[int, Gnome], delta: float) -> void:
	var ahead := -global_basis.z * half_length
	var fore := _ground(position + ahead, position.y)
	var hind := _ground(position - ahead, position.y)
	var tilt := 0.0
	if fore.is_finite() and hind.is_finite():
		position.y = lerpf(position.y, (fore.y + hind.y) * 0.5, 1.0 - exp(-14.0 * delta))
		tilt = clampf(atan2(fore.y - hind.y, half_length * 2.0), -0.5, 0.5)
	_slope = lerpf(_slope, tilt, 1.0 - exp(-8.0 * delta))
	model.rotation.x = _slope
	_pet_left = maxf(_pet_left - delta, 0.0)
	_glance = maxf(_glance - delta, 0.0)
	_hush = maxf(_hush - delta, 0.0)
	model.bliss = 1.0 if _pet_left > 0.0 else 0.0
	model.speed = _speed / size
	model.gaze = Vector2.ZERO
	if stare_at.is_finite() and _pet_left <= 0.0:
		_gaze_at(stare_at, 60.0)
		_express(delta)
		_animate(delta)
		return
	var who: Gnome = gnomes.get(_petter if _pet_left > 0.0 else friend)
	if who and who.visible and (_glance > 0.0 or _pet_left > 0.0 or _speed < 0.2):
		var yaw := _gaze_at(who.global_position + Vector3.UP * 1.0, 7.0)
		if _pet_left > 0.0 and is_nan(_turn_to) and absf(yaw) > 0.9:
			_turn_to = wrapf(rotation.y + yaw, -PI, PI)
	_express(delta)
	_animate(delta)


## Turns its head towards a point, unless that is behind it or too far off. Returns how far round it is.
func _gaze_at(point: Vector3, reach: float) -> float:
	var face := to_local(point) - eyes_at
	var yaw := atan2(-face.x, -face.z)
	if absf(yaw) < 2.0 and face.length() < reach:
		model.gaze = Vector2(clampf(atan2(face.y, Vector2(face.x, face.z).length()), -0.35, 0.5), clampf(yaw, -1.05, 1.05))
	return yaw


func _animate(delta: float) -> void:
	model.animate(delta)
	var camera := get_viewport().get_camera_3d()
	model.visible = not camera or camera.global_position.distance_to(global_position + Vector3.UP * 0.55) > too_close


## A dry, open place within a few steps of a gnome, where they can see it. "from" is where it
## would have to walk from.
func _spot_near(gnome: Gnome, map: MapData, from := Vector3.INF) -> Vector3:
	var way_round := -side if _dice.randf() < 0.35 else side
	for reach: float in [1.75, 1.3, 2.3]:
		for angle: float in [72.0, -72.0, 48.0, -48.0, 112.0, -112.0]:
			var way := gnome.basis * Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(-way_round * angle + _dice.randf_range(-9.0, 9.0)))
			var spot := _ground(gnome.position + way * reach, gnome.position.y)
			if not spot.is_finite() or absf(spot.y - gnome.position.y) > 0.6 or not _is_comfortable(spot, map):
				continue
			if from.is_finite() and _flat(from, spot) < 0.7:
				continue
			if can_walk(gnome.position, spot, map) and (not from.is_finite() or can_walk(from, spot, map)):
				return spot
	return Vector3.INF


## Not in a bed, on a crop, in the water, half inside a wall, or on top of a friend.
func _is_comfortable(spot: Vector3, map: MapData) -> bool:
	for other in others:
		var bed: Vector3 = other.position if other._path.is_empty() else other._path[-1]
		if other.visible and _flat(bed, spot) < ELBOW_ROOM:
			return false
	for piece: Dictionary in Session.garden.layout.pieces.values():
		if piece["kind"] in NESTS and _flat(DecorSpots.place_of(piece), spot) < 1.1:
			return false
	if _is_indoors(spot):
		return _has_room(spot)
	if _is_wet(spot, map) or _is_planted(spot):
		return false
	return _has_room(spot)


func _has_room(spot: Vector3) -> bool:
	for i in 4:
		if _is_blocked(spot, spot + Vector3.FORWARD.rotated(Vector3.UP, i * PI / 2.0) * 0.6):
			return false
	return true


static func _is_planted(at: Vector3) -> bool:
	if Session.garden.layout.bed_at(MapData.square_at(at)):
		return true
	for id in Session.garden.plants:
		if _flat(MapData.spot_position(Session.garden.plants[id]["spot"]), at) < 0.6:
			return true
	return false


static func _is_wet(at: Vector3, map: MapData) -> bool:
	var point := Vector2(at.x, at.z)
	if Place.here.id == "seaside":
		for pool: int in Market.GROUNDS.SEASIDE.POOLS:
			if point.distance_to(Market.GROUNDS.SEASIDE.SPOTS["pool/%d" % pool][1]) < 1.7:
				return true
	return at.y < MapData.WATER_LEVEL + 0.03 and (map.pond_distance(point) < 0.4 or not map.is_dry(point))


## Water that it never goes into, not even on its way.
func _keeps_out(at: Vector3, map: MapData) -> bool:
	return _is_wet(at, map) or WaterDecor.is_in_pool(at)


## Walls that are there for gnomes only.
func _open_to_it() -> Array[RID]:
	return []


static func _is_indoors(at: Vector3) -> bool:
	return at.y < -20.0


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Whether an animal can go straight from one place to another without a climb, a swim or a crop.
func can_walk(from: Vector3, to: Vector3, map: MapData) -> bool:
	if absf(from.y - to.y) > 5.0 or _is_blocked(from, to):
		return false
	var steps := ceili(_flat(from, to) / STEP)
	if not _is_indoors(from):
		# A diagonal can clip a corner between two samples. Check both adjoining squares.
		var layout := Session.garden.layout
		var last := MapData.square_at(from)
		for i in range(1, steps + 1):
			var square := MapData.square_at(from.lerp(to, float(i) / steps))
			if layout.bed_at(square):
				return false
			if square.x != last.x and square.y != last.y:
				if layout.bed_at(Vector2i(last.x, square.y)) or layout.bed_at(Vector2i(square.x, last.y)):
					return false
			last = square
	var height := from.y
	for i in range(1, steps):
		var at := _ground(from.lerp(to, float(i) / steps), height)
		if not at.is_finite() or absf(at.y - height) > 0.34:
			return false
		if not _is_indoors(at) and (_keeps_out(at, map) or _is_planted(at)):
			return false
		height = at.y
	return absf(to.y - height) < 0.5


func _is_blocked(from: Vector3, to: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	for height in needs_open:
		var up := Vector3.UP * height
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from + up, to + up, Gnome.WORLD_LAYER, _open_to_it())).is_empty():
			return true
	return false


## The ground here, close to this height, or infinity.
func _ground(at: Vector3, height: float) -> Vector3:
	var top := Vector3(at.x, height + 0.8, at.z)
	var hit := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 2.0, Gnome.WORLD_LAYER))
	return hit.position if not hit.is_empty() and hit.normal.y > 0.6 else Vector3.INF


## A walk around the beds to an open place within reach of something in one, keeping this far from their edges.
func _way_beside(at: Vector3, map: MapData, beside: float, berth: float) -> PackedVector3Array:
	var here := Vector2(position.x, position.z)
	var goal := Vector2(at.x, at.z)
	var area := Rect2(here, Vector2.ZERO).expand(goal).grow(4.0)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i((area.position / CELL).floor()), Vector2i((area.size / CELL).ceil()) + Vector2i.ONE)
	grid.cell_size = Vector2.ONE * CELL
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = SphereShape3D.new()
	(room.shape as SphereShape3D).radius = 0.26
	room.collision_mask = Gnome.WORLD_LAYER
	room.exclude = _open_to_it()
	var space := get_world_3d().direct_space_state
	for x in range(grid.region.position.x, grid.region.end.x):
		for y in range(grid.region.position.y, grid.region.end.y):
			var cell := Vector2i(x, y)
			var ground := map.on_ground(Vector2(cell) * CELL)
			var is_open := not _keeps_out(ground, map) and not _is_planted(ground) and not _is_by_a_bed(ground, berth)
			if is_open:
				room.transform.origin = ground + Vector3.UP * 0.5
				is_open = space.intersect_shape(room, 1).is_empty()
			grid.set_point_solid(cell, not is_open)
	var start := Vector2i((here / CELL).round())
	grid.set_point_solid(start, false)
	var places: Array[Vector2i] = []
	for x in range(-6, 7):
		for y in range(-6, 7):
			var cell := Vector2i((goal / CELL).round()) + Vector2i(x, y)
			if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell) and goal.distance_to(Vector2(cell) * CELL) < beside:
				places.append(cell)
	places.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return goal.distance_to(Vector2(a) * CELL) < goal.distance_to(Vector2(b) * CELL))
	for cell: Vector2i in places.slice(0, 6):
		var line := grid.get_point_path(start, cell)
		var way := PackedVector3Array()
		var from := position
		var i := 1
		while i < line.size():
			# As far ahead as she can go in a straight line.
			var next := mini(i + 9, line.size() - 1)
			while next > i and not (_is_clear(grid, from, line[next]) and can_walk(from, map.on_ground(line[next]), map)):
				next -= 1
			from = map.on_ground(line[next])
			way.append(from)
			i = next + 1
		if not way.is_empty() and can_walk(position, way[0], map):
			return way
	return PackedVector3Array()


static func _is_by_a_bed(at: Vector3, berth: float) -> bool:
	for i in 8:
		if Session.garden.layout.bed_at(MapData.square_at(at + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8.0) * berth)):
			return true
	return false


## Whether a straight line keeps to open squares.
static func _is_clear(grid: AStarGrid2D, from: Vector3, to: Vector2) -> bool:
	var start := Vector2(from.x, from.z)
	var steps := ceili(start.distance_to(to) / (CELL * 0.5))
	for i in range(2, steps + 1):
		var cell := Vector2i((start.lerp(to, float(i) / steps) / CELL).round())
		if grid.is_in_boundsv(cell) and grid.is_point_solid(cell):
			return false
	return true
