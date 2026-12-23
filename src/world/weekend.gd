extends Node3D
## The two possible views for Clover, and Bramble's tea things.
const DAYS := preload("res://src/garden/first_days.gd")
const WOOD := Color("995434")
const GOLD := Color("efab42")
const BLUE := Color("308acc")
const IVORY := Color("fff1ca")
const RED := Color("bf3941")

var _bundle := Node3D.new()
var _stakes: Dictionary[String, Node3D] = {}
var _rails: Dictionary[String, Node3D] = {}
var _blanket := Node3D.new()
var _runner := Node3D.new()
var _bow := Node3D.new()
var _daisy := Node3D.new()
var _light := OmniLight3D.new()
var _cups: Array[Node3D] = []


func build(map: MapData) -> void:
	for prop in [_bundle, _blanket, _runner]:
		add_child(prop)
	_bundle.position = map.on_ground(DAYS.KIT)
	for i in 3:
		Paint.part(_bundle, Paint.rounded(Vector3(0.88, 0.13, 0.39)), WOOD.lightened(i * 0.12),
			Vector3(0, i * 0.13 + 0.07, 0), Vector3(0, i * 4, 0))
	for side in [-1, 1]:
		Paint.part(_bundle, Paint.rounded(Vector3(0.09, 0.45, 0.52)), BLUE, Vector3(0.28 * side, 0.2, 0))
	Paint.part(_bundle, Paint.tube(0.035, 0.035, 0.78), WOOD, Vector3(0, 0.68, 0))
	var note := Paint.part(_bundle, Paint.rounded(Vector3(0.58, 0.4, 0.04)), IVORY, Vector3(0, 0.83, 0.06), Vector3(-9, -24, -6))
	Paint.part(note, Paint.ball(0.045), RED, Vector3(0, 0.14, 0.03))
	for i in 3:
		Paint.part(note, Paint.box(Vector3(0.42 - i * 0.06, 0.016, 0.01)), WOOD, Vector3(0, 0.05 - i * 0.07, 0.023))
	for site: String in DAYS.SITES:
		var stake := Node3D.new()
		add_child(stake)
		stake.position = map.on_ground(DAYS.SITES[site])
		if site == "cottage":
			stake.rotation.y = PI / 2.0
		_stakes[site] = stake
		Paint.part(stake, Paint.tube(0.076, 0.06, 0.92, 10), BLUE, Vector3.UP * 0.44)
		Paint.part(stake, Paint.ball(0.099), GOLD, Vector3.UP * 0.89)
		var rail := Node3D.new()
		stake.add_child(rail)
		_rails[site] = rail
		Paint.part(rail, Paint.rounded(Vector3(1.08, 0.14, 0.21)), WOOD, Vector3.UP * 1.05)
		for side in [-1, 1]:
			Paint.part(rail, Paint.tube(0.04, 0.04, 0.48), GOLD, Vector3(side * 0.16, 0.82, 0), Vector3(0, 0, -43 * side))
			Paint.part(rail, Paint.ball(0.105), GOLD, Vector3(side * 0.52, 1.05, 0))
	_checked(_blanket, 8, 6, 0.23)
	_runner.position = map.on_ground(map.market + Vector2(0.4, 0)) + Vector3.UP * 0.447
	_checked(_runner, 6, 6, 0.15)
	for token in [_bow, _daisy]:
		_runner.add_child(token)
		token.position = Vector3(0, -0.17, -0.76)
	for side in [-1, 1]:
		Paint.part(_bow, Paint.ball(0.14), BLUE, Vector3(side * 0.13, 0, 0), Vector3.ZERO, Vector3(1, 0.75, 0.47))
		Paint.part(_bow, Paint.rounded(Vector3(0.08, 0.19, 0.04)), BLUE, Vector3(side * 0.06, -0.11, 0), Vector3(0, 0, side * 23))
	Paint.part(_bow, Paint.ball(0.075), GOLD, Vector3(0, 0, -0.06))
	for i in 8:
		Paint.part(_daisy, Paint.ball(0.075), IVORY, Vector3(cos(i * PI / 4), sin(i * PI / 4), 0) * 0.12)
	Paint.part(_daisy, Paint.ball(0.096), GOLD, Vector3(0, 0, -0.045))
	for side in [-1, 1]:
		var at := Vector3(0.31 * side, 0.03, 0.15)
		Paint.part(_blanket, Paint.tube(0.16, 0.19, 0.04), BLUE, at)
		Paint.part(_blanket, Paint.tube(0.08, 0.12, 0.16), IVORY, at + Vector3.UP * 0.09)
		Paint.part(_blanket, Paint.tube(0.104, 0.104, 0.012), WOOD, at + Vector3.UP * 0.17)
	var lamp := Vector3(0.64, 0.26, -0.37)
	Paint.part(_blanket, Paint.tube(0.13, 0.13, 0.34, 8), GOLD, lamp).material_override = Paint.toon(GOLD, GOLD, 1.5)
	for side in [-1, 1]:
		Paint.part(_blanket, Paint.tube(0.17, 0.13, 0.1, 8), WOOD, lamp + Vector3.UP * side * 0.19)
	_blanket.add_child(_light)
	_light.position = lamp + Vector3.UP * 0.3
	_light.light_color = GOLD
	_light.omni_range = 3.0
	var stand: Vector2 = map.stalls.bramble
	var out := (stand - map.market).normalized()
	var tray := Node3D.new()
	add_child(tray)
	tray.position = map.on_ground(stand + out * 0.92) + Vector3.UP * 0.65
	tray.rotation.y = atan2(out.x, out.y)
	for side in [-1, 1]:
		var cup := Node3D.new()
		tray.add_child(cup)
		_cups.append(cup)
		cup.position.x = side * 0.16
		var china := BLUE if side == -1 else IVORY
		Paint.part(cup, Paint.tube(0.06, 0.086, 0.13), china, Vector3.UP * 0.065)
		Paint.part(cup, Paint.tube(0.09, 0.09, 0.014), GOLD, Vector3.UP * 0.132)
		Paint.part(cup, Paint.tube(0.078, 0.078, 0.01), WOOD, Vector3.UP * 0.137)
		var handle := TorusMesh.new()
		handle.inner_radius = 0.026
		handle.outer_radius = 0.041
		Paint.part(cup, handle, china, Vector3(side * 0.085, 0.071, 0), Vector3(90, 0, 0))
	Session.garden_changed.connect(_raise_cups)


