class_name Zen
extends Node3D
## Zen, the tuxedo cat who keeps the gardeners company. The host's game decides where he goes
## and passes it on, so everybody sees the same cat. He walks where his gnome has walked,
## which keeps him off walls and out of the beds, and picks a dry spot close by to rest.

enum Mode { REST, STROLL, TRAIL }

## He gets up and comes along once his gnome is this far away.
const LEASH := 3.7
const NEAR := 2.1
## Farther off than this, or through a door, he has found a way of his own.
const LOST := 17.0
const CRUMB := 0.45
const MOST_CRUMBS := 70
const REACH := 1.9
const PET_SECONDS := 3.2
const STRETCH_SECONDS := 1.5
const LIE_AFTER := 26.0
const SLEEP_AFTER := 55.0
const HALF_LENGTH := 0.36
## His shoulder comes up to a gnome's, as a small cat's would.
const SIZE := 0.84
## A camera this close would look through him.
const TOO_CLOSE := 0.62
const STEP := 0.4

var model := ZenModel.new()
## The player he keeps company: whoever last waved to him or stroked him.
var friend := Session.HOST_ID

var _mode := Mode.REST
var _is_here := false
var _trails: Dictionary[int, Array] = {}
var _path: Array[Vector3] = []
var _left := 0.0
var _calm := 0.0
var _pet_left := 0.0
var _petter := 0
var _speed := 0.0
var _stuck := 0.0
var _slope := 0.0
var _look_again := 0.0
var _glance := 0.0
var _turn_to := NAN
var _friend_at := Vector3.INF
var _was_at: Dictionary[int, Vector3] = {}
var _state := {}
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	add_child(model)
	model.scale = Vector3.ONE * SIZE
	rest()


## Out of sight, until there is somebody to keep company.
func rest() -> void:
	hide()
	_is_here = false
	_state = {}
	_trails.clear()
	_was_at.clear()
	_path.clear()
	_mode = Mode.REST
	_pet_left = 0.0
	_calm = 0.0
	_turn_to = NAN


## Somebody waved, so he comes over.
func call_over(id: int) -> void:
	friend = id
	if not visible or _mode != Mode.REST:
		return
	_calm = 0.0
	_left = 0.0
	_glance = 3.0
	Sounds.play_at("meow", global_position + Vector3.UP, -8.0)


## Everybody sees this, and the host's cat also remembers who it was.
func stroke(id: int) -> void:
	_petter = id
	_pet_left = PET_SECONDS
	friend = id
	Sounds.play_at("purr", global_position + Vector3.UP * 0.8, -5.0)


## Whether he is still enjoying the last one.
func is_petted() -> bool:
	return _pet_left > 0.8


## What the host passes on.
func state() -> Dictionary:
	return {"position": position, "yaw": rotation.y, "pose": model.pose, "speed": _speed}


## Guests follow the host's cat.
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
	model.pose = _state.pose
	_finish(gnomes, delta)


## One step of his day, on the host's computer.
func live(gnomes: Dictionary[int, Gnome], map: MapData, delta: float, wait_at := Vector3.INF) -> void:
	if wait_at.is_finite():
		# Keep resting and accepting strokes, even when everyone goes through a door.
		if not _is_here:
			position = wait_at
			_is_here = true
			show()
		_speed = 0.0
		_calm += delta
		var pose := ZenModel.Pose.SLEEP if _calm >= SLEEP_AFTER else ZenModel.Pose.LIE if _calm >= LIE_AFTER else ZenModel.Pose.SIT
		if _mode != Mode.REST or model.pose != pose:
			_settle(pose, 6.0)
		_turn(delta)
		_finish(gnomes, delta)
		return
	var gnome := _companion(gnomes)
	if not gnome:
		if _is_here:
			_speed = 0.0
			model.pose = ZenModel.Pose.SLEEP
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
	if not _is_here or away > LOST or absf(position.y - gnome.position.y) > 5.0:
		_turn_up(gnome, map)
		away = _flat(position, gnome.position)
	match _mode:
		Mode.REST:
			_stay(gnome, map, away, is_moving, delta)
		Mode.STROLL:
			if away > LEASH + 1.2:
				_set_off(gnome, map)
			else:
				_walk(delta, 1.35)
		Mode.TRAIL:
			_come_along(gnome, map, away, delta)
	_finish(gnomes, delta)


## The gnome he stays with, or another one once they have gone to bed or left.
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


## Appears beside his gnome, as cats do.
func _turn_up(gnome: Gnome, map: MapData) -> void:
	var spot := _spot_near(gnome, map)
	position = spot if spot.is_finite() else gnome.position + gnome.basis * Vector3(-0.9, 0.0, 0.5)
	rotation.y = _towards(gnome) + 0.5
	_is_here = true
	_path.clear()
	_speed = 0.0
	_settle(ZenModel.Pose.SIT, 6.0)
	model.snap()
	show()


