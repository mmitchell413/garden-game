class_name PetModel
extends Node3D
## A four-legged companion, facing -Z with the paws at the origin. A pose says where the body, head and
## paws go, and the legs find their own bend. Poses melt into one another, so an animal can go from any
## of them to any other. ZenModel, JuniorModel and TurtleModel bring the body, the poses and the habits.

enum Pose { STAND, SIT, LIE, SLEEP, STRETCH, GROOM, SNIFF, BOW, SHAKE, BELLY, TUCK }


## Too busy to look at anybody.
const LOOKS_AWAY: Array[Pose] = [Pose.SLEEP, Pose.GROOM, Pose.SNIFF, Pose.SHAKE, Pose.BELLY, Pose.TUCK]
## How fast one pose melts into the next.
const EASE := 5.0
const TAIL := 7
## Half the thickness of a leg.
const LEAST_HEIGHT := 0.06

## Lengths and angles are in the animal's own frame. Turns are in degrees: x nose up, y to the
## left, z leaning. "head" and "tail" are measured from level ground, "curl" is what each link
## of the tail adds to that, and everything else is measured from the part before it. Paws are
## where the wrist and the ball of the hind foot go. "heel" is how steeply the hind foot stands
## behind its toes.
## "flip" is optional, and rolls the paws over with an animal on its back.
var poses: Dictionary[Pose, Dictionary] = {}
var body: PackedScene
## How far the end of the tail bends back again, in degrees.
var tail_hook := 0.0
## How far apart the eyes point, and how far a lid turns to close.
var eye_turn := 0.34
var lid_drop := 105.0
## How far an eye sinks back as it closes, so that the lid lies flush with the face.
var eye_sink := 0.0
## How far the body goes over each step, against Zen's.
var stride := 1.0
var pose := Pose.STAND
## Ground speed, for the legs.
var speed := 0.0
## Where it looks, from straight ahead: x up, y to the left, in radians.
var gaze := Vector2.ZERO
## From 0 to 1 while somebody strokes it.
var bliss := 0.0
## From 0 to 1: how far the lids are down for a slow blink.
var drowse := 0.0

var _rig: Skeleton3D
var _rest: Dictionary[String, Vector3] = {}
var _index: Dictionary[String, int] = {}
var _parent: Dictionary[String, String] = {}
var _turns: Dictionary[String, Basis] = {}
var _places: Dictionary[String, Vector3] = {}
var _now := {}
var _stride := 0.0
var _pace := 0.0
var _time := randf() * 20.0
var _blink := 2.0
var _look := Vector2.ZERO
var _joy := 0.0


func _ready() -> void:
	var animal := body.instantiate()
	add_child(animal)
	_rig = animal.find_children("*", "Skeleton3D", true, false).front()
	for part: MeshInstance3D in animal.find_children("*", "MeshInstance3D", true, false):
		part.material_override = GardenKit.painted(GardenKit.Finish.WILDLIFE, Color.WHITE)
		# It bends far from the shape it was modeled in.
		part.custom_aabb = AABB(Vector3(-1.3, -0.2, -1.5), Vector3(2.6, 2.6, 3.2))
	for i in _rig.get_bone_count():
		var bone := _rig.get_bone_name(i)
		var above := _rig.get_bone_parent(i)
		_index[bone] = i
		_parent[bone] = _rig.get_bone_name(above) if above >= 0 else ""
		_rest[bone] = _rig.get_bone_global_rest(i).origin
	Paint.shelter(self)
	snap()


## Takes the pose at once.
func snap() -> void:
	_now = {"flip": 0.0}.merged(poses[pose], true)
	animate(0.0)


func animate(delta: float) -> void:
	var calm := Settings.less_motion
	_time += delta
	var goal := poses[Pose.STAND if speed > 0.15 else pose]
	var follow := 1.0 - exp(-EASE * (1.7 if speed > 0.15 else 1.0) * delta)
	for key: String in _now:
		_now[key] = lerp(_now[key], goal.get(key, 0.0), follow)
	_pace = lerpf(_pace, speed, 1.0 - exp(-9.0 * delta))
	_joy = lerpf(_joy, bliss, 1.0 - exp(-4.0 * delta))
	_look = _look.lerp(gaze * (0.0 if pose in LOOKS_AWAY and speed <= 0.15 else 1.0), 1.0 - exp(-5.0 * delta))
	var now := _now.duplicate()
	if _pace > 0.05:
		_step(now, delta, calm)
	_breathe(now, calm)
	_solve(now)
	_blink_eyes(delta, maxf(now.lids, drowse))
	_make_faces(delta, calm)


