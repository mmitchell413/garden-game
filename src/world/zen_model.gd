class_name ZenModel
extends Node3D
## Zen the tuxedo cat, facing -Z with his paws at the origin. A pose says where his body, head and paws go,
## and the legs find their own bend. Poses melt into one another, so he can go from any of
## them to any other.

const MODEL := preload("res://assets/models/wildlife/zen.glb")

enum Pose { STAND, SIT, LIE, SLEEP, STRETCH, GROOM }

## Lengths and angles are in the cat's own frame. Turns are in degrees: x nose up, y to the
## left, z leaning. "head" and "tail" are measured from level ground, "curl" is what each link
## of the tail adds to that, and everything else is measured from the part before it. Paws are
## where the wrist and the ball of the hind foot go. "heel" is how steeply the hind foot stands
## behind its toes.
const POSES: Array[Dictionary] = [
	{
		"hips": Vector3(0, 0.785, 0.40), "body": Vector3.ZERO, "waist": Vector3.ZERO, "chest": Vector3.ZERO,
		"neck": Vector3(8, 0, 0), "head": Vector3(-2, 0, 0), "tail": Vector3(28, 0, 0), "curl": Vector3(-14, 0, 0),
		"arm_l": Vector3(-0.155, 0.13, -0.31), "arm_r": Vector3(0.155, 0.13, -0.31), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.165, 0.095, 0.41), "foot_r": Vector3(0.165, 0.095, 0.41), "heel": 44.0, "knees": 0.1, "elbows": 0.0,
		"lids": 0.0,
	}, {
		"hips": Vector3(0, 0.285, 0.30), "body": Vector3(45, 0, 0), "waist": Vector3(-1, 0, 0), "chest": Vector3(2, 0, 0),
		"neck": Vector3(-4, 0, 0), "head": Vector3(0, 0, 0), "tail": Vector3(-15, 58, 0), "curl": Vector3(5, 19, 0),
		"arm_l": Vector3(-0.115, 0.13, -0.27), "arm_r": Vector3(0.115, 0.13, -0.27), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.235, 0.095, -0.02), "foot_r": Vector3(0.235, 0.095, -0.02), "heel": 8.0, "knees": 0.45, "elbows": 0.0,
		"lids": 0.0,
	}, {
		"hips": Vector3(0, 0.315, 0.36), "body": Vector3(0, 0, 0), "waist": Vector3(6, 0, 0), "chest": Vector3(9, 0, 0),
		"neck": Vector3(22, 0, 0), "head": Vector3(0, 0, 0), "tail": Vector3(-38, 44, 0), "curl": Vector3(8, 19, 0),
		"arm_l": Vector3(-0.13, 0.095, -0.50), "arm_r": Vector3(0.13, 0.095, -0.50), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.25, 0.095, 0.14), "foot_r": Vector3(0.25, 0.095, 0.14), "heel": 8.0, "knees": 0.45, "elbows": 0.6,
		"lids": 0.12,
	}, {
		"hips": Vector3(-0.398, 0.285, 0.207), "body": Vector3(0, -65, 0), "waist": Vector3(0, 22, 0), "chest": Vector3(0, 22, 0),
		"neck": Vector3(-45, 18, 0), "head": Vector3(-6, 10, 8), "tail": Vector3(-28, -97, 0), "curl": Vector3(4.7, -23, 0),
		"arm_l": Vector3(0.02, 0.095, -0.721), "arm_r": Vector3(0.282, 0.095, -0.537), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.31, 0.095, -0.11), "foot_r": Vector3(-0.088, 0.095, 0.339), "heel": 8.0, "knees": 0.45, "elbows": 0.6,
		"lids": 1.0,
	}, {
		"hips": Vector3(0, 0.80, 0.42), "body": Vector3(-20, 0, 0), "waist": Vector3(-16, 0, 0), "chest": Vector3(6, 0, 0),
		"neck": Vector3(34, 0, 0), "head": Vector3(6, 0, 0), "tail": Vector3(58, 0, 0), "curl": Vector3(-6, 0, 0),
		"arm_l": Vector3(-0.17, 0.10, -0.65), "arm_r": Vector3(0.17, 0.10, -0.65), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.165, 0.095, 0.45), "foot_r": Vector3(0.165, 0.095, 0.45), "heel": 60.0, "knees": 0.1, "elbows": 0.3,
		"lids": 1.0,
	}, {
		"hips": Vector3(0, 0.285, 0.30), "body": Vector3(45, 0, 0), "waist": Vector3(-1, 0, 0), "chest": Vector3(-4, 0, 0),
		"neck": Vector3(-18, -10, 0), "head": Vector3(-34, -12, -6), "tail": Vector3(-15, 58, 0), "curl": Vector3(5, 19, 0),
		"arm_l": Vector3(-0.10, 0.13, -0.27), "arm_r": Vector3(0.13, 0.66, -0.53), "wrist_l": 0.0, "wrist_r": 70.0,
		"foot_l": Vector3(-0.235, 0.095, -0.02), "foot_r": Vector3(0.235, 0.095, -0.02), "heel": 8.0, "knees": 0.45, "elbows": 0.25,
		"lids": 1.0,
	},
]

