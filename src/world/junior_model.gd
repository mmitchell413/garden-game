class_name JuniorModel
extends PetModel
## Junior the golden retriever: a tail that says how he feels, a mouth that pants, and ears that swing.

const MODEL := preload("res://assets/models/wildlife/junior.glb")
const POSES: Dictionary[Pose, Dictionary] = {
	Pose.STAND: {
		"hips": Vector3(0, 0.92, 0.48), "body": Vector3.ZERO, "waist": Vector3.ZERO, "chest": Vector3.ZERO,
		"neck": Vector3(4, 0, 0), "head": Vector3(-2, 0, 0), "tail": Vector3(20, 0, 0), "curl": Vector3(1, 0, 0),
		"arm_l": Vector3(-0.175, 0.15, -0.33), "arm_r": Vector3(0.175, 0.15, -0.33), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.185, 0.11, 0.49), "foot_r": Vector3(0.185, 0.11, 0.49), "heel": 48.0, "knees": 0.1, "elbows": 0.0,
		"lids": 0.0,
	},
	Pose.SIT: {
		"hips": Vector3(0, 0.33, 0.36), "body": Vector3(41, 0, 0), "waist": Vector3(-1, 0, 0), "chest": Vector3(2, 0, 0),
		"neck": Vector3(-6, 0, 0), "head": Vector3(0, 0, 0), "tail": Vector3(-14, 16, 60), "curl": Vector3(3, 6, 0),
		"arm_l": Vector3(-0.15, 0.15, -0.31), "arm_r": Vector3(0.15, 0.15, -0.31), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.29, 0.11, 0.03), "foot_r": Vector3(0.29, 0.11, 0.03), "heel": 8.0, "knees": 0.5, "elbows": 0.0,
		"lids": 0.0,
	},
	Pose.LIE: {
		"hips": Vector3(0, 0.335, 0.42), "body": Vector3.ZERO, "waist": Vector3(5, 0, 0), "chest": Vector3(8, 0, 0),
		"neck": Vector3(14, 0, 0), "head": Vector3(0, 0, 0), "tail": Vector3(-26, 22, 75), "curl": Vector3(5, 7, 0),
		"arm_l": Vector3(-0.17, 0.11, -0.66), "arm_r": Vector3(0.17, 0.11, -0.66), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.30, 0.11, 0.14), "foot_r": Vector3(0.30, 0.11, 0.14), "heel": 8.0, "knees": 0.5, "elbows": 0.5,
		"lids": 0.1,
	},
	# With his chin on his paws.
	Pose.SLEEP: {
		"hips": Vector3(0, 0.325, 0.42), "body": Vector3(-1, 0, 0), "waist": Vector3(-2, 0, 0), "chest": Vector3(-6, 0, 0),
		"neck": Vector3(-66, 0, 0), "head": Vector3(-3, 5, 5), "tail": Vector3(-26, 40, 80), "curl": Vector3(5, 14, 0),
		"arm_l": Vector3(-0.13, 0.11, -0.72), "arm_r": Vector3(0.13, 0.11, -0.70), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.31, 0.11, 0.15), "foot_r": Vector3(0.31, 0.11, 0.15), "heel": 8.0, "knees": 0.5, "elbows": 0.55,
		"lids": 1.0,
	},
	Pose.STRETCH: {
		"hips": Vector3(0, 0.95, 0.52), "body": Vector3(-24, 0, 0), "waist": Vector3(-13, 0, 0), "chest": Vector3(6, 0, 0),
		"neck": Vector3(34, 0, 0), "head": Vector3(8, 0, 0), "tail": Vector3(38, 0, 0), "curl": Vector3(4, 0, 0),
		"arm_l": Vector3(-0.19, 0.11, -0.73), "arm_r": Vector3(0.19, 0.11, -0.73), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.185, 0.11, 0.55), "foot_r": Vector3(0.185, 0.11, 0.55), "heel": 58.0, "knees": 0.1, "elbows": 0.3,
		"lids": 1.0,
	},
	Pose.SNIFF: {
		"hips": Vector3(0, 0.90, 0.48), "body": Vector3(-13, 0, 0), "waist": Vector3(-5, 0, 0), "chest": Vector3(-13, 0, 0),
		"neck": Vector3(-62, 0, 0), "head": Vector3(-50, 0, 0), "tail": Vector3(26, 0, 0), "curl": Vector3(1, 0, 0),
		"arm_l": Vector3(-0.19, 0.15, -0.30), "arm_r": Vector3(0.19, 0.15, -0.44), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.185, 0.11, 0.52), "foot_r": Vector3(0.185, 0.11, 0.44), "heel": 48.0, "knees": 0.1, "elbows": 0.1,
		"lids": 0.25,
	},
	# An invitation to play: elbows down and rump up.
	Pose.BOW: {
		"hips": Vector3(0, 0.95, 0.52), "body": Vector3(-26, 0, 0), "waist": Vector3(-13, 0, 0), "chest": Vector3(8, 0, 0),
		"neck": Vector3(36, 0, 0), "head": Vector3(6, 0, 0), "tail": Vector3(52, 0, 0), "curl": Vector3(3, 0, 0),
		"arm_l": Vector3(-0.21, 0.11, -0.74), "arm_r": Vector3(0.21, 0.11, -0.74), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.21, 0.11, 0.55), "foot_r": Vector3(0.21, 0.11, 0.55), "heel": 58.0, "knees": 0.1, "elbows": 0.4,
		"lids": 0.0,
	},
	Pose.SHAKE: {
		"hips": Vector3(0, 0.90, 0.48), "body": Vector3.ZERO, "waist": Vector3.ZERO, "chest": Vector3.ZERO,
		"neck": Vector3(-20, 0, 0), "head": Vector3(-14, 0, 0), "tail": Vector3(8, 0, 0), "curl": Vector3(0, 0, 0),
		"arm_l": Vector3(-0.24, 0.15, -0.35), "arm_r": Vector3(0.24, 0.15, -0.35), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.25, 0.11, 0.50), "foot_r": Vector3(0.25, 0.11, 0.50), "heel": 46.0, "knees": 0.15, "elbows": 0.1,
		"lids": 1.0,
	},
	# On his back for a belly rub. His left side is on the right now.
	Pose.BELLY: {
		"hips": Vector3(0, 0.31, 0.40), "body": Vector3(0, 0, 168), "waist": Vector3(0, 0, 0), "chest": Vector3(0, 0, 0),
		"neck": Vector3(-88, 0, 0), "head": Vector3(14, 0, 146), "tail": Vector3(0, 0, 168), "curl": Vector3(-1, 5, 0),
		"arm_l": Vector3(0.20, 0.84, -0.40), "arm_r": Vector3(-0.13, 0.80, -0.44), "wrist_l": -62.0, "wrist_r": -70.0,
		"foot_l": Vector3(0.33, 0.80, 0.30), "foot_r": Vector3(-0.28, 0.86, 0.26), "heel": 30.0, "knees": 0.6, "elbows": 0.1,
		"lids": 1.0, "flip": 180.0,
	},
}
const SHAKE_SECONDS := 1.15

