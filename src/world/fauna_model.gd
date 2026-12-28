class_name FaunaModel
extends Node3D
## A wandering animal that faces -Z with its feet at the origin. The body of each kind comes from
## tools/models/fauna.py. This file only bends it: Roamer says what the animal is doing and how
## fast it goes, and every pose follows from that and from the time, so all players see the same.

const FOLDER := "res://assets/models/fauna/%s.glb"
const SIDES: Array[String] = ["_l", "_r"]
## How fast one pose melts into the next.
const EASE := 7.0
## The ball of a dung beetle, from its middle to its rim.
const BALL := 0.098

## What an animal does, for "act".
const STILL := &"look"

var id := ""
var kind := {}
## Set by Roamer before each call to animate().
var act := STILL
## Ground speed in gnome heights a second.
var speed := 0.0
## 0 on its feet, 1 in the air.
var flying := 0.0
## How hard it beats its wings, from 0, a glide, to 1.
var beating := 1.0
## How steeply it climbs or drops through the air, in radians.
var pitch := 0.0
## How far the bird has reached forward with its feet on final approach.
var landing := 0.0
## Whether it holds on to a trunk in front of it or below it.
var is_climbing := false
## Falls on its prey with its wings drawn in.
var is_diving := false
## Whether it has something in its mouth, see "hauls".
var is_carrying := false
## 1 while it walks to its right and -1 to its left, as a crab does. 0 is straight ahead.
var sidestep := 0.0
## How far it has rolled its ball.
var rolled := 0.0
## How far a jumper is through its leap, or -1.
var leap := -1.0
## Seconds since the morning, and since this act began.
var time := 0.0
var since := 0.0
## Where it looks when something is worth a look: y to the left, x up, in radians.
var gaze := Vector2.ZERO
## Different for each animal, so that a family does not move in step.
var mood := 0.0
## How fast this one changes its pose.
var ease := EASE

var _rig: Skeleton3D
var _rest: Dictionary[String, Vector3] = {}
var _index: Dictionary[String, int] = {}
var _parent: Dictionary[String, String] = {}
var _turns: Dictionary[String, Basis] = {}
var _places: Dictionary[String, Vector3] = {}
var _sizes: Dictionary[String, Vector3] = {}
var _blend: Dictionary[StringName, float] = {}
var _stride := 0.0
var _fin_phase := 0.0
var _air := 0.0
var _pace := 0.0
var _look := Vector2.ZERO
var _tilt := 0.0
var _tail := 0
var _bends: Array[String] = []
var _tuck := 0.0
var _load: Node3D


static func of(animal: String) -> FaunaModel:
	var model := FaunaModel.new()
	model.id = animal
	model.kind = Fauna.KINDS[animal]
	return model


func _ready() -> void:
	var body: Node3D = (load(FOLDER % (coat(id) if Fauna.KINDS.has(id) else id)) as PackedScene).instantiate()
	add_child(body)
	_rig = body.find_children("*", "Skeleton3D", true, false).front()
	for part: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		part.material_override = GardenKit.painted(GardenKit.Finish.WILDLIFE, Color.WHITE)
		# It bends far from the shape it was modeled in.
		part.custom_aabb = part.get_aabb().merge(AABB(Vector3.ZERO, Vector3.ZERO)).grow(part.get_aabb().size.length() * 0.35)
	for i in _rig.get_bone_count():
		var bone := _rig.get_bone_name(i)
		var above := _rig.get_bone_parent(i)
		_index[bone] = i
		_parent[bone] = _rig.get_bone_name(above) if above >= 0 else ""
		_rest[bone] = _rig.get_bone_global_rest(i).origin
	while _index.has("tail_%d" % _tail):
		_tail += 1
	for bone: String in ["neck", "neck_1", "neck_2", "neck_3", "neck_4", "neck_5", "neck_6"]:
		if _index.has(bone):
			_bends.append(bone)
	if _index.has("fold_l"):
		var spine := _rest.neck - _rest.tail
		_tilt = atan2(spine.y, -spine.z)
	if kind.has("hauls"):
		_add_load(kind["hauls"])
	Paint.shelter(self)
	animate(0.0)


## What it carries home, in its mouth: a bunch of hay for a pika, a piece of leaf for an ant.
func _add_load(what: String) -> void:
	var hold := BoneAttachment3D.new()
	hold.bone_name = "head"
	_rig.add_child(hold)
	var box: AABB = _rig.find_children("*", "MeshInstance3D", true, false).front().get_aabb()
	var head := _rest.head
	_load = Node3D.new()
	hold.add_child(_load)
	var mesh := FindMesh.new()
	if what == "hay":
		_load.position = Vector3(0, -head.y * 0.10, box.position.z + 0.045 - head.z)
		for i in 15:
			var lean := Vector3(0.0, 0.05 * sin(i * 2.4), 0.045 * cos(i * 1.7))
			var long := 0.15 + 0.05 * sin(i * 3.1)
			mesh.limb([Vector3(-long, -0.05, 0.02) + lean * 1.4, lean * 0.3, Vector3(long * 0.9, -0.04, 0.02) - lean * 1.5], [0.003, 0.0055, 0.003], Color("9aa65a"), Color("c9b56b"))
		for i in 3:
			mesh.lump(Vector3(0.15 + 0.02 * i, -0.03 + 0.03 * i, 0.03 * sin(i * 2.0)), Vector3.ONE * 0.016, Color("d98fae"), Color("f0c4d2"), 0.1, Basis.IDENTITY, 7)
	else:
		# Held upright over its head like a sail.
		_load.position = Vector3(0, 0.01, box.position.z + 0.02 - head.z)
		mesh.petal(Vector3.ZERO, Vector3(0.1, 1.0, 0.45).normalized(), Vector3(1.0, 0.0, 0.1).normalized(), 0.21, 0.16, [0.5, 0.95, 1.0, 0.9, 0.8, 0.45], Color("6f9a4b"), 0.3, {"cup": 0.25, "sway": 0.0})
	mesh.show_in(_load)
	_load.visible = false


## Some change into white for the winter.
static func coat(animal: String) -> String:
	var is_white: bool = Fauna.KINDS[animal].get("winter", false) and GardenCalendar.season_of(Session.clock.day) == Fauna.WINTER
	return animal + "_winter" if is_white else animal


## How far it may be from the middle of its body to its feet, for a photograph.
func height() -> float:
	return kind["tall"]


## From its toes to the top of the head, crest and all, while it rests.
func head_height() -> float:
	return (_rig.find_children("*", "MeshInstance3D", true, false).front() as MeshInstance3D).get_aabb().end.y


## How much room it takes in the pose it is in now.
func bounds() -> AABB:
	var box := AABB(_places.values()[0], Vector3.ZERO)
	for at: Vector3 in _places.values():
		box = box.expand(at)
	# Wings have no bones at their tips.
	if kind["group"] == Fauna.BUG:
		for part: MeshInstance3D in _rig.find_children("*", "MeshInstance3D", true, false):
			box = box.merge(part.get_aabb())
		return box
	box = box.grow(box.size.length() * 0.1)
	# Nor have ears.
	for part: MeshInstance3D in _rig.find_children("*", "MeshInstance3D", true, false):
		box = box.expand(Vector3(box.get_center().x, part.get_aabb().end.y, box.get_center().z))
	return box


func snap() -> void:
	_blend.clear()
	_air = flying
	_pace = speed
	animate(0.0)


func animate(delta: float) -> void:
	var follow := 1.0 - exp(-ease * delta) if delta > 0.0 else 1.0
	_blend.get_or_add(act, 0.0)
	for known: StringName in _blend:
		_blend[known] = lerpf(_blend[known], float(known == act), follow)
	_air = lerpf(_air, flying, follow)
	_pace = lerpf(_pace, speed, follow)
	_look = _look.lerp(gaze, 1.0 - exp(-4.0 * delta))
	_tuck = lerpf(_tuck, float(is_diving), follow)
	if _load:
		_load.visible = is_carrying
	_stride += speed * delta / float(kind.get("stride", 0.5))
	_sizes.clear()
	if _index.has("fold_l"):
		_pose_bird()
	elif _index.has("hips"):
		_pose_mammal()
	elif _index.has("throat"):
		_pose_frog()
	elif _index.has("arm0_0"):
		_pose_star()
	elif _index.has("core"):
		_pose_chain(delta)
	elif _index.has("fore_l"):
		_pose_flier()
	else:
		_pose_bug()


