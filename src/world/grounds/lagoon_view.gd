extends "res://src/world/grounds_view.gd"
## The reef shallows, the mangrove boardwalk and the vanilla grove of Lagoon Isle. Small fish
## gather round every grown coral, and at night the water among the mangroves glows where it is
## stirred.

const LAGOON := preload("res://src/world/grounds/lagoon_models.gd")
const VINE_SIZE := 1.75
## How far a fern of size 1 hides what is under it.
const PLANT_REACH := 0.5
const CORAL_REACH := 0.55
const HELICONIA_TOP := Vector3(0.01, 0.90, 0.135)
const CORAL_SIZE := 1.65
const PLANK := 0.42
const PILES := 2.4
## Corals and sponges that were always there, as [model, how many, least and most size].
const REEF := [["brain_coral", 15, 1.0, 1.9], ["sea_fan", 24, 0.95, 1.5], ["tube_sponge", 16, 0.95, 1.6]]
const VINE_LOOKS: Array[String] = ["vanilla_leaves", "vanilla_in_flower", "vanilla_green", "vanilla_ripe"]
const MANGROVES: Array[String] = ["", "mangrove_seedling", "mangrove_sapling", "mangrove_young"]
const BANK_SIZE := 1.5
const FISH := 6
const GLOWS := 18
const GLOW_TIME := 2.6
## How far a gnome wades before the water lights up again.
const GLOW_STEP := 0.7

var _blossoms: Array[Vector3] = []
var _bushes: Array = []
var _vines: Array[Node3D] = []
var _beds: Array[Node3D] = []
var _bank: Array[Node3D] = []
var _frame := Node3D.new()
var _drift := Node3D.new()
var _shoal: MultiMeshInstance3D
var _homes := PackedVector3Array()
var _swum := 0.0
var _glows: Array[Node3D] = []
var _next_glow := 0
var _stirs := -1
var _last_steps: Array[Vector3] = []


func _furnish() -> void:
	_add_boards()
	_add_reef()
	_add_undergrowth()
	for what: String in _work.SPOTS:
		var home := Node3D.new()
		var at := _spot(what)
		home.position = _map.on_ground(at)
		home.rotation.y = _toward(at, _nearest_walk(at))
		match what.get_slice("/", 0):
			"vine":
				_vines.append(home)
				_blossoms.append(home.position + Vector3.UP * 1.12 * VINE_SIZE)
				Props.add_box(_walls, Vector3(0.5, 2.4, 0.5), home.position + Vector3.UP)
			"bed":
				home.rotation.y = _vines.size() + _beds.size() * 1.7
				_beds.append(home)
			"frame":
				home.add_child(_frame)
				Props.add_box(_walls, Vector3(2.0, 1.0, 0.6), home.position + Vector3.UP * 0.4, Basis(Vector3.UP, home.rotation.y))
			"drift":
				home.add_child(_drift)
				_welcome(_drift, "drift_line", 1.6)
			"bank":
				_add_bank(at)
		add_child(home)
	for i in GLOWS:
		var glow := Node3D.new()
		var swirl := FindMesh.new()
		LAGOON.add_swirl(swirl, 0.0)
		swirl.show_in(glow)
		var view: MeshInstance3D = glow.get_child(0)
		view.material_override = LAGOON.glow_material()
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.visible = false
		add_child(glow)
		_glows.append(glow)


## Planks across the way, on low piles at both edges.
func _add_boards() -> void:
	var planks: Array[Transform3D] = []
	var tints: Array[Color] = []
	var piles: Array[Transform3D] = []
	var stem := PackedVector2Array(_map.land["boards"][0].map(MapData.point_of))
	for line: Array in _map.land["boards"]:
		var curve := Curve2D.new()
		for point: Array in line:
			curve.add_point(MapData.point_of(point))
		var long := curve.get_baked_length()
		var count := roundi(long / PLANK)
		for i in count:
			var pose := curve.sample_baked_with_rotation((i + 0.5) * long / count)
			var at := pose.origin
			if planks.size() > 0 and line != _map.land["boards"][0] and at.distance_to(stem[-1]) < 0.9:
				continue
			var way := pose.x
			var turn := Basis(Vector3.UP, -way.angle() + PI / 2.0 + _rng.randf_range(-0.025, 0.025))
			planks.append(Transform3D(turn.scaled_local(Vector3(_rng.randf_range(0.94, 1.03), 1.0, 1.0)), _map.on_ground(at) + Vector3.UP * (0.03 + _rng.randf_range(0.0, 0.02))))
			tints.append(Color.WHITE.darkened(_rng.randf() * 0.12))
			if i % roundi(PILES / PLANK) == 2:
				for side: float in [-1.0, 1.0]:
					var foot := at + way.orthogonal() * side * 1.12
					piles.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), _map.on_ground(at) + Vector3(foot.x - at.x, -1.15 + _rng.randf_range(0.0, 0.14), foot.y - at.y)))
	BoundaryKit.batch(self, Landmark.DECK, planks, tints)
	Props.draw_many(self, GardenKit.mesh(Landmark.PILE), Color.WHITE, piles).material_override = GardenKit.painted(GardenKit.Finish.JOINERY, Color.WHITE)