## From 0 to 1: how glad he is to see somebody.
var delight := 0.0

var _wag := 0.0
var _swing := 0.0
var _heat := 0.0
var _gape := 0.0
var _smile := 0.0
var _smile_wait := 3.0
var _shaking := 0.0
var _shudder := 0.0
var _ear := 0.0
var _ear_pace := 0.0
var _head_at := NAN
var _head_pace := 0.0


func _init() -> void:
	body = MODEL
	poses = POSES
	eye_turn = 0.30
	lid_drop = 111.0
	eye_sink = 0.020
	stride = 1.18


## He carries his tail level with his back, and it never stops talking.
func _carry_tail(now: Dictionary, beat: float, run: float, moving: float) -> void:
	now.tail = now.tail.lerp(Vector3(lerpf(26.0, 10.0, run), 6.0 * sin(beat), 0), moving)
	now.curl = now.curl.lerp(Vector3(lerpf(2.0, 1.0, run), 4.0 * sin(beat - 0.9), 0), moving)


func animate(delta: float) -> void:
	var is_shaking := pose == Pose.SHAKE and speed <= 0.15
	_shaking = _shaking + delta if is_shaking else 0.0
	_shudder = sin(PI * clampf((_shaking - 0.12) / SHAKE_SECONDS, 0.0, 1.0)) if is_shaking else 0.0
	var wanted := 0.12 if pose == Pose.SLEEP else 0.3
	if pose != Pose.SLEEP or bliss > 0.0:
		wanted = maxf(wanted, maxf(delight, bliss))
	if pose in [Pose.BOW, Pose.BELLY]:
		wanted = maxf(wanted, 0.85)
	elif pose == Pose.SNIFF:
		wanted = maxf(wanted, 0.45)
	_wag = lerpf(_wag, wanted * (1.0 - _shudder), 1.0 - exp(-3.5 * delta))
	_swing = fposmod(_swing + delta * lerpf(4.0, 15.0, _wag), TAU)
	# A run makes him pant for a while afterwards.
	_heat = move_toward(_heat, 1.0 if speed > 3.0 else 0.0, delta * (0.35 if speed > 3.0 else 0.09))
	_smile_wait -= delta
	if _smile_wait < 0.0:
		_smile = 0.0 if _smile > 0.0 else 0.6
		_smile_wait = randf_range(5.0, 11.0)
	super(delta)


