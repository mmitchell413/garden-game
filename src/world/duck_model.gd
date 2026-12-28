class_name DuckModel
extends PetModel
## Puddle the mallard hen, on two legs or none. She waddles on land, floats with her feet paddling
## under her, tips up to look for food, and turns her head right round to preen or sleep.

const MODEL := preload("res://assets/models/wildlife/puddle.glb")
## "lift" is how far her body is from where it stands, and in "tilt" her breast goes up. Her neck starts
## at "neck", bends on by "curl" with each link and turns by "twist". "head" is measured from level
## ground: up, to the left, and leaning. "out" is how far her neck is stretched, "open" how far her
## wings are, and "fan" lifts her tail.
const POSES: Dictionary[Pose, Dictionary] = {
	Pose.STAND: {"lift": 0.0, "tilt": 5.0, "neck": 6.0, "curl": 0.0, "twist": 0.0, "head": Vector3(0, 0, 0), "out": 1.0, "open": 0.0, "fan": 0.0, "lids": 0.0},
	Pose.SIT: {"lift": -0.185, "tilt": 6.0, "neck": 12.0, "curl": -4.0, "twist": 0.0, "head": Vector3(0, 0, 0), "out": 0.92, "open": 0.0, "fan": -3.0, "lids": 0.03},
	Pose.LIE: {"lift": -0.195, "tilt": 2.0, "neck": 40.0, "curl": -26.0, "twist": 0.0, "head": Vector3(-4, 0, 0), "out": 0.66, "open": 0.0, "fan": -4.0, "lids": 0.45},
	# Her bill tucked into the feathers of her back.
	Pose.SLEEP: {"lift": -0.200, "tilt": 0.0, "neck": 44.0, "curl": -8.0, "twist": 46.0, "head": Vector3(-14, 158, 0), "out": 0.62, "open": 0.0, "fan": -4.0, "lids": 1.0},
	# Up on her toes with her wings beating.
	Pose.STRETCH: {"lift": 0.030, "tilt": 34.0, "neck": -16.0, "curl": -2.0, "twist": 0.0, "head": Vector3(8, 0, 0), "out": 1.12, "open": 1.0, "fan": -14.0, "lids": 0.0},
	# Her bill in the grass, or just under the water.
	Pose.SNIFF: {"lift": -0.045, "tilt": -19.0, "neck": -64.0, "curl": -18.0, "twist": 0.0, "head": Vector3(-46, 0, 0), "out": 1.12, "open": 0.0, "fan": 6.0, "lids": 0.0},
	# Combing the feathers of one side.
	Pose.GROOM: {"lift": -0.010, "tilt": 8.0, "neck": 14.0, "curl": -24.0, "twist": 38.0, "head": Vector3(-44, 128, 0), "out": 0.98, "open": 0.0, "fan": 4.0, "lids": 0.5},
	# Water off her back, from her head to her tail.
	Pose.SHAKE: {"lift": 0.010, "tilt": 12.0, "neck": 4.0, "curl": 0.0, "twist": 0.0, "head": Vector3(4, 0, 0), "out": 1.05, "open": 0.0, "fan": 10.0, "lids": 0.7},
	# Tipped up, with only her tail above the water.
	Pose.BOW: {"lift": -0.060, "tilt": -84.0, "neck": -6.0, "curl": -2.0, "twist": 0.0, "head": Vector3(-96, 0, 0), "out": 1.15, "open": 0.0, "fan": 10.0, "lids": 0.6},
}
## Ground covered by two steps, and how high above her soles the water comes.
const STRIDE := 0.40
const DRAFT := 0.165
const AFLOAT := -0.170

## From 0 to 1: how far the water carries her.
var swim := 0.0
## From 0 to 1 while she has something to say.
var chatter := 0.0
var _paddle := 0.0
var _beat := 0.0


func _init() -> void:
	body = MODEL
	poses = POSES
	eye_turn = 1.02
	lid_drop = 97.0


func _step(_now: Dictionary, delta: float, _calm: bool) -> void:
	_stride = fposmod(_stride + _pace * delta / STRIDE, 1.0)