## How much of this act is in the pose now.
func _of(name_of_act: StringName) -> float:
	return _blend.get(name_of_act, 0.0)


func _calm() -> float:
	return 0.25 if Settings.less_motion else 1.0


## A slow crawl still uses the whole stride. Only shorten it as the animal settles.
func _walking() -> float:
	return smoothstep(0.0, 0.45 * float(kind.get("pace", 0.25)), absf(_pace))


## Holds still, then moves on to the next value in a moment, as a bird turns its head.
func _snatch(rate: float, seed_of: float) -> float:
	var step := time * rate + mood * 7.0 + seed_of
	var i := floorf(step)
	return lerpf(_noise(i), _noise(i + 1.0), smoothstep(0.80, 1.0, step - i))


static func _noise(x: float) -> float:
	return fposmod(sin(x * 12.9898) * 43758.5453, 1.0) * 2.0 - 1.0


static func _euler(x: float, y: float, z := 0.0) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z)))


# Offset along local Z and clearance. During stance the foot travels back
# exactly as fast as the root advances. Ease through lift-off and touchdown.
static func _step_arc(phase: float, stance: float) -> Vector2:
	var cycle := fposmod(phase / TAU, 1.0)
	if cycle < stance:
		return Vector2(cycle - stance * 0.5, 0.0)
	var t := (cycle - stance) / (1.0 - stance)
	return Vector2(cycle - stance * 0.5 - smoothstep(0.0, 1.0, t), sin(PI * t) ** 2)


# --- Birds ----------------------------------------------------------------------------------------

func _pose_bird() -> void:
	var calm := _calm()
	var air := smoothstep(0.0, 1.0, _air)
	var still := 1.0 - _walking()
	var beat_rate: float = kind.get("beat", 3.0)
	var wave := time * beat_rate * TAU + mood
	# Quick power stroke and slower recovery.
	wave -= 0.16 * sin(wave)
	var flap := sin(wave) * beating
	var hops: bool = kind.get("hops", false)
	var walk := (1.0 - air) * (1.0 - still)
	var step := _stride * TAU
	# On the ground it stoops to feed, and in the air it lies flat.
	var feeding := _of(&"eat") + _of(&"probe")
	var dip := maxf(0.0, sin(time * 1.9 + mood)) if not hops else smoothstep(0.1, 0.5, sin(time * 3.1 + mood))
	var stoop := feeding * (0.45 + 0.55 * dip) * (1.0 - air)
	var drumming := 0.0
	var pecking := 0.0
	if act == &"drum":
		# Short rolls with rests between them.
		var roll := fposmod(since, 3.4)
		drumming = (1.0 if roll < 0.75 else 0.0) * _of(&"drum") * sin(time * TAU * 13.0) * maxf(calm, 0.5)
		pecking = -0.35 * smoothstep(0.75, 1.0, roll) * smoothstep(3.4, 3.0, roll)
	elif act == &"peck":
		pecking = _of(&"peck") * pow(maxf(0.0, sin(time * 5.0)), 3.0) * float(sin(time * 0.9 + mood) > -0.2)
	var lean := rad_to_deg(_tilt)
	var body_turn := lerpf(0.0, -(lean - 6.0), air) + rad_to_deg(pitch) * air
	body_turn -= stoop * float(kind.get("stoop", 34.0))
	body_turn += 5.0 * drumming - 9.0 * pecking
	body_turn += float(kind.get("bob", 0.0)) * sin(time * 2.6 + mood) * maxf(0.0, sin(time * 0.6 + mood)) * still * calm * (1.0 - air)
	var body: Vector3 = _rest.body
	var breath := 0.006 * sin(time * 1.7 + mood) * still
	body.y += breath * body.y
	if hops:
		var flight := clampf((fposmod(_stride, 1.0) - 0.28) / 0.72, 0.0, 1.0)
		body.y += body.y * 0.34 * 4.0 * flight * (1.0 - flight) * walk
		body_turn += 6.0 * sin(TAU * flight) * walk
	else:
		body.y += body.y * 0.038 * -cos(step * 2.0) * walk
	body.y -= 0.055 * flap * air * float(kind.get("heave", 1.0))
	body.z += (0.03 * drumming - 0.05 * pecking) * float(kind["tall"])
	var boom := _of(&"boom") * (1.0 - air)
	# It leans forward with its tail up, and stamps.
	body_turn -= 17.0 * boom
	body.y += 0.008 * absf(sin(time * 34.0)) * boom * calm * float(kind["tall"])
	# Shake the feathers now and then.
	var ruffle := _of(&"preen") * 0.5
	var tilt := _euler(body_turn, 0.0, (0.0 if hops else 2.5 * sin(step) * walk))
	# Pivot over the hips when reaching for food. The toes stay on the perch.
	if not is_climbing:
		var pivot := (_rest.leg_l + _rest.leg_r) * 0.5 - _rest.body
		body += (pivot - tilt * pivot) * (1.0 - air)
	_turn("body", tilt, body)
	_pose_neck(air, walk, stoop, drumming, pecking, step)
	var spread := smoothstep(0.05, 0.45, air)
	# The tail opens to brake and to steer.
	_turn("tail", _turns.body * _euler(-lean * 0.12 * air - 14.0 * stoop + (14.0 * absf(sin(time * 1.3)) * float(kind.get("wags", 0.0))) * still - 62.0 * boom, 0.0))
	_size("tail", Vector3(1.0 + 0.7 * boom + (0.55 + 0.45 * (1.0 - beating)) * air, 1.0, 1.0))
	for side in SIDES:
		var out := -1.0 if side == "_l" else 1.0
		var shrug := ruffle * (6.0 + 5.0 * sin(time * 9.0)) if side == "_l" else ruffle * 6.0
		if kind.get("flicks", false):
			# It opens its wings for a moment as it goes, and shows the red.
			shrug += 34.0 * pow(maxf(0.0, sin(time * 2.6 + mood)), 6.0) * (1.0 - air)
		_turn("fold" + side, _turns.body * _euler(0.0, 0.0, -out * -shrug))
		_size("fold" + side, Vector3.ONE * maxf(1.0 - spread, 0.001))
		# The wrist leads the upstroke. The primaries fold back and lag below it,
		# then extend into a broad, nearly straight wing for the power stroke.
		var sweep := float(kind.get("sweep", 38.0))
		var recover := maxf(0.0, cos(wave)) * beating
		var rise := lerpf(float(kind.get("dihedral", 7.0)), 12.0 + sweep * sin(wave), beating)
		var tip := 4.0 + 0.25 * sweep * sin(wave - 0.65) * beating - 24.0 * recover
		var draw_in := (1.0 - spread) * 60.0 + _tuck * 46.0
		var incidence := rad_to_deg(pitch) * 0.5
		_turn("wing" + side, _euler(incidence + 5.0 * cos(wave) * beating, out * (7.0 * recover - draw_in), out * rise))
		_turn("hand" + side, _euler(incidence + 16.0 * cos(wave - 0.35) * beating, -out * (draw_in + 6.0 + 28.0 * recover), out * (rise + tip)))
		_size("wing" + side, Vector3.ONE * maxf(spread, 0.001))
		var stamp := 0.5 * boom * calm
		var phase := time * 34.0 if stamp > walk else step
		_pose_bird_leg(side, air, maxf(walk, stamp), phase + (0.0 if side == "_l" or hops else PI), hops)
	_apply()