func _settle(pose: ZenModel.Pose, seconds: float) -> void:
	_mode = Mode.REST
	_path.clear()
	model.pose = pose
	_left = seconds


func _stay(gnome: Gnome, map: MapData, away: float, is_moving: bool, delta: float) -> void:
	_speed = move_toward(_speed, 0.0, 9.0 * delta)
	_left -= delta
	if _pet_left > 0.0:
		# Nobody gets up in the middle of this.
		_left = maxf(_left, 2.0)
		_calm = 0.0
		if model.pose in [ZenModel.Pose.STAND, ZenModel.Pose.GROOM, ZenModel.Pose.STRETCH]:
			model.pose = ZenModel.Pose.SIT
		if away < LEASH + 1.0:
			_turn(delta)
			return
	if model.pose == ZenModel.Pose.STRETCH:
		# He cuts it short for a gnome in a hurry.
		if _left <= 0.0 or away > LEASH + 1.5:
			_set_off(gnome, map)
		return
	if away > LEASH:
		if model.pose in [ZenModel.Pose.LIE, ZenModel.Pose.SLEEP] and away < 7.0:
			_settle(ZenModel.Pose.STRETCH, STRETCH_SECONDS)
		else:
			_set_off(gnome, map)
		return
	if away < 0.55 and is_moving:
		_stroll(gnome, map)
		return
	_turn(delta)
	if _left > 0.0:
		return
	var night := SkyRig.darkness(Session.clock.hour) > 0.5
	var patience := 0.5 if night else 1.0
	if _calm > SLEEP_AFTER * patience:
		_settle(ZenModel.Pose.SLEEP, 6.0)
	elif _calm > LIE_AFTER * patience:
		_settle(ZenModel.Pose.LIE, 8.0)
	else:
		var luck := _dice.randf()
		if luck < 0.3 or model.pose == ZenModel.Pose.STAND:
			_settle(ZenModel.Pose.SIT, _dice.randf_range(6.0, 12.0))
		elif luck < 0.55:
			_settle(ZenModel.Pose.GROOM, _dice.randf_range(4.0, 7.0))
		elif luck < 0.7:
			_settle(ZenModel.Pose.LIE, _dice.randf_range(8.0, 14.0))
		else:
			_stroll(gnome, map)


## A few steps to somewhere else close by.
func _stroll(gnome: Gnome, map: MapData) -> void:
	var spot := _spot_near(gnome, map, position)
	if not spot.is_finite():
		_settle(ZenModel.Pose.SIT, 4.0)
		return
	_mode = Mode.STROLL
	_stuck = 0.0
	_path.assign([spot])


## Finds the way to his gnome: straight on if it is open, or else along the gnome's own steps.
func _set_off(gnome: Gnome, map: MapData) -> void:
	_mode = Mode.TRAIL
	model.pose = ZenModel.Pose.STAND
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
	# No open way from here, so he takes one that nobody else knows.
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
		_stroll(gnome, map)
		return
	_walk(delta, 1.6 if away < NEAR + 0.6 else 3.9 if away < 5.0 else 6.6)


func _walk(delta: float, pace: float) -> void:
	while not _path.is_empty() and _flat(position, _path[0]) < (0.12 if _path.size() == 1 else 0.35):
		_path.pop_front()
	if _path.is_empty():
		# He turns round to see what his gnome is up to.
		_settle(ZenModel.Pose.STAND, 0.6)
		if _friend_at.is_finite():
			_turn_to = _yaw_to(_friend_at) + (0.6 if _dice.randf() < 0.5 else -0.6)
		return
	var way := _path[0] - position
	way.y = 0.0
	var yaw := atan2(-way.x, -way.z)
	var off := absf(angle_difference(rotation.y, yaw))
	rotation.y = rotate_toward(rotation.y, yaw, (4.5 + pace) * delta)
	# He turns before he hurries, and slows down for the last step.
	var wanted := pace * maxf(cos(off), 0.15)
	if _path.size() == 1:
		wanted = minf(wanted, 0.5 + 2.5 * way.length())
	_speed = move_toward(_speed, wanted, 11.0 * delta)
	var step := minf(_speed * delta, way.length())
	var next := position + way.normalized() * step
	# A trail can change after he sets off. Never stop inside a bed, even for one step.
	if not _is_indoors(next) and Session.garden.layout.bed_at(MapData.square_at(next)):
		_settle(ZenModel.Pose.SIT, 0.5)
		return
	position = next
	_stuck = _stuck + delta if step < 0.2 * delta else 0.0
	if _stuck > 1.5:
		_settle(ZenModel.Pose.SIT, 4.0)
	model.pose = ZenModel.Pose.STAND


func _towards(gnome: Gnome) -> float:
	return _yaw_to(gnome.position)