func _breathe(now: Dictionary, calm: bool) -> void:
	var still := 1.0 - smoothstep(0.05, 0.3, _pace)
	var much := 0.35 if calm else 1.0
	now.lift += 0.004 * sin(_time * (1.1 if pose == Pose.SLEEP else 1.9)) * still * (1.0 - swim)
	match pose:
		Pose.SNIFF when still > 0.5:
			# Quick little bites as her head goes from side to side.
			var bite := sin(_time * 13.0) * maxf(0.0, sin(_time * 1.7))
			now.neck += 3.0 * bite * much
			now.head += Vector3(5.0 * bite, 13.0 * sin(_time * 1.1), 0) * much
			chatter = maxf(chatter, 0.5 * absf(bite))
		Pose.GROOM:
			now.head += Vector3(5.0 * sin(_time * 7.0), 7.0 * sin(_time * 0.9), 0) * much
			now.neck += 4.0 * sin(_time * 0.9) * much
			chatter = maxf(chatter, 0.4 * absf(sin(_time * 7.0)))
		Pose.SHAKE:
			now.head += Vector3(0, 24.0 * sin(_time * 24.0), 12.0 * sin(_time * 24.0)) * much
			now.twist += 7.0 * sin(_time * 24.0 - 0.9) * much
		Pose.BOW:
			now.tilt += 5.0 * sin(_time * 2.3) * much
	# She lowers her head into a stroke and mutters.
	if pose not in [Pose.SLEEP, Pose.BOW]:
		now.neck += 9.0 * _joy
		now.curl -= 9.0 * _joy
		now.out -= 0.16 * _joy
		now.head += Vector3(3.0 * sin(_time * 5.0) * much, 0, 5.0 * sin(_time * 1.6) * much) * _joy
		now.lids = maxf(now.lids, 0.85 * _joy)
		chatter = maxf(chatter, 0.45 * _joy * maxf(0.0, sin(_time * 11.0)))


func _solve(now: Dictionary) -> void:
	var calm := 0.35 if Settings.less_motion else 1.0
	var moving := smoothstep(0.03, 0.3, _pace)
	var on_foot := moving * (1.0 - swim)
	var turn := _stride * TAU
	# Her weight goes over one wide foot and then the other.
	var waddle := Vector3(2.0 * sin(turn * 2.0), 6.0 * sin(turn), 8.5 * cos(turn)) * on_foot * calm
	var bob := Vector3(1.6 * sin(_time * 1.7), 0, 2.0 * sin(_time * 1.27)) * swim * calm
	var lift := lerpf(now.lift, AFLOAT + (0.05 if pose == Pose.STRETCH else -0.02 if pose == Pose.BOW else 0.0), swim) + 0.014 * absf(sin(turn)) * on_foot + 0.006 * sin(_time * 1.7) * swim * calm
	var tilt: float = now.tilt * (0.75 if swim > 0.5 and pose == Pose.STRETCH else 1.0) + 3.0 * swim * (0.0 if pose == Pose.BOW else 1.0)
	var trunk := _basis_of(Vector3(tilt, 0, 0) + waddle + bob)
	_turn("body", trunk, _rest.body + Vector3(0.018 * cos(turn) * on_foot * calm, lift, 0))
	_move_neck(now, waddle, on_foot, calm)
	var shaking := sin(_time * 26.0) * calm if pose == Pose.SHAKE or (_joy > 0.5 and sin(_time * 0.8) > 0.6) else 0.0
	_turn("tail", trunk * _basis_of(Vector3(-now.fan + 3.0 * swim, 16.0 * shaking + 7.0 * sin(turn) * on_foot, 0)))
	_move_wings(now, trunk, calm)
	for side: String in ["_l", "_r"]:
		_move_leg(side, now, trunk, on_foot)


func _move_neck(now: Dictionary, waddle: Vector3, on_foot: float, calm: float) -> void:
	# Her head stays behind for a moment with each step and then catches up.
	var nod := sin(_stride * TAU * 2.0) * on_foot * calm
	var look := Vector3(rad_to_deg(_look.x), rad_to_deg(_look.y), 0)
	var yaw := Basis(Vector3.UP, deg_to_rad(waddle.y))
	var dive := 1.0 if pose in [Pose.BOW, Pose.SNIFF] else 0.45
	for i in 3:
		var link := "neck_%d" % i
		var pitch: float = now.tilt * dive * (1.0 - 0.3 * i) + now.neck + now.curl * i - 4.0 * nod
		_turn(link, yaw * Basis(Vector3.UP, deg_to_rad(now.twist * (i + 1) + look.y * 0.22 * (i + 1))) * Basis(Vector3.RIGHT, deg_to_rad(pitch)))
		if i > 0:
			_slide(link, (_rest[link] - _rest[_parent[link]]) * (float(now.out) - 1.0))
	_slide("head", (_rest.head - _rest.neck_2) * (float(now.out) - 1.0))
	var face: Vector3 = now.head + look
	_turn("head", yaw * Basis.from_euler(Vector3(face.x, face.y, face.z) * PI / 180.0))
	chatter = clampf(chatter, 0.0, 1.0)
	_turn("jaw", _turns.head * Basis(Vector3.RIGHT, -deg_to_rad(17.0) * chatter))


