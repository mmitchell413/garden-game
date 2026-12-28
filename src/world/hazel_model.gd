class_name HazelModel
extends PetModel
## Hazel the red squirrel. She sits up to look around, hops with all four paws, and lets her brush of a
## tail do the talking.

const MODEL := preload("res://assets/models/wildlife/hazel.glb")
const POSES: Dictionary[Pose, Dictionary] = {
	Pose.STAND: {
		"hips": Vector3(0, 0.42, 0.22), "body": Vector3(7, 0, 0), "waist": Vector3(-9, 0, 0), "chest": Vector3(-6, 0, 0),
		"neck": Vector3(16, 0, 0), "head": Vector3(0, 0, 0), "tail": Vector3(38, 0, 0), "curl": Vector3(9, 0, 0),
		"arm_l": Vector3(-0.105, 0.085, -0.22), "arm_r": Vector3(0.105, 0.085, -0.22), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.155, 0.055, 0.10), "foot_r": Vector3(0.155, 0.055, 0.10), "heel": 20.0, "knees": 0.5, "elbows": 0.1,
		"lids": 0.0, "cone": 0.0,
	},
	# Upright, with her paws on her chest and the brush up her back.
	Pose.SIT: {
		"hips": Vector3(0, 0.235, 0.12), "body": Vector3(66, 0, 0), "waist": Vector3(-12, 0, 0), "chest": Vector3(-26, 0, 0),
		"neck": Vector3(-26, 0, 0), "head": Vector3(0, 0, 0), "tail": Vector3(74, 0, 0), "curl": Vector3(11, 0, 0),
		"arm_l": Vector3(-0.060, 0.39, -0.31), "arm_r": Vector3(0.060, 0.39, -0.31), "wrist_l": -52.0, "wrist_r": -52.0,
		"foot_l": Vector3(-0.115, 0.055, -0.10), "foot_r": Vector3(0.115, 0.055, -0.10), "heel": 8.0, "knees": 0.05, "elbows": 0.4,
		"lids": 0.0, "cone": 0.0,
	},
	# Flat out on her belly, as squirrels lie on a warm day.
	Pose.LIE: {
		"hips": Vector3(0, 0.200, 0.22), "body": Vector3(2, 0, 0), "waist": Vector3(2, 0, 0), "chest": Vector3(4, 0, 0),
		"neck": Vector3(6, 0, 0), "head": Vector3(0, 0, 0), "tail": Vector3(4, 16, 0), "curl": Vector3(3, 5, 0),
		"arm_l": Vector3(-0.125, 0.055, -0.42), "arm_r": Vector3(0.125, 0.055, -0.42), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.255, 0.055, 0.10), "foot_r": Vector3(0.255, 0.055, 0.10), "heel": 8.0, "knees": 0.8, "elbows": 0.6,
		"lids": 0.0, "cone": 0.0,
	},
	# A ball, with her tail for a blanket.
	Pose.SLEEP: {
		"hips": Vector3(-0.10, 0.168, 0.12), "body": Vector3(0, -34, 0), "waist": Vector3(-8, 46, 0), "chest": Vector3(-16, 46, 0),
		"neck": Vector3(-46, 26, 0), "head": Vector3(-8, 40, 0), "tail": Vector3(0, -80, 0), "curl": Vector3(1, -37, 0),
		"arm_l": Vector3(0.10, 0.055, -0.24), "arm_r": Vector3(0.18, 0.055, -0.14), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.13, 0.055, -0.02), "foot_r": Vector3(0.04, 0.055, 0.06), "heel": 8.0, "knees": 0.0, "elbows": 0.4,
		"lids": 1.0, "cone": 0.0,
	},
	Pose.STRETCH: {
		"hips": Vector3(0, 0.45, 0.26), "body": Vector3(-26, 0, 0), "waist": Vector3(-8, 0, 0), "chest": Vector3(10, 0, 0),
		"neck": Vector3(34, 0, 0), "head": Vector3(10, 0, 0), "tail": Vector3(54, 0, 0), "curl": Vector3(-4, 0, 0),
		"arm_l": Vector3(-0.120, 0.060, -0.47), "arm_r": Vector3(0.120, 0.060, -0.47), "wrist_l": 0.0, "wrist_r": 0.0,
		"foot_l": Vector3(-0.160, 0.055, 0.17), "foot_r": Vector3(0.160, 0.055, 0.17), "heel": 34.0, "knees": 0.3, "elbows": 0.3,
		"lids": 1.0, "cone": 0.0,
	},
	# Digging, nose down.
	Pose.SNIFF: {
		"hips": Vector3(0, 0.43, 0.22), "body": Vector3(-16, 0, 0), "waist": Vector3(-6, 0, 0), "chest": Vector3(-8, 0, 0),
		"neck": Vector3(-30, 0, 0), "head": Vector3(-46, 0, 0), "tail": Vector3(58, 0, 0), "curl": Vector3(-7, 0, 0),
		"arm_l": Vector3(-0.055, 0.060, -0.30), "arm_r": Vector3(0.055, 0.060, -0.30), "wrist_l": -14.0, "wrist_r": -14.0,
		"foot_l": Vector3(-0.170, 0.055, 0.10), "foot_r": Vector3(0.170, 0.055, 0.10), "heel": 20.0, "knees": 0.6, "elbows": 0.3,
		"lids": 0.1, "cone": 0.0,
	},
	# Up against the side of a bed, digging in its soil.
	Pose.BOW: {
		"hips": Vector3(0, 0.40, 0.20), "body": Vector3(40, 0, 0), "waist": Vector3(4, 0, 0), "chest": Vector3(-6, 0, 0),
		"neck": Vector3(-34, 0, 0), "head": Vector3(-34, 0, 0), "tail": Vector3(28, 0, 0), "curl": Vector3(9, 0, 0),
		"arm_l": Vector3(-0.060, 0.60, -0.54), "arm_r": Vector3(0.060, 0.60, -0.54), "wrist_l": -14.0, "wrist_r": -14.0,
		"foot_l": Vector3(-0.150, 0.055, 0.12), "foot_r": Vector3(0.150, 0.055, 0.12), "heel": 26.0, "knees": 0.5, "elbows": 0.3,
		"lids": 0.0, "cone": 0.0,
	},
	# Turning a pinecone in her paws.
	Pose.GROOM: {
		"hips": Vector3(0, 0.235, 0.12), "body": Vector3(64, 0, 0), "waist": Vector3(-14, 0, 0), "chest": Vector3(-28, 0, 0),
		"neck": Vector3(-30, 0, 0), "head": Vector3(-20, 0, 0), "tail": Vector3(74, 0, 0), "curl": Vector3(11, 0, 0),
		"arm_l": Vector3(-0.092, 0.555, -0.445), "arm_r": Vector3(0.092, 0.555, -0.445), "wrist_l": -8.0, "wrist_r": -8.0,
		"foot_l": Vector3(-0.115, 0.055, -0.10), "foot_r": Vector3(0.115, 0.055, -0.10), "heel": 8.0, "knees": 0.05, "elbows": 0.5,
		"lids": 0.0, "cone": 1.0,
	},
}