## How fast one pose melts into the next.
const EASE := 5.0
const TAIL := 7
## Half the thickness of a leg.
const LEAST_HEIGHT := 0.06
const FULL_TROT := 3.6
const FULL_RUN := 6.0

var pose := Pose.STAND
## Ground speed, for the legs.
var speed := 0.0
## Where he looks, from straight ahead: x up, y to the left, in radians.
var gaze := Vector2.ZERO
## From 0 to 1 while somebody strokes him.
var bliss := 0.0

var _rig: Skeleton3D
var _rest: Dictionary[String, Vector3] = {}
var _index: Dictionary[String, int] = {}
var _parent: Dictionary[String, String] = {}
var _turns: Dictionary[String, Basis] = {}
var _places: Dictionary[String, Vector3] = {}
var _now: Dictionary = POSES[0].duplicate()
var _stride := 0.0
var _pace := 0.0
var _time := randf() * 20.0
var _blink := 2.0
var _flick := 4.0
var _look := Vector2.ZERO
var _joy := 0.0


func _ready() -> void:
	var cat := MODEL.instantiate()
	add_child(cat)
	_rig = cat.find_children("*", "Skeleton3D", true, false).front()
	for part: MeshInstance3D in cat.find_children("*", "MeshInstance3D", true, false):
		part.material_override = GardenKit.painted(GardenKit.Finish.WILDLIFE, Color.WHITE)
		# He bends far from the shape he was modeled in.
		part.custom_aabb = AABB(Vector3(-1.3, -0.2, -1.5), Vector3(2.6, 2.6, 3.2))
	for i in _rig.get_bone_count():
		var bone := _rig.get_bone_name(i)
		var above := _rig.get_bone_parent(i)
		_index[bone] = i
		_parent[bone] = _rig.get_bone_name(above) if above >= 0 else ""
		_rest[bone] = _rig.get_bone_global_rest(i).origin
	Paint.shelter(self)
	animate(0.0)


## Takes the pose at once.
func snap() -> void:
	_now = POSES[pose].duplicate()
	animate(0.0)


func animate(delta: float) -> void:
	var calm := Settings.less_motion
	_time += delta
	var goal := POSES[Pose.STAND if speed > 0.15 else pose]
	var follow := 1.0 - exp(-EASE * (1.7 if speed > 0.15 else 1.0) * delta)
	for key: String in _now:
		_now[key] = lerp(_now[key], goal[key], follow)
	_pace = lerpf(_pace, speed, 1.0 - exp(-9.0 * delta))
	_joy = lerpf(_joy, bliss, 1.0 - exp(-4.0 * delta))
	_look = _look.lerp(gaze * (0.0 if pose in [Pose.SLEEP, Pose.GROOM] and speed <= 0.15 else 1.0), 1.0 - exp(-5.0 * delta))
	var now := _now.duplicate()
	if _pace > 0.05:
		_step(now, delta, calm)
	_breathe(now, calm)
	_solve(now)
	_blink_and_flick(delta, now.lids, calm)