func _is_clear(at: Vector2, margin: float) -> bool:
	return _map.path_distance(at) > margin and _work.SPOTS.values().all(func(spot: Array) -> bool: return at.distance_to(spot[1]) > margin + 0.9)


## Corals in small groups over the whole flat, and a few of them near each other.
func _add_reef() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var taken := PackedVector2Array()
	for kind: Array in REEF:
		var poses: Array[Transform3D] = []
		for i in 900:
			if poses.size() == kind[1]:
				break
			var at := Vector2(rng.randf_range(38.0, 70.0), rng.randf_range(-24.0, 35.0))
			var deep := _map.sea - _map.height_at(at.x, at.y)
			if deep < 0.4 or deep > 0.95 or at.length() > 70.0 or not _is_clear(at, 1.5) or Array(taken).any(func(other: Vector2) -> bool: return other.distance_to(at) < 1.6):
				continue
			var size := rng.randf_range(kind[2], kind[3])
			taken.append(at)
			poses.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), _map.on_ground(at) + Vector3.DOWN * 0.05 * size))
			if kind[0] == "brain_coral" and poses.size() % 3 == 0:
				_homes.append(poses[-1].origin)
			_bushes.append([at, size * CORAL_REACH])
		_draw_plants(_mesh_of(kind[0]), poses)
	_shoal = _draw_plants(_mesh_of("reef_fish"), [])


## Ferns and lobster claws in the shade of the grove.
func _add_undergrowth() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var middle := MapData.point_of(_map.land["grounds"]["vanilla"]["lobes"][0])
	for kind: Array in [["sword_fern", 70, 1.1, 1.9, 1.5], ["heliconia", 13, 1.5, 2.1, 2.0]]:
		var poses: Array[Transform3D] = []
		var tints: Array[Color] = []
		for i in 900:
			if poses.size() == kind[1]:
				break
			var at := middle + Vector2.from_angle(rng.randf() * TAU) * 15.0 * sqrt(rng.randf())
			if at.length() < MapData.EDGE_RADIUS + 1.5 or not _map.is_dry(at) or not _is_clear(at, kind[4]) or poses.any(func(pose: Transform3D) -> bool: return Vector2(pose.origin.x, pose.origin.z).distance_to(at) < kind[4] * 0.8):
				continue
			poses.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(kind[2], kind[3])), _map.on_ground(at)))
			tints.append(Color.WHITE.darkened(rng.randf() * 0.18))
		_draw_plants(_mesh_of(kind[0]), poses, tints)
		for pose in poses:
			_bushes.append([Vector2(pose.origin.x, pose.origin.z), PLANT_REACH * pose.basis.get_scale().x])
		if kind[0] == "heliconia":
			for pose in poses:
				_blossoms.append(pose * HELICONIA_TOP)


func thickets() -> Array:
	return _bushes


## The tops of the vanilla posts and of the red lobster claws.
func seats() -> Array[Vector3]:
	return _blossoms


## Where the mangrove seedlings are set, in two crooked rows.
func _add_bank(middle: Vector2) -> void:
	for i in _work.SEEDLINGS:
		var at := middle + Vector2((i % 5 - 2) * 1.05 + 0.25 * sin(i * 2.3), (i / 5 - 0.5) * 1.5 + 0.3 * cos(i * 1.9)).rotated(0.6)
		var home := Node3D.new()
		home.position = _map.on_ground(at)
		home.rotation.y = i * 1.9
		add_child(home)
		_bank.append(home)


# --- What changes ---------------------------------------------------------------------------------