## From 0 to 1: how fast her tail flicks when something has her attention.
var fuss := 0.0
var _flick := 3.0
var _fussing := 0.0
var _turning := 0.0


func _init() -> void:
	body = MODEL
	poses = POSES
	eye_turn = 0.72
	lid_drop = 150.0


## She does not walk. The hind feet push off together and land ahead of where the forepaws were.
func _step(now: Dictionary, delta: float, calm: bool) -> void:
	const HIND_DOWN := 0.40
	const FORE_DOWN := 0.30
	const FORE_LANDS := 0.52
	var moving := smoothstep(0.05, 0.6, _pace)
	var fast := smoothstep(0.8, 5.0, _pace)
	var length := lerpf(0.52, 1.25, fast)
	_stride = fposmod(_stride + _pace * delta / length, 1.0)
	var beats := {"foot_l": 0.0, "foot_r": 0.03, "arm_l": 1.0 - FORE_LANDS, "arm_r": 0.94 - FORE_LANDS}
	for paw: String in beats:
		var is_arm := paw.begins_with("arm")
		var down := FORE_DOWN if is_arm else HIND_DOWN
		var travel := minf(length * down, 0.24) * moving
		var share := fposmod(_stride + beats[paw], 1.0)
		var at: Vector3 = now[paw]
		if share < down:
			at.z += travel * (share / down - 0.5)
		else:
			var swing := (share - down) / (1.0 - down)
			at.z += travel * (0.5 - smoothstep(0.0, 1.0, swing))
			at.y += sin(PI * swing) * lerpf(0.10, 0.20, fast) * moving
			if is_arm:
				now["wrist" + paw.right(2)] = -40.0 * sin(PI * minf(swing * 1.35, 1.0)) * moving
		if not is_arm:
			# Wide enough to swing past the forepaws.
			at.x *= lerpf(1.0, 1.15, moving)
		now[paw] = at
	var bounce := 0.4 if calm else 1.0
	var air := maxf(0.0, sin(PI * clampf((_stride - 0.26) / 0.48, 0.0, 1.0)))
	now.hips += Vector3(0, (lerpf(0.09, 0.17, fast) * air - 0.01) * moving * bounce, 0)
	var arc := sin(TAU * (_stride - 0.12)) * moving * bounce
	now.body += Vector3(lerpf(7.0, 15.0, fast) * arc, 0, 0)
	# Her back folds while the hind feet come forward, and opens in the air.
	var fold := cos(TAU * (_stride - 0.46)) * moving * bounce
	now.waist += Vector3(lerpf(4.0, 8.0, fast) * fold, 0, 0)
	now.chest += Vector3(-lerpf(4.0, 11.0, fast) * arc, 0, 0)
	now.tail = now.tail.lerp(Vector3(lerpf(26.0, 8.0, fast) - 12.0 * arc, 0, 0), moving)
	now.curl = now.curl.lerp(Vector3(lerpf(5.0, 1.0, fast) + 4.0 * sin(TAU * (_stride - 0.32)) * bounce, 0, 0), moving)