func _yaw_to(point: Vector3) -> float:
	return atan2(position.x - point.x, position.z - point.z)


## Turns on the spot, with small steps if he is up.
func _turn(delta: float) -> void:
	if is_nan(_turn_to) or model.pose in [ZenModel.Pose.SLEEP, ZenModel.Pose.LIE]:
		return
	var off := angle_difference(rotation.y, _turn_to)
	if absf(off) < 0.05:
		_turn_to = NAN
		return
	rotation.y = rotate_toward(rotation.y, _turn_to, 2.4 * delta)
	if model.pose == ZenModel.Pose.STAND:
		_speed = 0.5
		_left = maxf(_left, 0.2)


## What every computer works out for itself: his footing, his gaze and his legs.
func _finish(gnomes: Dictionary[int, Gnome], delta: float) -> void:
	var ahead := -global_basis.z * HALF_LENGTH
	var fore := _ground(position + ahead, position.y)
	var hind := _ground(position - ahead, position.y)
	var tilt := 0.0
	if fore.is_finite() and hind.is_finite():
		position.y = lerpf(position.y, (fore.y + hind.y) * 0.5, 1.0 - exp(-14.0 * delta))
		tilt = clampf(atan2(fore.y - hind.y, HALF_LENGTH * 2.0), -0.5, 0.5)
	_slope = lerpf(_slope, tilt, 1.0 - exp(-8.0 * delta))
	model.rotation.x = _slope
	_pet_left = maxf(_pet_left - delta, 0.0)
	_glance = maxf(_glance - delta, 0.0)
	model.bliss = 1.0 if _pet_left > 0.0 else 0.0
	model.speed = _speed / SIZE
	model.gaze = Vector2.ZERO
	var who: Gnome = gnomes.get(_petter if _pet_left > 0.0 else friend)
	if who and who.visible and (_glance > 0.0 or _pet_left > 0.0 or _speed < 0.2):
		var face := to_local(who.global_position + Vector3.UP * 1.0) - Vector3(0.0, 0.95, -0.4)
		var yaw := atan2(-face.x, -face.z)
		if _pet_left > 0.0 and is_nan(_turn_to) and absf(yaw) > 0.9:
			_turn_to = wrapf(rotation.y + yaw, -PI, PI)
		if absf(yaw) < 2.0 and face.length() < 7.0:
			model.gaze = Vector2(clampf(atan2(face.y, Vector2(face.x, face.z).length()), -0.35, 0.5), clampf(yaw, -1.05, 1.05))
	model.animate(delta)
	var camera := get_viewport().get_camera_3d()
	model.visible = not camera or camera.global_position.distance_to(global_position + Vector3.UP * 0.55) > TOO_CLOSE


## A dry, open place within a few steps of a gnome, where they can see him. "from" is where he
## would have to walk from.
func _spot_near(gnome: Gnome, map: MapData, from := Vector3.INF) -> Vector3:
	var side := 1.0 if _dice.randf() < 0.35 else -1.0
	for reach: float in [1.75, 1.3, 2.3]:
		for angle: float in [72.0, -72.0, 48.0, -48.0, 112.0, -112.0]:
			var way := gnome.basis * Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(-side * angle + _dice.randf_range(-9.0, 9.0)))
			var spot := _ground(gnome.position + way * reach, gnome.position.y)
			if not spot.is_finite() or absf(spot.y - gnome.position.y) > 0.6 or not _is_comfortable(spot, map):
				continue
			if from.is_finite() and _flat(from, spot) < 0.7:
				continue
			if can_walk(gnome.position, spot, map) and (not from.is_finite() or can_walk(from, spot, map)):
				return spot
	return Vector3.INF


## Not in a bed, on a crop, in the water, or half inside a wall.
func _is_comfortable(spot: Vector3, map: MapData) -> bool:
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
	return at.y < MapData.WATER_LEVEL + 0.03 and (map.pond_distance(point) < 0.4 or not map.is_dry(point))


static func _is_indoors(at: Vector3) -> bool:
	return at.y < -20.0


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Whether a cat can go straight from one place to another without a climb, a swim or a crop.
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
		if not _is_indoors(at) and (_is_wet(at, map) or _is_planted(at)):
			return false
		height = at.y
	return absf(to.y - height) < 0.5


func _is_blocked(from: Vector3, to: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	for height: float in [0.42, 0.95]:
		var up := Vector3.UP * height
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from + up, to + up, Gnome.WORLD_LAYER)).is_empty():
			return true
	return false


## The ground here, close to this height, or infinity.
func _ground(at: Vector3, height: float) -> Vector3:
	var top := Vector3(at.x, height + 0.8, at.z)
	var hit := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 2.0, Gnome.WORLD_LAYER))
	return hit.position if not hit.is_empty() and hit.normal.y > 0.6 else Vector3.INF
