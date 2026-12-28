class_name ZenModel
extends PetModel
## Zen the tuxedo cat.

const MODEL := preload("res://assets/models/wildlife/zen.glb")
const POSES: Dictionary[Pose, Dictionary] = {
	Pose.STAND: {
		"hips": Vector3(0, 0.785, 0.40), "body": Vector3.ZERO, "waist": Vector3.ZERO, "chest": Vector3.ZERO,
		"neck": Vector3(8, 0, 0), "head": Vector3(-2, 0, 0), "tail": Vector3(28, 0, 0), "curl": Vector3(-14, 0, 0),
		"arm_l": Vector3(-0.155, 0.13, -0.31), "arm_r": Vector3(0.155, 0.13, -0.31), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.165, 0.095, 0.41), "foot_r": Vector3(0.165, 0.095, 0.41), "heel": 44.0, "knees": 0.1, "elbows": 0.0,
		"lids": 0.0,
	},
	Pose.SIT: {
		"hips": Vector3(0, 0.285, 0.30), "body": Vector3(45, 0, 0), "waist": Vector3(-1, 0, 0), "chest": Vector3(2, 0, 0),
		"neck": Vector3(-4, 0, 0), "head": Vector3(0, 0, 0), "tail": Vector3(-15, 58, 0), "curl": Vector3(5, 19, 0),
		"arm_l": Vector3(-0.115, 0.13, -0.27), "arm_r": Vector3(0.115, 0.13, -0.27), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.235, 0.095, -0.02), "foot_r": Vector3(0.235, 0.095, -0.02), "heel": 8.0, "knees": 0.45, "elbows": 0.0,
		"lids": 0.0,
	},
	Pose.LIE: {
		"hips": Vector3(0, 0.315, 0.36), "body": Vector3(0, 0, 0), "waist": Vector3(6, 0, 0), "chest": Vector3(9, 0, 0),
		"neck": Vector3(22, 0, 0), "head": Vector3(0, 0, 0), "tail": Vector3(-38, 44, 0), "curl": Vector3(8, 19, 0),
		"arm_l": Vector3(-0.13, 0.095, -0.50), "arm_r": Vector3(0.13, 0.095, -0.50), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.25, 0.095, 0.14), "foot_r": Vector3(0.25, 0.095, 0.14), "heel": 8.0, "knees": 0.45, "elbows": 0.6,
		"lids": 0.12,
	},
	Pose.SLEEP: {
		"hips": Vector3(-0.398, 0.285, 0.207), "body": Vector3(0, -65, 0), "waist": Vector3(0, 22, 0), "chest": Vector3(0, 22, 0),
		"neck": Vector3(-45, 18, 0), "head": Vector3(-6, 10, 8), "tail": Vector3(-28, -97, 0), "curl": Vector3(4.7, -23, 0),
		"arm_l": Vector3(0.02, 0.095, -0.721), "arm_r": Vector3(0.282, 0.095, -0.537), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.31, 0.095, -0.11), "foot_r": Vector3(-0.088, 0.095, 0.339), "heel": 8.0, "knees": 0.45, "elbows": 0.6,
		"lids": 1.0,
	},
	Pose.STRETCH: {
		"hips": Vector3(0, 0.80, 0.42), "body": Vector3(-20, 0, 0), "waist": Vector3(-16, 0, 0), "chest": Vector3(6, 0, 0),
		"neck": Vector3(34, 0, 0), "head": Vector3(6, 0, 0), "tail": Vector3(58, 0, 0), "curl": Vector3(-6, 0, 0),
		"arm_l": Vector3(-0.17, 0.10, -0.65), "arm_r": Vector3(0.17, 0.10, -0.65), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.165, 0.095, 0.45), "foot_r": Vector3(0.165, 0.095, 0.45), "heel": 60.0, "knees": 0.1, "elbows": 0.3,
		"lids": 1.0,
	},
	Pose.GROOM: {
		"hips": Vector3(0, 0.285, 0.30), "body": Vector3(45, 0, 0), "waist": Vector3(-1, 0, 0), "chest": Vector3(-4, 0, 0),
		"neck": Vector3(-18, -10, 0), "head": Vector3(-34, -12, -6), "tail": Vector3(-15, 58, 0), "curl": Vector3(5, 19, 0),
		"arm_l": Vector3(-0.10, 0.13, -0.27), "arm_r": Vector3(0.13, 0.66, -0.53), "wrist_l": 0.0, "wrist_r": 70.0,
		"foot_l": Vector3(-0.235, 0.095, -0.02), "foot_r": Vector3(0.235, 0.095, -0.02), "heel": 8.0, "knees": 0.45, "elbows": 0.25,
		"lids": 1.0,
	},
}

var _flick := 4.0


func _init() -> void:
	body = MODEL
	poses = POSES
	lid_drop = 117.5
	eye_sink = 0.016


## A friendly cat carries his tail like a flag, and lets it stream out when he runs.
func _carry_tail(now: Dictionary, beat: float, run: float, moving: float) -> void:
	now.tail = now.tail.lerp(Vector3(lerpf(46.0, 12.0, run), 5.0 * sin(beat), 0), moving)
	now.curl = now.curl.lerp(Vector3(lerpf(8.0, 4.0, run), 5.0 * sin(beat - 0.9), 0), moving)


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


func _make_faces(delta: float, calm: bool) -> void:
	_flick -= delta
	if _flick < -0.3:
		_flick = randf_range(3.0, 9.0)
	var twitch := sin(-_flick / 0.3 * TAU) * 0.3 if _flick < 0.0 and not calm else 0.0
	for side: String in ["_l", "_r"]:
		var out := -1.0 if side == "_l" else 1.0
		var ear := Basis(Vector3.UP, out * (twitch if side == "_l" else 0.0)) * Basis(Vector3.BACK, -out * 0.18 * _joy)
		_rig.set_bone_pose_rotation(_index["ear" + side], ear.get_rotation_quaternion())