func _pose_bird_leg(side: String, air: float, walk: float, step: float, hops: bool) -> void:
	var trails: bool = kind.get("trails", false)
	var leg := "leg" + side
	var foot := "foot" + side
	var hip := _pivot(leg)
	var shin := _rest[foot] - _rest[leg]
	var arc := _step_arc(step, 0.28 if hops else 0.58)
	var lift := arc.y * walk
	var airborne := air * (1.0 - smoothstep(0.8, 1.0, landing))
	# The upper joint is hidden in the plumage. Raise it on the return stroke
	# instead of swinging a straight leg through the ground.
	var target := _rest[foot] + Vector3.BACK * float(kind.get("stride", 0.5)) * arc.x * walk
	target.y += shin.length() * 0.24 * lift
	if hops:
		target.y += maxf(0.0, _places.body.y - _rest.body.y) * (1.0 - air)
	var reach := clampf((target.z - hip.z) / shin.length(), -0.72, 0.72)
	var angle := asin(shin.z / shin.length()) - asin(reach)
	var toes := 16.0 * lift
	if is_climbing:
		angle = deg_to_rad(-float(kind.get("reach", 0.0)) + 14.0 * lift)
		toes += 68.0
	else:
		hip = (target - Basis(Vector3.RIGHT, angle) * shin).lerp(hip, airborne)
	# Long-legged waders trail their feet. Raptors draw them up and unfold
	# them just before touchdown, while the wings are still braking.
	var tuck := lerpf(-86.0 if trails else -76.0, 24.0, landing)
	angle = lerpf(angle, deg_to_rad(tuck), airborne)
	toes = lerpf(toes, lerpf(-70.0 if trails else -41.0, 6.0, landing), airborne)
	_turn(leg, Basis(Vector3.RIGHT, angle), hip)
	_turn(foot, _euler(toes, 0.0))


func _pose_neck(air: float, walk: float, stoop: float, drumming: float, pecking: float, step: float) -> void:
	var calm := _calm()
	var turn := Vector2(_snatch(0.42, 0.0) * 13.0, _snatch(0.55, 3.0) * float(kind.get("turns", 62.0)))
	var sieving := _of(&"filter") * (1.0 - air)
	turn *= (1.0 - air) * (1.0 - walk) * lerpf(0.4, 1.0, calm) * (1.0 - minf(1.0, _of(&"drum") + _of(&"peck") + _of(&"preen") + stoop + _of(&"fish") + sieving))
	turn = turn.lerp(Vector2(rad_to_deg(_look.x), rad_to_deg(_look.y)), minf(1.0, _look.length() * 3.0))
	var head := Vector3(turn.x, turn.y, 0.0)
	if kind.get("tilts", false):
		head.z = _snatch(0.31, 9.0) * 16.0 * (1.0 - air) * calm
	head += Vector3(-46.0, float(kind.get("reaches", 142.0)), 16.0 + 6.0 * sin(time * 7.0)) * _of(&"preen") * (1.0 - air)
	head.x += 16.0 * drumming - 26.0 * pecking - float(kind.get("bow", 52.0)) * stoop
	head.x += (24.0 + 5.0 * sin(time * 11.0)) * _of(&"sing") * (1.0 - air)
	head = head.lerp(Vector3(float(kind.get("dips", -70.0)), 24.0 * sin(time * 1.5 + mood - 0.5), 0.0), sieving)
	var boom := _of(&"boom") * (1.0 - air)
	head.x += 10.0 * boom
	if _bends.size() == 1:
		_turn("neck", _turns.body * _euler(-stoop * 14.0 + 4.0 * sin(step * 2.0) * walk, head.y * 0.25))
	else:
		_pose_long_neck(air, walk, step)
	_turn("head", _euler(head.x - 4.0 * air, head.y, head.z))
	if _index.has("sac_l"):
		# The sacs fill, hum, and sink again.
		var full := boom * smoothstep(0.0, 0.9, fposmod(since, 4.2)) * smoothstep(3.6, 2.7, fposmod(since, 4.2))
		for side in SIDES:
			var out := -1.0 if side == "_l" else 1.0
			_turn("sac" + side, _turns.neck)
			_size("sac" + side, Vector3.ONE * maxf(full * (1.0 + 0.03 * sin(time * 40.0)), 0.001))
			_turn("plume" + side, _turns.neck * _euler(104.0 * (1.0 - boom), 0.0, out * 8.0 * (1.0 - boom)))


## How far a part of the neck turns to point as steeply as it does in flight: 0 degrees is straight
## ahead, 90 straight up, and more leans back.
func _slope(i: int, flies: Array) -> float:
	var part := (_rest[_bends[i + 1]] if i + 1 < _bends.size() else _rest.head) - _rest[_bends[i]]
	return float(flies[i]) - rad_to_deg(atan2(part.y, -part.z))


## A long neck folds back or stretches out in flight, and shoots out at a fish.
func _pose_long_neck(air: float, walk: float, step: float) -> void:
	var hunched := [38.0, 14.0, -66.0]
	var watching := [-34.0, -8.0, -26.0]
	var struck := [-96.0, -84.0, -74.0]
	var fishing := _of(&"fish") * (1.0 - air)
	var sieving := _of(&"filter") * (1.0 - air)
	var sweep := sin(time * 1.5 + mood)
	var round_of := fposmod(since, 8.0)
	var strike := fishing * smoothstep(6.4, 6.52, round_of) * (1.0 - smoothstep(6.9, 7.8, round_of))
	var rest := (0.55 + 0.35 * sin(time * 0.23 + mood)) * (1.0 - fishing) * (1.0 - walk)
	var flies: Array = kind["flies"]
	for i in _bends.size():
		# A flamingo's neck has more joints than a heron's.
		var k := mini(i * 4 / _bends.size(), 2)
		var bend := lerpf(0.0, hunched[k], rest)
		bend = lerpf(bend, watching[k], fishing)
		bend = lerpf(bend, struck[k], strike)
		bend += 7.0 * sin(step * 2.0 + i) * walk
		bend = lerpf(bend, float((kind.get("sieve", [-60.0, -90.0, -104.0]) as Array)[k]) + 3.0 * sin(time * 3.1), sieving)
		_turn(_bends[i], _euler(lerpf(bend * (0.9 if i else 0.7), _slope(i, flies), air), rad_to_deg(_look.y) * 0.2 * i + 13.0 * i * sweep * sieving))


# --- Mammals --------------------------------------------------------------------------------------