func _raise_cups(patch: Dictionary) -> void:
	if Settings.less_motion or (patch.get("find") not in DAYS.TOASTS and patch.get("find") != "tea"):
		return
	for cup in _cups:
		var start := cup.position
		var raised := Vector3(signf(start.x) * 0.092, 0.23, 0.0)
		var motion := cup.create_tween().set_trans(Tween.TRANS_SINE)
		motion.tween_property(cup, "position", raised, 0.55)
		motion.tween_interval(0.8)
		motion.tween_property(cup, "position", start, 0.65)


func _checked(parent: Node3D, width: int, depth: int, step: float) -> void:
	var square := Paint.box(Vector3(step, 0.012, step))
	var patches := Node3D.new()
	for x in width:
		for z in depth:
			Paint.part(patches, square, [IVORY, Color("ef9280"), RED][x % 2 + z % 2],
				Vector3(x - width * 0.5 + 0.5, 0, z - depth * 0.5 + 0.5) * step)
	var cloth := MeshInstance3D.new()
	cloth.mesh = Paint.fused(patches)
	patches.free()
	parent.add_child(cloth)


func refresh(map: MapData) -> void:
	var first := Session.garden.first_days
	_bundle.visible = not first.kit
	for site in _stakes:
		_stakes[site].visible = first.kit
		for part: MeshInstance3D in _rails[site].get_children():
			part.transparency = 0.0 if site == first.perch else 0.48
	_runner.visible = Session.clock.day >= 7
	_blanket.visible = _runner.visible and (Session.clock.day == 7 or first.toast == "")
	for cup in _cups:
		cup.visible = _runner.visible
	if _blanket.visible:
		var sheltered := Session.today().is_wet() or Session.today().kind in [DayWeather.Kind.HAIL, DayWeather.Kind.SNOW]
		var spot: Vector2 = map.stalls.bramble + Vector2(0.98, 0.0) if sheltered else map.market + Vector2(2.15, -0.35)
		_blanket.position = map.on_ground(spot) + Vector3.UP * 0.025
	_bow.visible = first.toast == "friends"
	_daisy.visible = first.toast == "garden"


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or not Session.is_active():
		return
	_light.light_energy = SkyRig.darkness(Session.clock.hour) * 2.0
	var eye := get_viewport().get_camera_3d()
	for site in _stakes:
		var set_here := Session.garden.first_days.perch == site
		var preview := eye != null and eye.global_position.distance_to(_stakes[site].global_position) < 3.4
		_rails[site].visible = set_here or preview