## Moves the paws through a walk, a trot or a run, by how fast he goes.
func _step(now: Dictionary, delta: float, calm: bool) -> void:
	var trot := smoothstep(1.6, 3.0, _pace)
	var run := smoothstep(4.4, 5.6, _pace)
	var moving := smoothstep(0.05, 0.6, _pace)
	# The share of each stride that a paw is down, and how far the body goes over it.
	var down := lerpf(lerpf(0.62, 0.48, trot), 0.36, run)
	var travel := lerpf(lerpf(0.42, 0.62, trot), 0.82, run) * moving
	_stride = fposmod(_stride + _pace * delta * down / maxf(travel, 0.2), 1.0)
	# Left hind, left fore, right hind, right fore. A trot moves opposite corners together.
	var beats := {
		"foot_l": 0.0, "arm_l": lerpf(lerpf(0.25, 0.5, trot), 0.52, run),
		"foot_r": lerpf(0.5, 0.12, run), "arm_r": lerpf(lerpf(0.75, 1.0, trot), 0.64, run),
	}
	for paw: String in beats:
		var share := fposmod(_stride + beats[paw], 1.0)
		var at: Vector3 = now[paw]
		var is_arm := paw.begins_with("arm")
		if share < down:
			at.z += travel * (share / down - 0.5)
		else:
			var swing := (share - down) / (1.0 - down)
			var reach := smoothstep(0.0, 1.0, swing)
			at.z += travel * (0.5 - reach)
			at.y += sin(PI * swing) * lerpf(0.10, 0.17, trot) * moving
			if is_arm:
				now["wrist" + paw.right(2)] = -48.0 * sin(PI * minf(swing * 1.35, 1.0)) * moving
		# He sets one paw almost in front of the other.
		at.x *= lerpf(1.0, 0.72, moving)
		now[paw] = at
	var bounce := 0.35 if calm else 1.0
	var beat := _stride * TAU
	now.hips += Vector3(0, -0.02 * moving + (0.012 + 0.018 * trot) * sin(beat * 2.0 + 0.8) * bounce * moving * (1.0 - run) + 0.055 * sin(beat - 0.4) * run * bounce, 0)
	now.body += Vector3(5.0 * sin(beat + 0.9) * run, 3.0 * sin(beat) * (1.0 - run), 1.8 * sin(beat) * (1.0 - run)) * bounce * moving
	now.waist += Vector3(-9.0 * sin(beat + 0.3) * run, -3.0 * sin(beat) * (1.0 - run), 0) * bounce * moving
	now.chest += Vector3(-5.0 * sin(beat + 0.3) * run, -3.0 * sin(beat) * (1.0 - run), 0) * bounce * moving
	# A friendly cat carries his tail like a flag, and lets it stream out when he runs.
	now.tail = now.tail.lerp(Vector3(lerpf(46.0, 12.0, run), 5.0 * sin(beat), 0), moving)
	now.curl = now.curl.lerp(Vector3(lerpf(8.0, 4.0, run), 5.0 * sin(beat - 0.9), 0), moving)
	now.neck += Vector3(-6.0 * run, 0, 0)


func _breathe(now: Dictionary, calm: bool) -> void:
	var still := 1.0 - smoothstep(0.05, 0.8, _pace)
	var slow := 1.15 if pose == Pose.SLEEP else 1.9
	var breath := sin(_time * slow) * still
	now.waist += Vector3(0.9 * breath, 0, 0)
	now.hips += Vector3(0, 0.004 * breath, 0)
	if not calm:
		# The tip of the tail has thoughts of its own.
		var mood := maxf(0.0, sin(_time * 0.43)) * still * (0.25 if pose == Pose.SLEEP else 1.0)
		now.curl += Vector3(0, 5.0 * sin(_time * 2.1) * mood, 0)
	if pose == Pose.GROOM and still > 0.5:
		var lick := sin(_time * 5.2) * (0.3 if calm else 1.0)
		now.head += Vector3(6.0 * lick, 0, 0)
		now.arm_r += Vector3(0, 0.022 * lick, 0)
	# He leans up into a hand.
	var purr := 0.0 if calm else sin(_time * 3.4) * 2.2
	if pose != Pose.SLEEP:
		now.neck += Vector3(9.0, 0, 0) * _joy
		now.head += Vector3(15.0 + purr, purr * 1.6, 9.0 + purr) * _joy
	now.lids = maxf(now.lids, _joy)


func _solve(now: Dictionary) -> void:
	_turn("hips", _basis_of(now.body), now.hips)
	_turn("waist", _turns.hips * _basis_of(now.waist))
	_turn("chest", _turns.waist * _basis_of(now.chest))
	var look := Vector3(rad_to_deg(_look.x), rad_to_deg(_look.y), 0)
	_turn("neck", _turns.chest * _basis_of(now.neck + look * 0.3))
	_turn("head", _basis_of(now.head + look))
	for i in TAIL:
		var bend: Vector3 = now.tail + now.curl * i
		_turn("tail_%d" % i, _basis_of(Vector3(-bend.x, bend.y, 0)))
	for side: String in ["_l", "_r"]:
		var out := -1.0 if side == "_l" else 1.0
		var wrist := Basis(Vector3.RIGHT, deg_to_rad(now["wrist" + side]))
		_bend("arm" + side, "elbow" + side, "wrist" + side, now["arm" + side], _turns.chest * Vector3(out * float(now.elbows), -0.25, 1.0))
		_turn("wrist" + side, wrist)
		var foot: Vector3 = now["foot" + side]
		var lean := deg_to_rad(now.heel)
		var length := (_rest["hock" + side] - _rest["foot" + side]).length()
		var back := Basis(Vector3.UP, _turns.hips.get_euler().y)
		var heel := foot + back * Vector3(0, sin(lean), cos(lean)) * length
		_bend("thigh" + side, "knee" + side, "hock" + side, heel, _turns.hips * Vector3(out * float(now.knees), 0.2, -1.0))
		_aim("hock" + side, foot - _places["hock" + side], _rest["foot" + side] - _rest["hock" + side], back * Vector3.RIGHT)
		_turn("foot" + side, back)


