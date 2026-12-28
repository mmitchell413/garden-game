class_name TurtleModel
extends PetModel
## The box turtle. Her back never bends, so she has poses of her own: how high she stands, how far her
## head and legs are out, and how far the hinged belly shell is closed.

const MODEL := preload("res://assets/models/wildlife/turtle.glb")
## "lift" is how high the shell is above the ground, in "tilt" the front goes up. "out" is how far the
## head is out of the shell, "limbs" the same for the legs and the tail, and "shut" closes the shell.
const POSES: Dictionary[Pose, Dictionary] = {
	Pose.STAND: {"lift": 0.0, "tilt": 0.0, "out": 1.0, "neck": 0.0, "head": 0.0, "limbs": 1.0, "shut": 0.0, "lids": 0.0},
	Pose.SIT: {"lift": -0.045, "tilt": 3.0, "out": 1.0, "neck": 10.0, "head": 2.0, "limbs": 0.72, "shut": 0.0, "lids": 0.05},
	Pose.LIE: {"lift": -0.060, "tilt": 0.0, "out": 0.92, "neck": -24.0, "head": 14.0, "limbs": 0.62, "shut": 0.0, "lids": 0.45},
	Pose.SLEEP: {"lift": -0.062, "tilt": 0.0, "out": 0.86, "neck": -20.0, "head": 16.0, "limbs": 0.25, "shut": 0.10, "lids": 1.0},
	Pose.STRETCH: {"lift": 0.028, "tilt": 9.0, "out": 1.22, "neck": 34.0, "head": 4.0, "limbs": 1.0, "shut": 0.0, "lids": 0.0},
	Pose.SNIFF: {"lift": -0.008, "tilt": -5.0, "out": 1.10, "neck": -38.0, "head": -14.0, "limbs": 1.0, "shut": 0.0, "lids": 0.0},
	Pose.TUCK: {"lift": -0.082, "tilt": 0.0, "out": 0.0, "neck": 0.0, "head": 0.0, "limbs": 0.0, "shut": 1.0, "lids": 1.0},
}
## Ground covered by a full round of steps.
const STRIDE := 0.30
const LIMBS := {"arm_l": 0.0, "leg_r": 0.08, "arm_r": 0.5, "leg_l": 0.58}

## Whether the leaf she sleeps under is still on her back, from 1 to 0.
var leaf := 0.0
var _sway := 0.0


func _init() -> void:
	body = MODEL
	poses = POSES
	eye_turn = 0.60
	lid_drop = 130.0
	eye_sink = 0.019


func _step(_now: Dictionary, delta: float, _calm: bool) -> void:
	_stride = fposmod(_stride + _pace * delta / STRIDE, 1.0)


func _breathe(now: Dictionary, calm: bool) -> void:
	var still := 1.0 - smoothstep(0.05, 0.3, _pace)
	var breath := sin(_time * (0.9 if pose == Pose.SLEEP else 1.5)) * still
	# A turtle breathes with her throat and legs, since her shell cannot move.
	now.out += 0.018 * breath * now.out
	now.limbs += 0.015 * breath * now.limbs
	if pose == Pose.SNIFF and still > 0.5:
		var nibble := sin(_time * 7.0) * (0.3 if calm else 1.0) * maxf(0.0, sin(_time * 1.3))
		now.head += 7.0 * nibble
	# She stretches her neck into a scratch under the chin.
	if pose not in [Pose.SLEEP, Pose.TUCK]:
		now.out += 0.20 * _joy
		now.neck += 22.0 * _joy
		now.head += (8.0 + (0.0 if calm else 3.0 * sin(_time * 3.0))) * _joy
		now.lids = maxf(now.lids, 0.85 * _joy)