func _breathe(now: Dictionary, calm: bool) -> void:
	var still := 1.0 - smoothstep(0.05, 0.8, _pace)
	var asleep := pose == Pose.SLEEP and still > 0.5
	var breath := sin(_time * (1.0 if asleep else 1.7)) * still
	now.waist += Vector3(0.9 * breath, 0, 0)
	now.hips += Vector3(0, 0.005 * breath, 0)
	# Halfway over he lies on his shoulder, which is wider than he is deep.
	now.hips += Vector3(0, 0.14 * sin(PI * clampf(absf(now.body.z) / 168.0, 0.0, 1.0)), 0)
	# The wag starts in his hips and grows towards the tip.
	var much := 0.3 if calm else 1.0
	var wide := _wag * (0.0 if asleep and sin(_time * 0.31) < 0.4 and _joy < 0.1 else 1.0) * much
	now.tail += Vector3(0, 34.0 * sin(_swing) * wide, 0)
	now.curl += Vector3(0, 9.0 * sin(_swing - 0.9) * wide, 0)
	if pose != Pose.BELLY:
		now.body += Vector3(0, -3.6 * sin(_swing) * wide * wide, 0)
		now.chest += Vector3(0, 2.6 * sin(_swing) * wide * wide, 0)
	if pose == Pose.SNIFF and still > 0.5:
		# His nose follows a smell from side to side.
		now.neck += Vector3(0, 9.0 * sin(_time * 1.3), 0)
		now.head += Vector3(2.4 * sin(_time * 13.0) * much, 12.0 * sin(_time * 1.3), 0)
	if pose == Pose.BELLY:
		# He wriggles, and his paws paddle.
		var wriggle := sin(_time * 4.2) * still * much * (0.4 + 0.6 * _joy)
		now.waist += Vector3(0, 5.0 * wriggle, 0)
		now.chest += Vector3(0, -7.0 * wriggle, 0)
		now.arm_l += Vector3(0, 0.035 * wriggle, 0.02 * wriggle)
		now.arm_r += Vector3(0, -0.035 * wriggle, 0.02 * wriggle)
		now.foot_r += Vector3(0, 0.03 * sin(_time * 11.0) * _joy * much, 0)
	elif pose != Pose.SLEEP:
		now.neck += Vector3(8.0, 0, 0) * _joy
		now.head += Vector3(11.0, 0, 7.0 * sin(_time * 1.6) * much) * _joy
	now.lids = maxf(now.lids, _joy)
	# The shake runs from his nose to his tail.
	if _shudder > 0.0:
		var fast := _shaking * TAU * 6.5
		var far := _shudder * much
		now.head += Vector3(0, 0, 34.0 * sin(fast)) * far
		now.chest += Vector3(0, 0, 15.0 * sin(fast - 0.7)) * far
		now.waist += Vector3(0, 0, -6.0 * sin(fast - 1.2)) * far
		now.body += Vector3(0, 0, 9.0 * sin(fast - 1.6)) * far
		now.tail += Vector3(0, 26.0 * sin(fast - 2.4), 0) * far