static func _basis_of(turn: Vector3) -> Basis:
	return Basis.from_euler(turn * PI / 180.0)


## Turns a bone to face this way in the cat's frame.
func _turn(bone: String, to: Basis, place := Vector3.INF) -> void:
	var above := _parent[bone]
	if above == "":
		_places[bone] = place
		_rig.set_bone_pose_position(_index[bone], place)
		_rig.set_bone_pose_rotation(_index[bone], to.get_rotation_quaternion())
	else:
		_places[bone] = _places[above] + _turns[above] * (_rest[bone] - _rest[above])
		_rig.set_bone_pose_rotation(_index[bone], (_turns[above].inverse() * to).get_rotation_quaternion())
	_turns[bone] = to


## Points a bone along a line without rolling it.
func _aim(bone: String, along: Vector3, rest_along: Vector3, across: Vector3) -> void:
	_turn(bone, _frame(along, across) * _frame(rest_along, Vector3.RIGHT).inverse())


static func _frame(along: Vector3, across: Vector3) -> Basis:
	var y := along.normalized()
	var z := across.cross(y).normalized()
	return Basis(y.cross(z), y, z)


## Bends two bones so that the end of the second reaches a place.
func _bend(upper: String, lower: String, end: String, to: Vector3, pole: Vector3) -> void:
	var from := _places[_parent[upper]] + _turns[_parent[upper]] * (_rest[upper] - _rest[_parent[upper]])
	var a := (_rest[lower] - _rest[upper]).length()
	var b := (_rest[end] - _rest[lower]).length()
	var line := to - from
	var reach := clampf(line.length(), absf(a - b) + 0.01, (a + b) * 0.999)
	var way := line.normalized()
	var side := (pole - way * pole.dot(way)).normalized()
	var along := (a * a - b * b + reach * reach) / (2.0 * reach)
	var bow := sqrt(maxf(a * a - along * along, 0.0))
	var joint := from + way * along + side * bow
	for i in 8:
		if joint.y > LEAST_HEIGHT:
			break
		# Close to the ground a joint turns outward instead of into it.
		side = side + Vector3.UP * 0.3
		side = (side - way * side.dot(way)).normalized()
		joint = from + way * along + side * bow
	# Elbows bend back and knees bend forward, around the same axis.
	var across := way.cross(side) * (-1.0 if upper.begins_with("arm") else 1.0)
	_aim(upper, joint - from, _rest[lower] - _rest[upper], across)
	_aim(lower, from + way * reach - joint, _rest[end] - _rest[lower], across)
	_places[end] = from + way * reach


func _blink_and_flick(delta: float, closed: float, calm: bool) -> void:
	_blink -= delta
	if _blink < -0.22:
		_blink = randf_range(2.2, 6.5)
	var shut := maxf(closed, 1.0 - absf(_blink + 0.11) / 0.11 if _blink < 0.0 else 0.0)
	_flick -= delta
	if _flick < -0.3:
		_flick = randf_range(3.0, 9.0)
	var twitch := sin(-_flick / 0.3 * TAU) * 0.3 if _flick < 0.0 and not calm else 0.0
	for side: String in ["_l", "_r"]:
		var out := -1.0 if side == "_l" else 1.0
		var yaw := Basis(Vector3.UP, -out * 0.34)
		# The lid turns about the eye's own level.
		var lid := yaw * Basis(Vector3.RIGHT, -deg_to_rad(105.0) * shut) * yaw.inverse()
		_rig.set_bone_pose_rotation(_index["lid" + side], lid.get_rotation_quaternion())
		var ear := Basis(Vector3.UP, out * (twitch if side == "_l" else 0.0)) * Basis(Vector3.BACK, -out * 0.18 * _joy)
		_rig.set_bone_pose_rotation(_index["ear" + side], ear.get_rotation_quaternion())