func _move_wings(now: Dictionary, trunk: Basis, calm: float) -> void:
	var open: float = now.open
	# The closed wing is another shape than the open one, and they change places close to her side.
	var shown := smoothstep(0.06, 0.22, open)
	var stroke := sin(_beat * TAU) * calm
	for side: String in ["_l", "_r"]:
		var out := -1.0 if side == "_l" else 1.0
		_turn("fold" + side, trunk * Basis(Vector3.BACK, out * deg_to_rad(10.0 * _joy * 0.4)))
		_rig.set_bone_pose_scale(_index["fold" + side], Vector3.ONE * maxf(1.0 - shown, 0.001))
		var swept := deg_to_rad(74.0) * (1.0 - smoothstep(0.1, 0.9, open))
		var up := deg_to_rad(8.0 + 44.0 * stroke) * smoothstep(0.4, 1.0, open)
		var wing := trunk * Basis(Vector3.BACK, out * up) * Basis(Vector3.UP, -out * swept)
		_turn("wing" + side, wing)
		_rig.set_bone_pose_scale(_index["wing" + side], Vector3.ONE * maxf(shown, 0.001))
		# The end of the wing trails behind the stroke.
		_turn("hand" + side, wing * Basis(Vector3.BACK, out * deg_to_rad(20.0) * sin(_beat * TAU - 1.1) * calm * smoothstep(0.4, 1.0, open)) * Basis(Vector3.UP, -out * swept * 0.6))


func _move_leg(side: String, now: Dictionary, trunk: Basis, on_foot: float) -> void:
	var out := -1.0 if side == "_l" else 1.0
	var share := fposmod(_stride + (0.0 if side == "_l" else 0.5), 1.0)
	var foot: Vector3 = _rest["foot" + side]
	var toes := 0.0
	const DOWN := 0.60
	if share < DOWN:
		foot.z += STRIDE * DOWN * (share / DOWN - 0.5) * on_foot
	else:
		var swing := (share - DOWN) / (1.0 - DOWN)
		foot.z += STRIDE * DOWN * (0.5 - smoothstep(0.0, 1.0, swing)) * on_foot
		foot.y += 0.075 * sin(PI * swing) * on_foot
		toes = -46.0 * sin(PI * swing) * on_foot
	# She sets her feet down turned in, and nearly in one line.
	foot.x *= lerpf(1.0, 0.72, on_foot)
	# Resting on the ground, her feet go up into her feathers.
	var low := smoothstep(-0.08, -0.18, float(now.lift)) * (1.0 - swim)
	foot += Vector3(0, 0.0, -0.045) * low
	if swim > 0.0:
		# One foot pushes back with its web spread while the other comes forward.
		var kick := sin((_paddle + (0.0 if side == "_l" else 0.5)) * TAU)
		var under := _places.body + trunk * Vector3(out * 0.10, -0.285, 0.10 + 0.075 * kick)
		foot = foot.lerp(under, swim)
		toes = lerpf(toes, -40.0 - 42.0 * cos((_paddle + (0.0 if side == "_l" else 0.5)) * TAU), swim)
	_bend("leg" + side, "hock" + side, "foot" + side, foot, trunk * Vector3(out * 0.25, 0.1, 1.0))
	var flat := Basis(Vector3.UP, trunk.get_euler().y * 0.5 + out * 0.14 * on_foot)
	_turn("foot" + side, (flat.slerp(trunk, swim) if swim > 0.0 else flat) * Basis(Vector3.RIGHT, deg_to_rad(toes)))
	_rig.set_bone_pose_scale(_index["foot" + side], Vector3.ONE * (1.0 - 0.35 * low))


func _make_faces(delta: float, calm: bool) -> void:
	chatter = move_toward(chatter, 0.0, 7.0 * delta)
	_beat = fposmod(_beat + delta * (1.6 if calm else 4.6), 1.0)
	_paddle = fposmod(_paddle + delta * (0.35 + 1.3 * minf(_pace, 1.6) + (0.9 if pose == Pose.BOW else 0.0)), 1.0)


## Moves a bone away from where it rests in its parent.
func _slide(bone: String, by: Vector3) -> void:
	_rig.set_bone_pose_position(_index[bone], _rest[bone] - _rest[_parent[bone]] + by)
	var above := _parent[bone]
	_places[bone] = _places[above] + _turns[above] * (_rest[bone] - _rest[above] + by)