func _pose_mammal() -> void:
	var calm := _calm()
	var tall: float = _rest.hips.y
	var swim := _of(&"swim")
	var moving := _walking() * (1.0 - swim) * (1.0 - _air)
	var still := 1.0 - moving
	var step := _stride * TAU
	var bounds: bool = kind.get("bounds", false)
	var waddle: float = kind.get("waddle", 1.0)
	var breath := sin(time * float(kind.get("breath", 2.4)) + mood) * still
	var stand := _of(&"stand")
	var sit := _of(&"sit") + _of(&"groom") + _of(&"nibble") + stand
	var eat := _of(&"eat") + _of(&"sniff") * 0.55
	var dig := _of(&"dig")
	var feel := _of(&"feel") * still
	var climb := 1.0 if is_climbing else 0.0
	sit *= still
	var hips: Vector3 = _rest.hips + Vector3(0, tall * (0.010 * breath - (0.50 - 0.16 * float(kind.get("hands", 1.0))) * sit - 0.10 * climb), tall * 0.10 * sit)
	if id == "red_fox":
		hips.y += tall * 0.055 * (1.0 - sit)
	var body := Vector3((float(kind.get("sits", 46.0)) * sit + 24.0 * stand * still) + 0.8 * breath - 5.0 * dig, 0, 0)
	var waist := Vector3(-0.8 * breath, 0, 0)
	var chest := Vector3(4.0 * sit - 8.0 * feel, 0, 0)
	body.x -= 9.0 * feel
	if bounds:
		# Compress on the hind feet, push off, then land on the forefeet.
		var push := sin(step - 1.2)
		hips.y += tall * (0.34 * maxf(0.0, push) ** 2 - 0.08 * maxf(0.0, cos(step - 0.6))) * moving
		body.x += 11.0 * sin(step - 0.1) * moving
		waist.x -= 15.0 * push * moving
		chest.x -= 6.0 * sin(step + 0.4) * moving
	else:
		hips.y += tall * 0.022 * sin(step * 2.0) * moving
		body += Vector3(0, 3.5 * waddle * sin(step), 2.2 * waddle * sin(step)) * moving
		waist.y -= 4.0 * waddle * sin(step) * moving
		chest.y -= 3.0 * waddle * sin(step) * moving
	if swim > 0.0:
		# The shoulders lead the otter’s undulation, the pelvis follows.
		chest.x += 7.0 * sin(step + 1.2) * swim
		waist.x += 6.0 * sin(step + 0.6) * swim
		body.x += 6.0 * sin(step) * swim
		hips.y += tall * 0.07 * cos(step) * swim
	if act == &"dig":
		body.y += 4.0 * sin(time * 9.0) * dig
	var sail := smoothstep(0.0, 1.0, _air) if _index.has("sail_l") else 0.0
	if sail > 0.0:
		# Flat on the air, with small corrections.
		body = body.lerp(Vector3(rad_to_deg(pitch) + 4.0, 0.0, 3.0 * sin(time * 2.3 + mood) * calm), sail)
		waist *= 1.0 - sail
		chest *= 1.0 - sail
	_turn("hips", _euler(body.x, body.y, body.z), hips)
	_turn("waist", _turns.hips * _euler(waist.x, waist.y))
	_turn("chest", _turns.waist * _euler(chest.x, chest.y))
	_pose_mammal_head(moving, sit, eat, dig, step)
	_pose_tail(moving, sit, climb, step)
	for side in SIDES:
		_pose_paws(side, moving, sit, dig, step, bounds, sail)
		if _index.has("sail_l"):
			_turn("sail" + side, _turns.waist)
			_size("sail" + side, Vector3(maxf(sail, 0.001), 1.0, 1.0) if sail > 0.02 else Vector3.ONE * 0.001)
	_apply()


func _pose_mammal_head(moving: float, sit: float, eat: float, dig: float, step: float) -> void:
	var calm := _calm()
	var still := 1.0 - moving
	var free := still * (1.0 - minf(1.0, eat + dig + _of(&"groom")))
	var turn := Vector2(_snatch(0.30, 1.0) * 9.0, _snatch(0.36, 5.0) * float(kind.get("turns", 34.0))) * free * lerpf(0.4, 1.0, calm)
	turn = turn.lerp(Vector2(rad_to_deg(_look.x), rad_to_deg(_look.y)), minf(1.0, _look.length() * 3.0) * free)
	var sniffing := sin(time * 7.5 + mood) * (_of(&"sniff") + 0.35 * free) * calm
	var down: float = kind.get("bow", 38.0)
	_turn("neck", _turns.chest * _euler(-down * eat * 1.1 - 20.0 * dig - 8.0 * sit + 3.0 * sin(step * 2.0) * moving, turn.y * 0.35))
	if is_climbing and kind.has("hugs"):
		# A sloth can turn its head most of the way round. It looks over one shoulder for a while,
		# and then, without any hurry, over the other.
		var over := clampf(2.2 * sin(time * 0.16 + mood * 5.0), -1.0, 1.0)
		_turn("neck", _turns.chest * Basis(Vector3.BACK, deg_to_rad(48.0 * over)))
		_turn("head", Basis(Vector3.BACK, deg_to_rad(108.0 * over)) * _euler(-70.0 + turn.x * 0.4, 0.0))
		return
	var chew := sin(time * 9.0) * (_of(&"eat") + _of(&"nibble")) * 2.6 * calm
	var wash := _of(&"groom") * still
	_turn("head", _euler(turn.x + sniffing * 3.0 - down * 0.62 * eat - 26.0 * dig + chew - (24.0 + 12.0 * sin(time * 4.2)) * wash - 14.0 * _of(&"nibble") * still, turn.y + 10.0 * sin(time * 1.1) * wash, 4.0 * sin(time * 1.4 + mood) * eat))


func _pose_tail(moving: float, sit: float, climb: float, step: float) -> void:
	var calm := _calm()
	var root: Vector2 = kind.get("tail", Vector2(-20.0, 4.0))
	var held: Vector2 = kind.get("tail_up", root)
	var up := maxf(sit, (1.0 - moving) * float(kind.get("flags", 0.0)))
	var way := root.lerp(held, up * (1.0 - climb))
	# A brush that rises along the back bends away again at its tip.
	var curl := float(kind.get("tail_curl", 0.0)) * up * (1.0 - climb)
	if _index.has("sail_l"):
		# A flat tail steers a glide.
		way = way.lerp(Vector2(14.0, 0.0), smoothstep(0.0, 1.0, _air))
	for i in _tail:
		var sway := (5.0 * sin(step - i * 0.7) * moving + 4.0 * sin(time * 0.9 + mood - i * 0.6) * (1.0 - moving)) * calm
		var paddle := _of(&"swim") * (9.0 + i * 2.0) * sin(step - 0.6 * (i + 1))
		var turn := _euler(paddle + way.x + way.y * i + curl * i * i, sway * (1.0 + 0.3 * i))
		_turn("tail_%d" % i, (_turns.hips if climb else Basis.IDENTITY) * turn)