func animate(delta: float) -> void:
	_fussing = lerpf(_fussing, fuss, 1.0 - exp(-6.0 * delta))
	_turning += delta
	tail_hook = lerpf(tail_hook, 9.0 if pose in [Pose.SIT, Pose.GROOM] and _pace < 0.3 else 0.0, 1.0 - exp(-5.0 * delta))
	super(delta)


func _breathe(now: Dictionary, calm: bool) -> void:
	var still := 1.0 - smoothstep(0.05, 0.6, _pace)
	var much := 0.3 if calm else 1.0
	var breath := sin(_time * (1.5 if pose == Pose.SLEEP else 3.4)) * still
	now.waist += Vector3(1.1 * breath, 0, 0)
	now.hips += Vector3(0, 0.003 * breath, 0)
	if pose != Pose.SLEEP:
		# Quick flicks that run up the brush, and a slow sway in between.
		var flick := maxf(sin(_time * 0.9) - 0.75, 0.0) * 4.0
		var wave := (maxf(flick, 0.0) * 0.6 + 1.6 * _fussing) * still * much
		now.tail += Vector3(7.0 * sin(_time * 17.0) * wave, 2.0 * sin(_time * 0.8), 0)
		now.curl += Vector3(3.4 * sin(_time * 17.0 - 1.1) * wave, 1.2 * sin(_time * 0.8 - 0.8), 0)
		# She tilts her head into a finger behind the ear.
		now.neck += Vector3(6.0, 0, 0) * _joy
		now.head += Vector3(5.0 + 2.0 * sin(_time * 5.0) * much, 0, 17.0) * _joy
		now.lids = maxf(now.lids, _joy)
	if still < 0.5:
		return
	if pose == Pose.GROOM:
		var chew := sin(_time * 19.0) * much * (1.0 if sin(_time * 0.9) > -0.5 else 0.0)
		now.head += Vector3(2.0 * chew, 0, 0)
		var roll := 0.010 * sin(_time * 5.0) * much
		now.arm_l += Vector3(0, roll, 0)
		now.arm_r += Vector3(0, -roll, 0)
	elif pose in [Pose.SNIFF, Pose.BOW]:
		var dig := _time * 15.0
		now.arm_l += Vector3(0, 0.035 * maxf(sin(dig), 0.0), 0.06 * cos(dig)) * much
		now.arm_r += Vector3(0, 0.035 * maxf(-sin(dig), 0.0), -0.06 * cos(dig)) * much
		now.head += Vector3(2.0 * sin(dig) * much, 5.0 * sin(_time * 1.7), 0)


func _solve(now: Dictionary) -> void:
	super(now)
	# The cone lies between her paws, wherever they are.
	var chest: Basis = _turns.chest
	var middle: Vector3 = (_places.wrist_l + _places.wrist_r) * 0.5 + Vector3(0, 0.012, -0.075)
	_rig.set_bone_pose_position(_index.cone, chest.inverse() * (middle - _places.chest))
	_rig.set_bone_pose_rotation(_index.cone, (chest.inverse() * Basis(Vector3.RIGHT, 0.7 * sin(_turning * 1.3) + _turning * 0.4)).get_rotation_quaternion())
	_rig.set_bone_pose_scale(_index.cone, Vector3.ONE * maxf(smoothstep(0.55, 0.95, now.cone), 0.001))


## Her round eyes stand out of her head, so an open lid slips in behind them.
func _blink_eyes(delta: float, closed: float) -> void:
	super(delta, closed)
	for side: String in ["_l", "_r"]:
		var turn := _rig.get_bone_pose_rotation(_index["lid" + side]).get_angle()
		_rig.set_bone_pose_scale(_index["lid" + side], Vector3.ONE * lerpf(0.72, 1.0, smoothstep(0.0, 0.3, turn)))


func _make_faces(delta: float, calm: bool) -> void:
	_flick -= delta
	if _flick < -0.24:
		_flick = randf_range(1.6, 5.0)
	var twitch := sin(-_flick / 0.24 * TAU) * 0.28 if _flick < 0.0 and not calm else 0.0
	var back := 0.35 if pose == Pose.SLEEP else 0.12 * smoothstep(2.0, 6.0, _pace) + 0.18 * _joy
	for side: String in ["_l", "_r"]:
		var out := -1.0 if side == "_l" else 1.0
		var ear := Basis(Vector3.UP, out * (twitch if side == "_r" else 0.0)) * Basis(Vector3.RIGHT, back)
		_rig.set_bone_pose_rotation(_index["ear" + side], ear.get_rotation_quaternion())