func _make_faces(delta: float, calm: bool) -> void:
	var resting := pose in [Pose.SLEEP, Pose.SHAKE, Pose.STRETCH, Pose.SNIFF] and speed <= 0.15
	var panting := 0.0 if resting else smoothstep(0.1, 0.35, _heat)
	var wide := 0.0 if resting else maxf(maxf(panting, maxf(_smile, 0.45)), maxf(0.75 * _joy, 0.9 * delight))
	if pose == Pose.STRETCH and speed <= 0.15:
		# A stretch comes with a yawn.
		wide = 1.5
	elif pose in [Pose.BOW, Pose.BELLY]:
		wide = 1.0
	_gape = lerpf(_gape, wide, 1.0 - exp(-6.0 * delta))
	var pant := sin(_time * 19.0) * (0.25 + 0.75 * panting) * minf(_gape, 1.0) * (0.25 if calm else 1.0)
	_rig.set_bone_pose_rotation(_index.jaw, Quaternion(Vector3.RIGHT, deg_to_rad(-19.0 * _gape - 1.6 * pant)))
	# The tongue slides out over his lip, and droops.
	var out := smoothstep(0.1, 0.9, _gape) * (0.4 if pose == Pose.STRETCH else 1.0)
	_rig.set_bone_pose_position(_index.tongue, _rest.tongue - _rest.jaw + Vector3(0, 0.006 * out, lerpf(0.055, -0.075, out) - 0.008 * pant))
	_rig.set_bone_pose_rotation(_index.tongue, Quaternion(Vector3.RIGHT, deg_to_rad(-15.0 * out - 3.0 * pant)))
	# His ears hang loose, so they lag behind his head.
	var head: float = _places.head.y
	if delta > 0.0 and not is_nan(_head_at):
		var pace := clampf((head - _head_at) / delta, -3.0, 3.0)
		_ear_pace += ((_head_pace - pace) * 2.6 - _ear * 90.0 * delta - _ear_pace * 9.0 * delta) * (0.3 if calm else 1.0)
		_ear = clampf(_ear + _ear_pace * delta, -0.02, 0.9)
		_head_pace = pace
	_head_at = head
	var flap := 0.75 * _shudder * absf(sin(_shaking * TAU * 6.5 - 0.6)) * (0.3 if calm else 1.0)
	var lift := _ear + flap + 0.10 * _joy + 0.16 * smoothstep(4.0, 7.0, _pace)
	for side: String in ["_l", "_r"]:
		var turn := -1.0 if side == "_l" else 1.0
		# On his back only the upper ear falls open.
		var ear := Basis(Vector3.BACK, turn * (lift + (0.5 if pose == Pose.BELLY and side == "_r" else 0.0))) * Basis(Vector3.RIGHT, 0.22 * smoothstep(3.0, 7.0, _pace) - 0.12 * delight)
		_rig.set_bone_pose_rotation(_index["ear" + side], ear.get_rotation_quaternion())