func _pose_paws(side: String, moving: float, sit: float, dig: float, step: float, bounds: bool, sail := 0.0) -> void:
	var out := -1.0 if side == "_l" else 1.0
	var tall: float = _rest.hips.y
	var stride := float(kind.get("stride", 0.5))
	var arm: Vector3 = _rest["wrist" + side]
	var foot: Vector3 = _rest["foot" + side]
	# A fox stands on its toes, with the pads farther back under the hocks.
	var on_toes := 1.0 - sit if id == "red_fox" else 0.0
	arm.z += 0.065 * tall * on_toes
	foot.z += 0.16 * tall * on_toes
	# Short paired contacts in a bound, overlapping diagonal support at a walk.
	var lead := 0.0 if side == "_l" else PI
	var front := _step_arc(step + (2.1 + out * 0.14 if bounds else lead), 0.35 if bounds else 0.60)
	var hind := _step_arc(step + (0.0 if bounds else lead + PI - 1.12), 0.32 if bounds else 0.60)
	# Tuck the forefeet underneath the chest and bring the longer hind feet
	# outside them as they pass. Keep the pads level throughout contact.
	if bounds:
		# Wrist and ankle heights are 80% and 75% of their respective pad
		# radii in fauna_mammals.py. Leave room for both sets of toes.
		var gap := maxf(0.0, arm.y / 0.8 + foot.y / 0.75 - out * (foot.x - arm.x))
		arm.x -= out * gap * 0.35 * moving
		foot.x += out * gap * 0.75 * moving
	arm += Vector3(-out * tall * 0.055, tall * (0.35 if bounds else 0.20), 0) * front.y * moving
	arm.z += stride * front.x * moving
	foot += Vector3(out * tall * (0.13 if bounds else 0.045), tall * (0.32 if bounds else 0.22), 0) * hind.y * moving
	foot.z += stride * hind.x * moving
	var swim := _of(&"swim")
	arm += Vector3(0, tall * 0.52, tall * 0.42) * swim
	foot += Vector3(out * tall * 0.18, tall * (0.42 + 0.24 * sin(step - 0.6)), tall * 0.62) * swim
	# A sitting animal has its forepaws free.
	var up: float = kind.get("hands", 1.0)
	var chest: Vector3 = _places.chest
	var held := chest + _turns.chest * Vector3(out * tall * 0.20, -tall * 0.30, -tall * 0.62)
	var pole := _turns.chest * Vector3(out * 0.35, -0.2, 1.0)
	var paw_angle := -58.0
	var rabbit := id == "rabbit" or id == "cottontail"
	if rabbit:
		# Let the paws hang under the breast as the spine tips upright.
		# Rabbits don't hold food like squirrels. Only reach up to wash,
		# keeping the elbows below the wrists and the paws outside the fur.
		var reach := smoothstep(0.38, 1.0, _of(&"groom"))
		var wash := sin(time * 8.4)
		held = chest + Vector3(out * 0.25, -0.47, -0.66) * tall
		var muzzle := Vector3(out * 0.20, 0.36 + 0.08 * wash, -0.65)
		held = held.lerp(chest + muzzle * tall, reach)
		held.z -= tall * 0.14 * sin(PI * reach)
		pole = pole.lerp(Vector3(out * 0.25, -1.0, 0.06), sit)
		paw_angle = lerpf(-46.0, 78.0 + 6.0 * wash, reach)
	else:
		if _of(&"groom") > 0.05:
			held = held.lerp(_places.head + _turns.head * Vector3(out * tall * 0.26, -tall * 0.10, -tall * 0.30) + Vector3(0, tall * 0.12 * sin(time * 8.4), 0), _of(&"groom"))
		if _of(&"nibble") > 0.05:
			held = held.lerp(_places.head + _turns.head * Vector3(out * tall * 0.13, -tall * 0.24, -tall * 0.52), _of(&"nibble"))
	arm = arm.lerp(held, sit * up)
	if dig > 0.05:
		arm += Vector3(out * tall * 0.10, tall * 0.18 * maxf(0.0, sin(time * 9.0 + out)), -tall * 0.24 + tall * 0.24 * sin(time * 9.0 + out + 1.2)) * dig
	var feel := _of(&"feel") * (1.0 - moving)
	if feel > 0.05:
		# One hand and then the other, round and round on the bottom.
		var round_by := time * 3.1 + (0.0 if side == "_l" else 2.4)
		arm += Vector3(-out * tall * 0.05 + tall * 0.10 * cos(round_by), -tall * 0.10 + tall * 0.05 * sin(round_by * 2.0), -tall * 0.34 + tall * 0.13 * sin(round_by)) * feel
	if is_climbing:
		# Arms and legs close round the trunk.
		var hug := float(kind.get("hugs", 0.0))
		arm.x *= 1.0 - hug
		foot.x *= 1.0 - hug
	foot.z -= tall * (0.44 if rabbit else 0.30) * sit
	foot.x *= 1.0 + 0.12 * sit
	if sail > 0.0:
		# Wrists and ankles hold the corners of its sail.
		var middle: Vector3 = _places.waist
		arm = arm.lerp(middle + _turns.waist * Vector3(out * tall * 1.24, tall * 0.02, -tall * 0.86), sail)
		foot = foot.lerp(middle + _turns.waist * Vector3(out * tall * 1.18, -tall * 0.04, tall * 0.92), sail)
	# The shoulder blade slides along the ribs with the paw. Take up the
	# remaining reach at the shoulder so the elbow never locks on landing.
	var shoulder := _pivot("arm" + side)
	shoulder.z += 0.38 * stride * front.x * moving
	var span := _span("arm" + side, "elbow" + side, "wrist" + side)
	var support := (1.0 - sit * up) * (1.0 - sail) * (1.0 - swim)
	shoulder = shoulder.lerp(arm + (shoulder - arm).limit_length(span * 0.98), support)
	_bend("arm" + side, "elbow" + side, "wrist" + side, arm, pole, shoulder)
	# Flex on pickup but lead with level toes as the paw comes down.
	var curl := smoothstep(-0.24, 0.08, front.x)
	var droop := paw_angle * sit * up - (38.0 if bounds else 26.0) * curl * front.y * moving
	_turn("wrist" + side, _euler(droop, out * -float(kind.get("splay", 0.0))))
	# Roll the hock up as the leg extends. The ankle, shin and thigh retain
	# their modeled lengths even when the haunches sink into a sitting pose.
	var ankle := _rest["hock" + side] - _rest["foot" + side]
	var heel_dir := ankle.rotated(Vector3.RIGHT, deg_to_rad(19.0 * sit + 14.0 * hind.y * moving - 34.0 * on_toes))
	heel_dir = heel_dir.lerp(Vector3(-out, 0.0, -0.45) * ankle.length(), sail).normalized()
	var hip := _pivot("thigh" + side)
	var leg_span := _span("thigh" + side, "knee" + side, "hock" + side)
	var heel := foot + heel_dir * ankle.length()
	if heel.distance_to(hip) > leg_span * 0.98:
		heel = _joint(foot, hip, ankle.length(), leg_span * 0.98, heel_dir)
	var knee := _turns.hips * Vector3(out * (0.25 + 0.4 * sit), 0.15, -1.0)
	if rabbit:
		# Fold the knees forward over the long hind feet as the hips settle.
		knee = knee.lerp(Vector3(out * 0.18, 0.16, -1.0), sit)
	_bend("thigh" + side, "knee" + side, "hock" + side, heel, knee)
	_aim("hock" + side, foot - _places["hock" + side], _rest["foot" + side] - _rest["hock" + side], Vector3.RIGHT)
	var roll := smoothstep(-0.24, 0.08, hind.x)
	_turn("foot" + side, _euler(-(19.0 if bounds else 15.0) * roll * hind.y * moving, 0.0))


# --- Beetles and grasshoppers ---------------------------------------------------------------------

func _pose_bug() -> void:
	var calm := _calm()
	var air := smoothstep(0.0, 1.0, _air)
	var leaps: bool = kind.get("leaps", false)
	if leaps and (leap >= 0.0 or flying == 0.0):
		air = smoothstep(0.0, 0.14, leap) * (1.0 - smoothstep(0.64, 0.97, leap))
	var moving := _walking() * (1.0 - air)
	var step := _stride * TAU
	var body: Vector3 = _rest.body
	body.y += body.y * 0.05 * sin(step * 2.0) * moving
	var rear := _of(&"display") * (1.0 - air) * (13.0 + 3.0 * sin(time * 1.6))
	var sway := _of(&"sway") * calm
	if sway > 0.01:
		body.x += body.y * 0.22 * sin(time * 2.1 + mood) * (0.6 + 0.4 * sin(time * 0.37)) * sway
	_turn("body", _euler(rear + (14.0 + rad_to_deg(pitch)) * air * (0.4 if leaps else 1.0), 1.4 * sin(step) * moving, 7.0 * sin(time * 2.1 + mood) * sway), body)
	_turn("head", _turns.body * _euler(5.0 * sin(time * 1.3 + mood) * calm + rear * 0.4, (48.0 if kind.get("arms", false) else 6.0) * _snatch(0.3, 2.0) * calm))
	if _index.has("ball"):
		_turn("ball", Basis(Vector3.RIGHT, rolled / BALL), _rest.ball)
	for side in SIDES:
		var out := -1.0 if side == "_l" else 1.0
		_turn("feeler" + side, _turns.head * _euler(9.0 * sin(time * 2.7 + out + mood) * calm, 10.0 * sin(time * 1.9 + out * 2.0) * calm))
		if _index.has("case_l"):
			var open := smoothstep(0.0, 0.35, air)
			_turn("case" + side, _turns.body * _euler(24.0 * open, out * -58.0 * open, out * 34.0 * open))
			var hum := sin(time * TAU * 11.0) * 34.0 * maxf(calm, 0.6)
			if kind.get("roof", false):
				# Its wings are always out, and lie over its back like a roof.
				_turn("wing" + side, _turns.body * _euler(0.0, out * 66.0 * open, out * (6.0 + hum) * open + out * 1.5 * sin(time * 60.0) * _of(&"sing") * calm))
			else:
				_turn("wing" + side, _turns.body * _euler(0.0, out * 72.0 * open, out * (12.0 + hum) * open))
				_size("wing" + side, Vector3.ONE * maxf(smoothstep(0.15, 0.6, air), 0.001))
		for i in 3:
			# Three feet stand while the other three step.
			var suffix := "%d%s" % [i, side]
			var hip := "hip" + suffix
			var knee := "knee" + suffix
			var toe := "toe" + suffix
			var beat := step + (0.0 if (i + int(side == "_l")) % 2 == 0 else PI)
			var arc := _step_arc(beat, 0.56)
			if i == 0 and kind.get("arms", false):
				# The mantis holds both grasping arms off the ground.
				_turn(hip, _turns.body * _euler(0.0, -out * 14.0 * arc.x * moving))
				_turn(knee, _turns[hip])
				_turn(toe, _turns[knee])
				continue
			var target := _step_target(hip, knee, _rest[toe], arc, kind["stride"], moving)
			if i == 2 and _index.has("ball"):
				# Brace the hind pair on the near face as the beetle backs up.
				var normal := Vector3(out * 0.37, -0.36 + 0.28 * arc.x * moving, -1.0).normalized()
				target = _rest.ball + normal * (BALL + 0.006 + 0.008 * arc.y * moving)
			_plant(hip, knee, _rest[toe], target)
			var hang := (-24.0 if i < 2 else -10.0) * air
			if air > 0.0:
				var kick := 64.0 if leaps and i == 2 else 0.0
				var tucked := _turns.body * _euler(kick, out * (i - 1) * 8.0, out * hang)
				_turn(hip, _turns[hip].slerp(tucked, air))
				_turn(knee, _turns[knee].slerp(tucked * _euler(-kick * 1.8, 0.0, out * hang * 1.2), air))
			_turn(toe, Basis.IDENTITY.slerp(_turns[knee] * _euler(0.0, 0.0, out * hang * 0.8), air))
	_apply()