## Moves the paws through a walk, a trot or a run, by how fast it goes.
func _step(now: Dictionary, delta: float, calm: bool) -> void:
	var trot := smoothstep(1.6, 3.0, _pace)
	var run := smoothstep(4.4, 5.6, _pace)
	var moving := smoothstep(0.05, 0.6, _pace)
	# The share of each stride that a paw is down, and how far the body goes over it.
	var down := lerpf(lerpf(0.62, 0.48, trot), 0.36, run)
	var travel := lerpf(lerpf(0.42, 0.62, trot), 0.82, run) * stride * moving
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
		# It sets one paw almost in front of the other.
		at.x *= lerpf(1.0, 0.72, moving)
		now[paw] = at
	var bounce := 0.35 if calm else 1.0
	var beat := _stride * TAU
	now.hips += Vector3(0, -0.02 * moving + (0.012 + 0.018 * trot) * sin(beat * 2.0 + 0.8) * bounce * moving * (1.0 - run) + 0.055 * sin(beat - 0.4) * run * bounce, 0)
	now.body += Vector3(5.0 * sin(beat + 0.9) * run, 3.0 * sin(beat) * (1.0 - run), 1.8 * sin(beat) * (1.0 - run)) * bounce * moving
	now.waist += Vector3(-9.0 * sin(beat + 0.3) * run, -3.0 * sin(beat) * (1.0 - run), 0) * bounce * moving
	now.chest += Vector3(-5.0 * sin(beat + 0.3) * run, -3.0 * sin(beat) * (1.0 - run), 0) * bounce * moving
	_carry_tail(now, beat, run, moving)
	now.neck += Vector3(-6.0 * run, 0, 0)


## How the tail goes at a walk and at a run.
func _carry_tail(_now: Dictionary, _beat: float, _run: float, _moving: float) -> void:
	pass


## Breathing, and whatever else the animal does while it keeps still.
func _breathe(_now: Dictionary, _calm: bool) -> void:
	pass


## The parts of the face that move by themselves.
func _make_faces(_delta: float, _calm: bool) -> void:
	pass


func _solve(now: Dictionary) -> void:
	_turn("hips", _basis_of(now.body), now.hips)
	_turn("waist", _turns.hips * _basis_of(now.waist))
	_turn("chest", _turns.waist * _basis_of(now.chest))
	var look := Vector3(rad_to_deg(_look.x), rad_to_deg(_look.y), 0)
	_turn("neck", _turns.chest * _basis_of(now.neck + look * 0.3))
	_turn("head", _basis_of(now.head + look))
	for i in TAIL:
		var bend: Vector3 = now.tail + now.curl * i - Vector3(tail_hook * pow(maxf(i - 2.0, 0.0), 1.7), 0, 0)
		_turn("tail_%d" % i, _basis_of(Vector3(-bend.x, bend.y, bend.z)))
	var flip := Basis(Vector3.BACK, deg_to_rad(now.flip))
	for side: String in ["_l", "_r"]:
		var out := -1.0 if side == "_l" else 1.0
		var wrist := flip * Basis(Vector3.RIGHT, deg_to_rad(now["wrist" + side]))
		_bend("arm" + side, "elbow" + side, "wrist" + side, now["arm" + side], _turns.chest * Vector3(out * float(now.elbows), -0.25, 1.0))
		_turn("wrist" + side, wrist)
		var foot: Vector3 = now["foot" + side]
		var lean := deg_to_rad(now.heel)
		var length := (_rest["hock" + side] - _rest["foot" + side]).length()
		var back := Basis(Vector3.UP, _turns.hips.get_euler().y) * flip
		var heel := foot + back * Vector3(0, sin(lean), cos(lean)) * length
		_bend("thigh" + side, "knee" + side, "hock" + side, heel, _turns.hips * Vector3(out * float(now.knees), 0.2, -1.0))
		_aim("hock" + side, foot - _places["hock" + side], _rest["foot" + side] - _rest["hock" + side], back * Vector3.RIGHT)
		_turn("foot" + side, back)


static func _basis_of(turn: Vector3) -> Basis:
	return Basis.from_euler(turn * PI / 180.0)


## Turns a bone to face this way in the animal's frame.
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
	var bent := side
	for i in 8:
		if joint.y > LEAST_HEIGHT:
			break
		# Close to the ground a joint turns outward instead of into it.
		bent += Vector3.UP * 0.35
		side = (bent - way * bent.dot(way)).normalized()
		joint = from + way * along + side * bow
	# Elbows and a bird's heels bend back and knees bend forward, around the same axis.
	var across := way.cross(side) * (1.0 if upper.begins_with("thigh") else -1.0)
	_aim(upper, joint - from, _rest[lower] - _rest[upper], across)
	_aim(lower, from + way * reach - joint, _rest[end] - _rest[lower], across)
	_places[end] = from + way * reach


func _blink_eyes(delta: float, closed: float) -> void:
	_blink -= delta
	if _blink < -0.22:
		_blink = randf_range(2.2, 6.5)
	var shut := maxf(closed, 1.0 - absf(_blink + 0.11) / 0.11 if _blink < 0.0 else 0.0)
	for side: String in ["_l", "_r"]:
		var out := -1.0 if side == "_l" else 1.0
		var yaw := Basis(Vector3.UP, -out * eye_turn)
		# The lid turns about the eye's own level.
		var lid := yaw * Basis(Vector3.RIGHT, -deg_to_rad(lid_drop) * shut) * yaw.inverse()
		_rig.set_bone_pose_rotation(_index["lid" + side], lid.get_rotation_quaternion())
		if _index.has("eye" + side):
			var back := yaw * Vector3(0, 0, eye_sink * shut * shut)
			for part: String in ["eye" + side, "lid" + side]:
				_rig.set_bone_pose_position(_index[part], _rest[part] - _rest[_parent[part]] + back)