func _show(day: int, hour: float, market: Market) -> void:
	for i in _vines.size():
		var look: int = _work.vine(i, day, hour, market)
		if look == _work.Vine.FLOWER and _work.mark(_work.GARDEN, "vine/%d" % i, market) == market.nights:
			look = _work.Vine.GREEN
		_welcome(_vines[i], VINE_LOOKS[look], VINE_SIZE)
	var swimming := _homes.slice(0, REEF[0][1] / 3)
	for i in _beds.size():
		var stage: int = _work.coral(i, market)
		_welcome(_beds[i], "coral_bare" if stage == _work.Coral.BARE else "coral_young" if stage == _work.Coral.YOUNG else ["staghorn_coral", "elkhorn_coral"][i % 2], CORAL_SIZE)
		if stage == _work.Coral.GROWN:
			swimming.append(_beds[i].position)
	_homes = swimming
	_shoal.multimesh.instance_count = _homes.size() * FISH
	for i in _shoal.multimesh.instance_count:
		_shoal.multimesh.set_instance_color(i, Color.WHITE)
	_swim()
	_welcome(_frame, "coral_frame_empty" if not _work.is_hanging(market) else "coral_frame_young" if _work.nights_to_hang(market) > 0 else "coral_frame_ripe", 1.6)
	_drift.visible = _work.is_offered("drift", day, hour, market)
	for i in _bank.size():
		_welcome(_bank[i], MANGROVES[_work.mangrove(i, market)], BANK_SIZE)
	var stirs := maxi(_work.mark(_work.GARDEN, "stirs", market), 0)
	if _stirs >= 0 and stirs > _stirs:
		for i in 5:
			_light_up(_spot("glow") + Vector2.from_angle(i * 1.3) * 0.32 * i, 1.0 + 0.5 * i)
	_stirs = stirs


func _state() -> String:
	return "%s %s %s" % [super(), Session.clock.hour >= _work.NOON, _work.is_dark(Session.clock.hour)]


func _animate(delta: float) -> void:
	if not Settings.less_motion:
		_swum += delta
	var eye := get_viewport().get_camera_3d()
	if eye and eye.global_position.x > 20.0:
		_swim()
	if _work.is_dark(Session.clock.hour):
		_follow_walkers()


## A burst of strokes and a glide. Follow the tangent of each oval so the
## fish turn with the current, rising and dipping as they pass the coral.
func _swim() -> void:
	for i in _shoal.multimesh.instance_count:
		var home := _homes[i / FISH]
		var pace := (0.32 + 0.06 * (i % 5)) * (1.0 if i % 2 else -1.0)
		var surge := _swum * 1.8 + 1.7 * i
		var angle := (_swum + 0.34 * sin(surge)) * pace + i * 1.9
		var wide := 0.75 + 0.16 * (i % 4)
		var deep := wide * 0.81
		var at := Vector3(cos(angle) * wide, 0.07 * sin(2.0 * angle + i), sin(angle) * deep)
		var ahead := Vector3(-sin(angle) * wide, 0.14 * cos(2.0 * angle + i), cos(angle) * deep).normalized() * signf(pace)
		var side := ahead.cross(Vector3.UP).normalized()
		var stroke := 0.14 * sin(_swum * 9.0 + i) * (0.6 + 0.4 * cos(surge))
		var turn := Basis(ahead, side.cross(ahead), side).rotated(Vector3.UP, stroke)
		var center := Vector3(home.x, _map.sea - 0.2, home.z)
		_shoal.multimesh.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * (0.95 + 0.1 * (i % 3))), center + at))


# --- Glowing water --------------------------------------------------------------------------------

## The water among the mangroves lights up round everyone who wades there.
func _follow_walkers() -> void:
	_last_steps.resize(walkers.size())
	for i in walkers.size():
		var at := Vector3(walkers[i].x, walkers[i].y, walkers[i].z)
		if walkers[i].w < 0.5 or at.y > _map.sea - 0.1 or at.y < _map.sea - 3.0 or at.distance_to(_last_steps[i]) < GLOW_STEP:
			continue
		_last_steps[i] = at
		if _map.ground_at(Vector2(at.x, at.z)) == "mangroves":
			_light_up(Vector2(at.x, at.z), 1.0)


func _light_up(at: Vector2, size: float) -> void:
	var glow := _glows[_next_glow]
	_next_glow = (_next_glow + 1) % GLOWS
	glow.position = Vector3(at.x, _map.sea + 0.03, at.y)
	glow.rotation.y = at.x * 7.0 + at.y
	glow.visible = true
	glow.scale = Vector3.ONE * 0.5 * size
	var view: MeshInstance3D = glow.get_child(0)
	view.transparency = 0.0
	var tween := glow.create_tween().set_parallel()
	tween.tween_property(glow, "scale", Vector3(1.9, 1.0, 1.9) * size, GLOW_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(view, "transparency", 1.0, GLOW_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.chain().tween_callback(func() -> void: glow.visible = false)