# --- Butterflies, bees and damselflies ------------------------------------------------------------

func _pose_flier() -> void:
	var calm := _calm()
	var air := smoothstep(0.0, 1.0, _air)
	var beat: float = kind.get("beat", 6.0)
	var wave := time * TAU * beat + mood
	var body: Vector3 = _rest.body
	body.y -= 0.022 * sin(wave) * air * float(kind.get("heave", 1.0))
	_turn("body", _euler((float(kind.get("hang", 14.0)) + rad_to_deg(pitch) * 0.5) * air + 1.5 * sin(time * 2.0 + mood) * calm, 0.0), body)
	_turn("head", _turns.body * _euler(4.0 * sin(time * 1.7 + mood) * calm, 0.0))
	_turn("tail", _turns.body * _euler(-7.0 * air + 2.0 * sin(time * 1.5 + mood) * calm, 0.0))
	# At rest the wings open and close slowly, or lie back.
	var rest: Vector2 = kind.get("wings", Vector2(20.0, 72.0))
	var idle := lerpf(rest.x, rest.y, 0.5 + 0.5 * sin(time * 1.15 + mood) * lerpf(0.3, 1.0, calm))
	for side in SIDES:
		var out := -1.0 if side == "_l" else 1.0
		_turn("feeler" + side, _turns.head * _euler(8.0 * sin(time * 2.3 + out) * calm, 0.0))
		for k in 2:
			var pair := ("fore" if k == 0 else "hind") + side
			var phase := wave - k * float(kind.get("lag", 0.35))
			var stroke := 14.0 + float(kind.get("sweep", 52.0)) * sin(phase)
			var lie := float(kind.get("back", 0.0)) * (1.0 - air) * (1.0 if k == 0 else 0.6)
			_turn(pair, _turns.body * _euler(12.0 * cos(phase) * air, out * -lie, out * lerpf(idle, stroke, air)))
	_apply()


# --- Frogs ----------------------------------------------------------------------------------------

func _pose_frog() -> void:
	var calm := _calm()
	var kick := smoothstep(0.0, 0.22, leap) * (1.0 - smoothstep(0.56, 0.98, leap))
	var fall := smoothstep(0.42, 0.74, leap)
	var sing := _of(&"sing") * (1.0 - kick)
	var body: Vector3 = _rest.body
	# The hands reach out first. The elbows then fold to absorb the landing.
	var compress := smoothstep(0.82, 0.96, leap) * (1.0 - smoothstep(0.96, 1.0, leap))
	body.y *= 1.0 - 0.14 * compress + 0.012 * sin(time * 2.1 + mood)
	_turn("body", _euler(20.0 * kick - 26.0 * fall * kick, 3.0 * _snatch(0.12, 1.0) * (1.0 - kick) * calm), body)
	var puff := sing * (0.55 + 0.45 * absf(sin(time * 5.2)))
	# Between songs only its throat flutters.
	_turn("throat", _turns.body)
	_size("throat", Vector3.ONE * maxf(puff, 0.42 + 0.03 * sin(time * 9.0)) if leap < 0.0 else Vector3.ONE * 0.42)
	for side in SIDES:
		var out := -1.0 if side == "_l" else 1.0
		var arm := "arm" + side
		var palm := "palm" + side
		# The webbing is part of the palm mesh. Use the modeled hand contact
		# from fauna_cold.frog, allowing for the slimmer tree frog.
		var hand := Vector3(_rest[arm].x * (0.15 / 0.105), _rest.body.y / 16.5, _rest[arm].z * (0.15 / 0.115))
		var reach := smoothstep(0.0, 0.2, leap) * (1.0 - smoothstep(0.77, 0.97, leap))
		var direction := Vector3(0.36 * out, -0.35 - 0.37 * fall, 0.52 - 1.26 * fall)
		var target := _pivot(arm) + direction * _rest.body.y
		_plant(arm, palm, hand, hand.lerp(target, reach))
		# Extend hip, knee and toes in order. The two shins trail in separate
		# lanes, then fold underneath while the forelimbs take the weight.
		var thigh := "thigh" + side
		var shin := "shin" + side
		var foot := "foot" + side
		_plant(thigh, shin, _rest[foot], _rest[foot])
		var point := smoothstep(0.07, 0.29, leap) * (1.0 - smoothstep(0.62, 0.99, leap))
		_turn(thigh, _turns[thigh].slerp(_euler(8.0, -out * 128.0), kick))
		_turn(shin, _turns[shin].slerp(_euler(-12.0, out * 16.0), kick))
		_turn(foot, _euler(0.0, -out * 155.0 * point) * _euler(12.0 * point, 0.0))
	_apply()


# --- Salamanders, snakes, fish and slugs ------------------------------------------------------------