func _solve(now: Dictionary) -> void:
	var moving := smoothstep(0.03, 0.25, _pace) * float(now.limbs)
	var beat := _stride * TAU
	var calm := 0.35 if Settings.less_motion else 1.0
	# She rocks from corner to corner as she plods.
	var sway := Vector3(1.6 * sin(beat * 2.0), 2.4 * sin(beat), 2.6 * cos(beat)) * moving * calm
	var shell := _basis_of(Vector3(now.tilt, 0, 0) + sway)
	_turn("shell", shell, _rest.shell + Vector3(0, now.lift + 0.006 * absf(sin(beat)) * moving, 0))
	var look := Vector3(rad_to_deg(_look.x), rad_to_deg(_look.y), 0) * clampf(now.out, 0.0, 1.0)
	var in_shell := 1.0 - float(now.out)
	var shrink := Vector3.ONE * lerpf(1.0, 0.82, clampf(in_shell, 0.0, 1.0))
	var neck := shell * _basis_of(Vector3(now.neck, 0, 0) + look * 0.45)
	_slide("neck", Vector3(0, -0.018 * in_shell, 0.17 * in_shell))
	_turn("neck", neck)
	_slide("head", Vector3(0, -0.055 * in_shell, 0.10 * in_shell))
	_turn("head", shell * _basis_of(Vector3(now.head, 0, 0) + look - Vector3(sway.x, sway.y, sway.z) * 0.8))
	_rig.set_bone_pose_scale(_index.head, shrink)
	_turn("tail", shell * _basis_of(Vector3(0, 9.0 * sin(beat) * moving, 0)))
	_slide("tail", Vector3(0, 0.03, -0.11) * (1.0 - float(now.limbs)))
	_rig.set_bone_pose_scale(_index.tail, Vector3.ONE * lerpf(1.0, 0.4, smoothstep(0.6, 1.0, 1.0 - float(now.limbs))))
	_turn("front", shell * _basis_of(Vector3(15.0 * now.shut, 0, 0)))
	_turn("back", shell * _basis_of(Vector3(-10.5 * now.shut, 0, 0)))
	for limb: String in LIMBS:
		_move_limb(limb, fposmod(_stride + LIMBS[limb], 1.0), now, shell, moving)
	_turn("leaf", shell)
	_rig.set_bone_pose_scale(_index.leaf, Vector3.ONE * maxf(leaf, 0.001))
	_slide("leaf", Vector3(0.35, -0.10, 0.1) * (1.0 - leaf))


## Each leg swings about its shoulder and lifts on the way forward.
func _move_limb(limb: String, share: float, now: Dictionary, shell: Basis, moving: float) -> void:
	var out := -1.0 if limb.ends_with("_l") else 1.0
	var is_arm := limb.begins_with("arm")
	var foot := ("hand" if is_arm else "foot") + limb.right(2)
	var swing := 0.0
	var lift := 0.0
	const DOWN := 0.66
	if share < DOWN:
		swing = 1.0 - 2.0 * share / DOWN
	else:
		var way := (share - DOWN) / (1.0 - DOWN)
		swing = -1.0 + 2.0 * smoothstep(0.0, 1.0, way)
		lift = sin(PI * way)
	swing *= moving
	lift *= moving
	var tucked := 1.0 - float(now.limbs)
	# A resting leg folds up against the shell, and a hidden one goes inside.
	_slide(limb, Vector3(-out * 0.085, 0.012, 0.075 if is_arm else -0.075) * tucked)
	var turn := Basis(Vector3.UP, out * swing * 0.42) * Basis(Vector3.BACK, out * (lift * 0.42 + tucked * 0.55))
	_turn(limb, shell * turn)
	_rig.set_bone_pose_scale(_index[limb], Vector3.ONE * lerpf(1.0, 0.5, smoothstep(0.6, 1.0, tucked)))
	# The sole stays level while it carries her.
	_turn(foot, Basis(Vector3.UP, out * swing * 0.42) * Basis(Vector3.RIGHT, -lift * 0.7))


## Moves a bone away from where it rests in its parent.
func _slide(bone: String, by: Vector3) -> void:
	_rig.set_bone_pose_position(_index[bone], _rest[bone] - _rest[_parent[bone]] + by)