## A chain from nose to tail. A wave runs back along it, and the legs step in time with that.
##   wave    how far it swings each way, in degrees, and "slack" the share left while it rests
##   turns   how many waves lie along it
##   beats   strokes a second for one that swims in place
##   loops   the wave goes up and down
##   rears   how high the head comes up to look
func _pose_chain(delta: float) -> void:
	var calm := _calm()
	var moving := clampf(absf(_pace) / maxf(float(kind.get("pace", 0.1)) * 0.6, 0.001), 0.0, 1.0)
	var beats: float = kind.get("beats", 0.0)
	# Integrate frequency so a change of speed never jumps the tail phase.
	if beats > 0.0:
		var strokes := maxf(speed, 0.0) / float(kind["stride"])
		_fin_phase += delta * TAU * (beats * (0.55 + 0.45 * moving) + strokes)
	# A salmon drifting downstream still faces and pushes upstream.
	var step := _stride * TAU if beats == 0.0 else _fin_phase
	var wave: float = float(kind.get("wave", 10.0)) * lerpf(float(kind.get("slack", 0.3)), 1.0, moving)
	var bend := TAU * float(kind.get("turns", 1.0))
	var loops: bool = kind.get("loops", false)
	var up := (_of(&"look") + _of(&"sniff") * (0.6 + 0.4 * sin(time * 3.0))) * (1.0 - moving) * float(kind.get("rears", 0.0)) * smoothstep(-0.2, 0.5, sin(time * 0.45 + mood))
	var core: Vector3 = _rest.core
	var ahead := 0
	while _index.has("up_%d" % ahead):
		ahead += 1
	var behind := 0
	while _index.has("back_%d" % behind):
		behind += 1
	var count := float(ahead + behind + 2)
	var middle := float(ahead + 1) / count
	var swing := func(share: float) -> Basis:
		var strength := 1.0 if beats == 0.0 else 0.22 + 0.78 * share * share * 1.4
		var angle := wave * strength * cos(step - share * bend)
		return _euler(angle, 0.0) if loops else _euler(0.0, angle)
	if loops:
		core.y += absf(sin(step - middle * bend)) * core.y * 0.25 * moving
	# A basilisk gets up on its hind legs to run.
	var upright := float(kind.get("upright", 0.0)) * smoothstep(1.5, 3.0, absf(_pace))
	core.y += upright * 0.008 * core.y
	_turn("core", swing.call(middle) * _euler(upright, 0.0), core)
	for i in ahead:
		var share := middle - (i + 1) / count
		_turn("up_%d" % i, swing.call(share) * _euler(upright + up * smoothstep(0.35, 0.95, (i + 1.0) / maxf(ahead, 1.0)), 0.0))
	var nod := _of(&"eat") * (1.0 - moving) * (7.0 + 7.0 * sin(time * 4.2))
	# The head keeps looking where it goes.
	var glance := _snatch(0.3, 2.0) * float(kind.get("turn", 12.0)) * calm * (1.0 - moving)
	_turn("head", Basis.IDENTITY.slerp(swing.call(0.0), 0.45) * _euler(up * 0.25 - nod, glance + rad_to_deg(_look.y) * 0.4))
	for i in behind:
		_turn("back_%d" % i, swing.call(middle + (i + 1) / count))
	for side in SIDES:
		var out := -1.0 if side == "_l" else 1.0
		if _index.has("horn_l"):
			_turn("horn" + side, _turns.head * _euler(9.0 * sin(time * 1.3 + out * 1.7 + mood) * calm, 12.0 * sin(time * 0.9 + out * 2.0) * calm))
		var i := 0
		while _index.has("leg%d%s" % [i, side]):
			var leg := "leg%d%s" % [i, side]
			var shin := "shin%d%s" % [i, side]
			var steps := float(kind.get("steps", 1.0))
			var beat := step * steps + (0.0 if (i + int(side == "_l")) % 2 == 0 else PI)
			if i == 0 and kind.get("claws", false):
				var greet := _of(&"wave") * (1.0 - moving) if side == "_r" else 0.0
				# Out to the side, up high, and down again.
				var beckon := smoothstep(-0.7, 0.8, sin(time * 2.4 + mood)) * greet
				var hold := _turns[_parent[leg]] * _euler(0.0, out * 3.0 * sin(beat) * moving, out * 4.0 * sin(time * 0.8 + out))
				_turn(leg, hold * _euler(40.0 * beckon, out * -34.0 * beckon, out * 26.0 * beckon))
				_turn(shin, _turns[leg] * _euler(20.0 * greet * sin(time * 2.4 + mood), 0.0))
			else:
				var tip := _chain_foot(i, out)
				var arc := _step_arc(beat, 0.66)
				var target := _step_target(leg, shin, tip, arc, float(kind["stride"]) / steps, moving)
				if i == 0 and upright > 0.0:
					# The forelegs come off the ground and hang from the raised chest.
					var hung := _pivot(leg) + _turns[_parent[leg]] * (tip - _rest[leg])
					target = target.lerp(hung, upright / float(kind["upright"]))
				_plant(leg, shin, tip, target)
			i += 1
	_apply()


## Where the soles of the right feet rest, front to back, measured from the lowest points of the
## models in fauna_cold.py, fauna_seaside.py, fauna_lagoon.py and fauna_sea.py. Claws have theirs too.
const FEET := {
	"hermanns_tortoise": [Vector3(0.2350, 0.0041, -0.3714), Vector3(0.2260, 0.0041, 0.2136)],
	"alpine_salamander": [Vector3(0.0947, 0.0032, -0.1625), Vector3(0.0945, 0.0030, 0.0756)],
	"alpine_newt": [Vector3(0.0875, 0.0036, -0.1499), Vector3(0.0875, 0.0033, 0.0709)],
	"green_iguana": [Vector3(0.2020, 0.0035, -0.3172), Vector3(0.2216, 0.0036, 0.1852)],
	"striped_basilisk": [Vector3(0.1047, 0.0031, -0.1804), Vector3(0.1480, 0.0031, 0.0977)],
	"shore_crab": [Vector3(0.1145, 0.0559, -0.1475), Vector3(0.2330, 0.0059, -0.0860), Vector3(0.2402, 0.0058, -0.0122), Vector3(0.2359, 0.0057, 0.0615), Vector3(0.2287, 0.0057, 0.1352)],
	"hermit_crab": [Vector3(0.0483, 0.0385, -0.1927), Vector3(0.1274, 0.0043, -0.1643), Vector3(0.1374, 0.0043, -0.1026)],
	"prawn": [Vector3(0.0432, 0.0045, -0.1192), Vector3(0.0472, 0.0045, -0.0749), Vector3(0.0512, 0.0045, -0.0307), Vector3(0.0552, 0.0045, 0.0137), Vector3(0.0591, 0.0047, 0.0577)],
	"spiny_lobster": [Vector3(0.2337, 0.0066, -0.2891), Vector3(0.2397, 0.0068, -0.1697), Vector3(0.2458, 0.0068, -0.0502), Vector3(0.2519, 0.0068, 0.0692), Vector3(0.2579, 0.0064, 0.1887)],
	"fiddler_crab": [Vector3(0.0477, 0.0387, -0.1237), Vector3(0.1612, 0.0057, -0.0511), Vector3(0.1664, 0.0056, -0.0073), Vector3(0.1632, 0.0055, 0.0365), Vector3(0.1581, 0.0055, 0.0803)],
	"mangrove_crab": [Vector3(0.0853, 0.0534, -0.1116), Vector3(0.1847, 0.0056, -0.0719), Vector3(0.1910, 0.0055, -0.0102), Vector3(0.1872, 0.0054, 0.0514), Vector3(0.1810, 0.0054, 0.1131)],
}


## These rigs end at the shin. The foot is part of its mesh, at the end of
## the lower limb in tools/models/fauna_cold.py (mirrored for the left side).
func _chain_foot(i: int, out: float) -> Vector3:
	if FEET.has(id):
		return FEET[id][i] * Vector3(out, 1.0, 1.0)
	if kind.get("claws", false):
		return Vector3(out * (0.118 + 0.004 * (i - 1)), 0.003, -0.066 + 0.058 * (i - 1))
	if id == "painted_turtle":
		return Vector3(out * 0.240, 0.0272, -0.255) if i == 0 else Vector3(out * 0.225, 0.0272, 0.245)
	var scale_by := _rest.leg0_r.x / 0.024
	return (Vector3(out * 0.108, 0.010, -0.178) if i == 0 else Vector3(out * 0.104, 0.0108, 0.098)) * scale_by


# --- Stars, anemones and urchins ------------------------------------------------------------------

## Arms all round a middle. "star" says what they do:
##   walk    they feel their way with the tips, and creep
##   row     they swing one after the other, as a brittle star rows along
##   sway    they drift in the water
##   spines  each needle leans, all of them toward one side at a time
##   snap    they sink into the tube now and then, and come out slowly
##   pulse   the whole animal beats like a slow heart
func _pose_star() -> void:
	var calm := _calm()
	var moving := clampf(absf(_pace) / maxf(float(kind["pace"]) * 0.6, 0.001), 0.0, 1.0) if float(kind["pace"]) > 0.0 else 0.0
	var core: Vector3 = _rest.core
	var way: String = kind["star"]
	var beat := pow(0.5 + 0.5 * sin(time * 1.9 + mood), 2.0) * calm
	_turn("core", Basis.IDENTITY, core)
	if way == "pulse":
		_size("core", Vector3(1.0 - 0.10 * beat, 1.0 + 0.16 * beat, 1.0 - 0.10 * beat))
	var i := 0
	while _index.has("arm%d_0" % i):
		var out := _rest["arm%d_0" % i] - core
		out = Vector3(out.x, 0.0, out.z).normalized() if Vector2(out.x, out.z).length() > 0.001 else Vector3.FORWARD
		# Turning around "over" lifts the arm, and around the vertical swings it to the side.
		var over := out.cross(Vector3.UP).normalized()
		var k := 0
		var held := Basis.IDENTITY
		while _index.has("arm%d_%d" % [i, k]):
			var bone := "arm%d_%d" % [i, k]
			match way:
				"walk":
					held = held * Basis(over, deg_to_rad((3.0 + 2.0 * k) * maxf(0.0, sin(time * 0.7 + i * 1.3 + mood)) * calm)) * Basis(Vector3.UP, deg_to_rad(3.0 * sin(time * 0.5 + i * 2.1 - k * 0.8) * calm))
				"row":
					var stroke := time * (5.2 if moving > 0.1 else 1.1) + i * TAU * 0.4
					held = held * Basis(Vector3.UP, deg_to_rad(lerpf(7.0, 13.0, moving) * sin(stroke - k * 0.75) * calm)) * Basis(over, deg_to_rad(4.0 * moving * maxf(0.0, cos(stroke)) * float(k == 0)))
				"sway":
					var drift := time * 0.9 + i * 2.4 + mood
					held = held * Basis(over, deg_to_rad((5.0 + 5.0 * k) * sin(drift - k * 0.7) * calm)) * Basis(Vector3.UP, deg_to_rad((6.0 + 4.0 * k) * sin(time * 0.6 + out.x * 2.0 - k * 0.8 + mood) * calm))
				"spines":
					var lean := Vector3(sin(time * 0.33 + mood), 0.0, cos(time * 0.27 + mood * 2.0))
					var axis := Vector3.UP.cross(lean).normalized() if lean.length() > 0.05 else Vector3.RIGHT
					held = Basis(axis, deg_to_rad(9.0 * lean.length() * calm)) * Basis(over, deg_to_rad(5.0 * sin(time * 1.3 + i * 2.4) * calm))
				"snap":
					var turn := fposmod(time + mood * 5.0 + floorf(i / 2.0) * 7.0, 19.0)
					var in_tube := smoothstep(0.0, 0.12, turn) * (1.0 - smoothstep(3.0, 7.0, turn))
					held = Basis(over, deg_to_rad(3.0 * sin(time * 0.8 + i) * calm))
					_size(bone, Vector3(1.0 - 0.75 * in_tube, 1.0 - 0.97 * in_tube, 1.0 - 0.75 * in_tube))
				"pulse":
					held = held * Basis(over, deg_to_rad((10.0 * beat - 4.0) * (1.0 if k == 0 else 0.6))) * Basis(Vector3.UP, deg_to_rad(4.0 * sin(time * 0.7 + i - k * 0.6) * calm))
			_turn(bone, held)
			k += 1
		i += 1
	_apply()


# --- The skeleton ---------------------------------------------------------------------------------

## A sprawling leg needs room to bend as it swings. Narrow its stance just
## enough for both ends of the step to remain within reach.
func _step_target(upper: String, lower: String, tip: Vector3, arc: Vector2, stride: float, moving: float) -> Vector3:
	var root := _rest[upper]
	var span := root.distance_to(_rest[lower]) + _rest[lower].distance_to(tip)
	var offset := tip - root
	# The way the ground runs under it.
	var back := Vector3.LEFT * sidestep if sidestep != 0.0 else Vector3.BACK
	var aside := back.cross(Vector3.UP)
	var radius := sqrt(maxf(0.0, (span * 0.96) ** 2 - offset.y ** 2))
	var forward := maxf(0.0, radius - 0.35 * stride)
	var along := offset.dot(back)
	var depth := minf(absf(along), forward * 0.65)
	var width := sqrt(maxf(0.0, radius ** 2 - (depth + 0.35 * stride) ** 2))
	var center := root + aside * clampf(offset.dot(aside), -width, width) + Vector3.UP * offset.y + back * signf(along) * depth
	return tip.lerp(center + Vector3.UP * span * 0.15 * arc.y + back * stride * arc.x, moving)


## Keep the knee on its modeled side of the leg. Rotate each segment by
## the shortest arc, so that a planted toe doesn't turn with the body.
func _plant(upper: String, lower: String, tip: Vector3, to: Vector3) -> void:
	var root := _pivot(upper)
	var thigh := _rest[lower] - _rest[upper]
	var shin := tip - _rest[lower]
	var pole := thigh.slide((tip - _rest[upper]).normalized())
	var joint := _joint(root, to, thigh.length(), shin.length(), pole)
	_turn(upper, Basis(Quaternion(thigh.normalized(), (joint - root).normalized())))
	_turn(lower, Basis(Quaternion(shin.normalized(), (to - joint).normalized())))


func _pivot(bone: String) -> Vector3:
	var above := _parent[bone]
	return _places[above] + _turns[above] * (_rest[bone] - _rest[above])


## Turns a bone to face this way in the animal's own frame.
func _turn(bone: String, to: Basis, place := Vector3.INF) -> void:
	var above := _parent[bone]
	if place != Vector3.INF:
		_places[bone] = place
		if above != "":
			# Sliding shoulders and bird thighs supply their pivot every pose.
			_rig.set_bone_pose_position(_index[bone], _turns[above].transposed() * (place - _places[above]))
	else:
		_places[bone] = _pivot(bone)
	_turns[bone] = to


func _size(bone: String, size: Vector3) -> void:
	_sizes[bone] = size


func _apply() -> void:
	for bone in _index:
		if not _turns.has(bone):
			continue
		var i := _index[bone]
		var above := _parent[bone]
		if above == "":
			_rig.set_bone_pose_position(i, _places[bone])
			_rig.set_bone_pose_rotation(i, _turns[bone].get_rotation_quaternion())
		else:
			_rig.set_bone_pose_rotation(i, (_turns[above].inverse() * _turns[bone]).get_rotation_quaternion())
		_rig.set_bone_pose_scale(i, _sizes.get(bone, Vector3.ONE))


## Points a bone along a line without rolling it.
func _aim(bone: String, along: Vector3, rest_along: Vector3, across: Vector3, at := Vector3.INF) -> void:
	_turn(bone, _frame(along, across) * _frame(rest_along, Vector3.RIGHT).inverse(), at)


static func _frame(along: Vector3, across: Vector3) -> Basis:
	var y := along.normalized()
	var z := across.cross(y).normalized()
	return Basis(y.cross(z), y, z)


func _span(upper: String, lower: String, end: String) -> float:
	return _rest[upper].distance_to(_rest[lower]) + _rest[lower].distance_to(_rest[end])


## Triangle with fixed bone lengths, bending toward the pole.
static func _joint(from: Vector3, to: Vector3, a: float, b: float, pole: Vector3) -> Vector3:
	var line := to - from
	var reach := clampf(line.length(), absf(a - b) + minf(a, b) * 0.002, (a + b) * 0.999)
	var way := line.normalized()
	var side := (pole - way * pole.dot(way)).normalized()
	var along := (a * a - b * b + reach * reach) / (2.0 * reach)
	return from + way * along + side * sqrt(maxf(a * a - along * along, 0.0))


## Bends two bones so that the end of the second reaches a place.
func _bend(upper: String, lower: String, end: String, to: Vector3, pole: Vector3, at := Vector3.INF) -> void:
	var from := _pivot(upper) if at == Vector3.INF else at
	var a := _rest[lower].distance_to(_rest[upper])
	var b := _rest[end].distance_to(_rest[lower])
	var joint := _joint(from, to, a, b, pole)
	# Elbows bend back and knees bend forward, around the same axis.
	var across := (to - from).cross(pole).normalized() * (-1.0 if upper.begins_with("arm") else 1.0)
	_aim(upper, joint - from, _rest[lower] - _rest[upper], across, at)
	_aim(lower, to - joint, _rest[end] - _rest[lower], across)
	_places[end] = _pivot(end)
