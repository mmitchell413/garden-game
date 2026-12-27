extends Node3D
## Visual clues are derived from the saved outing. No timers grant progress.
const DAYS := preload("res://src/garden/discoveries.gd")
const FLIGHT := preload("res://src/world/butterfly_flight.gd")
const VISITORS := preload("res://src/world/visitors.gd")
const BLOSSOM := preload("res://assets/models/wildlife/blossom.glb")
const FROG := preload("res://assets/models/wildlife/frog.glb")
const GUESTS := [preload("res://assets/models/wildlife/snail.glb"), preload("res://assets/models/wildlife/ladybug.glb"), FROG]
const FEATHERS := [Color("399cd8"), Color("d87c43"), Color("ffefad")]
const PETALS := [Color("ef92bd"), Color("ada0ff"), Color("fff0af")]
const GOLD := Color("ffc255")
const RED := Color("e93846")
const OAK := Color("974f2f")
var _blooms: Array[Node3D] = []
var _frog: MeshInstance3D
var _at_night := false
var _cooldown := 0.0
var _time := 0.0
var _moths: Array[MeshInstance3D] = []


func _place(map: MapData, point: Vector2) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = map.on_ground(point)
	return root


func refresh(map: MapData) -> void:
	for old in get_children():
		old.hide()
		old.queue_free()
	_blooms.clear()
	_moths.clear()
	_frog = null
	_time = 0.0
	_cooldown = 0.0
	_at_night = Session.clock.hour >= Market.FIREFLY_HOUR
	var outing := Session.garden.outing
	var first := Session.garden.first_days
	if outing.day != Session.clock.day:
		return
	if outing.finished.has("ribbon"):
		var bow := _place(map, map.stalls.pip)
		bow.position += Vector3(-0.16, 1.43, -1.56)
		bow.rotation.y = 1.18
		for side in [-1, 1]:
			Paint.part(bow, Paint.ball(0.18), RED, Vector3(side * 0.17, 0, 0), Vector3.ZERO, Vector3(1, 0.75, 0.4))
			Paint.part(bow, Paint.rounded(Vector3(0.11, 0.35, 0.035)), RED, Vector3(side * 0.1, -0.16, 0), Vector3(0, 0, side * 22))
		Paint.part(bow, Paint.ball(0.09), GOLD, Vector3(0, 0, 0.04))
	if outing.feather >= 0 and first.perch != "":
		var plume := _place(map, first.spot("call"))
		plume.rotation.y = PI / 2 if first.perch == "cottage" else 0.0
		_feather(plume, Vector3(0.41, 1.25, 0), outing.feather)
	match outing.id:
		"bath":
			var bowl := _place(map, DAYS.BATH)
			var stone := Color("c99c79")
			Paint.part(bowl, Paint.tube(0.27, 0.12, 0.77), stone, Vector3.UP * 0.38)
			Paint.part(bowl, Paint.tube(0.35, 0.58, 0.16), stone, Vector3.UP * 0.8)
			Paint.part(bowl, Paint.tube(0.51, 0.51, 0.018), Color("75cef0") if outing.done else OAK, Vector3.UP * 0.88)
			if outing.done:
				for i in outing.variant + 1:
					var at := Vector3(cos(i * 2.1) * 0.33, 1, sin(i * 2.1) * 0.33)
					Paint.part(bowl, Paint.ball(0.14), OAK, at)
					Paint.part(bowl, Paint.ball(0.11), RED, at + Vector3(0, 0, 0.052))
					Paint.part(bowl, Paint.ball(0.103), OAK, at + Vector3(0, 0.145, 0))
					for side in [-1, 1]:
						Paint.part(bowl, Paint.ball(0.019), Color.BLACK, at + Vector3(side * 0.052, 0.16, 0.087))
					Paint.part(bowl, Paint.tube(0.032, 0, 0.09), GOLD, at + Vector3(0, 0.128, 0.125), Vector3(90, 0, 0))
		"moths":
			var patch := _place(map, DAYS.MOTHS[outing.variant])
			for i in 5:
				var foot := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.37
				var h := 0.82 + 0.19 * sin(i * 2.4)
				Paint.part(patch, Paint.tube(0.018, 0.018, h), Color("498c4e"), foot + Vector3.UP * h / 2)
				var bloom := GardenKit.part(patch, BLOSSOM, GardenKit.Finish.BOTANICAL, Color("e5d2fc"),
					foot + Vector3.UP * h, Vector3(12, i * 56, -11), Vector3.ONE * 0.21)
				if _at_night:
					bloom.material_override = Paint.toon(Color("ac91d4"), Color("aba2ee"), 0.42)
					if outing.done:
						# White ermine moths, with a little lamplight on each wing.
						var moth := FLIGHT.butterfly(patch, Market.WINGS.ORIGINAL + 3)
						_moths.append(moth)
						for wing: MeshInstance3D in moth.get_children():
							wing.material_override = Paint.toon(Color("a7bdd5"), Color("d9e9ff"), 0.46)
		"frog":
			var pad := _place(map, DAYS.FROG)
			pad.position.y = maxf(MapData.WATER_LEVEL, pad.position.y) + 0.085
			Paint.part(pad, Paint.tube(0.46, 0.47, 0.07), Color("629447"))
			_frog = GardenKit.part(pad, FROG, GardenKit.Finish.WILDLIFE, Color.WHITE, Vector3.UP * 0.04, Vector3(0, -145, 0))
			GardenKit.part(pad, BLOSSOM, GardenKit.Finish.BOTANICAL, PETALS[outing.variant],
				Vector3(0.28, 0.074, 0), Vector3.ZERO, Vector3.ONE * 0.16)
		"ribbon":
			if not outing.done and not outing.stage:
				for i in 4:
					var scrap := _place(map, Vector2(0.35, 12.1).lerp(DAYS.RIBBON, i / 3.0))
					Paint.part(scrap, Paint.rounded(Vector3(0.38, 0.06, 0.14)), RED, Vector3.UP * 0.12, Vector3(0, i * 33, -12))
					if i == 3:
						Paint.part(scrap, Paint.tube(0.028, 0.028, 0.83), OAK, Vector3.UP * 0.4)
						for side in [-1, 1]:
							Paint.part(scrap, Paint.rounded(Vector3(0.15, 0.57, 0.05)), RED, Vector3(side * 0.11, 0.61, 0), Vector3(0, 0, side * 28))
		"bells":
			for point in [Vector2(3.0, -14.6), Vector2(6.6, -14.1), DAYS.BELLS]:
				var stems := _place(map, point)
				_blooms.append(stems)
				for side in [-1, 1]:
					var height: float = (1.05 if point == DAYS.BELLS else 0.64) + 0.085 * side
					Paint.part(stems, Paint.tube(0.026, 0.015, height), Color("569244"), Vector3(side * 0.14, height / 2, 0))
					var at := Vector3(side * 0.14, height, 0)
					Paint.part(stems, Paint.tube(0.15, 0.046, 0.22), PETALS[outing.variant], at, Vector3(0, 0, -side * 20))
					Paint.part(stems, Paint.ball(0.07), GOLD, at - Vector3.UP * 0.12)
		"feather":
			if not outing.stage:
				_feather(_place(map, DAYS.FEATHERS[outing.variant]), Vector3.UP * 0.31, outing.variant)
	var waiting := outing.awaiting_frame(Session.clock.hour, Session.garden.market)
	if waiting or outing.displayed >= 0:
		_frame(_place(map, DAYS.FRAME), outing.displayed, not waiting, _at_night)
	Paint.shelter(self)


func _feather(root: Node3D, at: Vector3, index: int) -> void:
	Paint.part(root, Paint.tube(0.015, 0.009, 0.63), GOLD, at, Vector3(0, 0, -28))
	for side in [-1, 1]:
		Paint.part(root, Paint.ball(0.27), FEATHERS[index].lightened(0.14 * (side + 1)), at + Vector3(side * 0.044, 0.06, 0),
			Vector3(0, 0, -28), Vector3(0.21, 1, 0.17))


func _frame(root: Node3D, variant: int, revealed: bool, night: bool) -> void:
	root.rotation.y = 0.68
	for side in [-1, 1]:
		Paint.part(root, Paint.rounded(Vector3(0.09, 1.56, 0.1)), OAK, Vector3(side * 0.62, 0.74, 0))
		Paint.part(root, Paint.rounded(Vector3(1.41, 0.11, 0.2)), OAK, Vector3(0, 1.05 + side * 0.43, 0))
		Paint.part(root, Paint.ball(0.1), GOLD, Vector3(side * 0.62, 1.57, 0)).material_override = Paint.toon(GOLD, GOLD, 1.4 if night else 0.2)
	if night:
		var lamp := OmniLight3D.new()
		root.add_child(lamp)
		lamp.position = Vector3(0, 1.42, -0.5)
		lamp.light_color = GOLD
		lamp.omni_range = 4.0
		lamp.light_energy = 2.0
	if not revealed:
		return
	var scene := Node3D.new()
	root.add_child(scene)
	scene.position.y = 0.675
	Paint.part(scene, Paint.tube(0.47, 0.45, 0.07), Color("72a246"))
	GardenKit.part(scene, GUESTS[variant], GardenKit.Finish.WILDLIFE, Color.WHITE, Vector3(0.16, 0.045, 0), Vector3(0, -150, 0), Vector3.ONE * (0.72 if variant == 2 else 1.12))
	match variant:
		0:
			Paint.part(scene, Paint.tube(0.135, 0.08, 0.36), Color("fff1bd"), Vector3(-0.23, 0.21, 0))
			Paint.part(scene, Paint.ball(0.25), RED, Vector3(-0.23, 0.41, 0), Vector3.ZERO, Vector3(1, 0.62, 1))
			Paint.part(scene, Paint.rounded(Vector3(0.11, 0.19, 0.055)), OAK, Vector3(-0.23, 0.14, -0.102))
		1:
			var fruit := Vector3(-0.21, 0.25, 0)
			GardenKit.part(scene, GardenKit.TOMATO, GardenKit.Finish.BOTANICAL, RED, fruit, Vector3.ZERO, Vector3.ONE * 0.22)
			GardenKit.part(scene, GardenKit.CALYX, GardenKit.Finish.BOTANICAL, Color.WHITE, fruit, Vector3.ZERO, Vector3.ONE * 0.22)
		2:
			GardenKit.part(scene, BLOSSOM, GardenKit.Finish.BOTANICAL, PETALS[0],
				Vector3(-0.22, 0.11, 0), Vector3(26, 0, 0), Vector3.ONE * 0.21)
	if not Settings.less_motion:
		scene.scale = Vector3.ONE * 0.05
		scene.create_tween().tween_property(scene, "scale", Vector3.ONE, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if not Session.is_active() or not is_visible_in_tree():
		return
	var outing := Session.garden.outing
	if _at_night != (Session.clock.hour >= Market.FIREFLY_HOUR):
		refresh(Place.here.map())
	if not _moths.is_empty():
		if not Settings.less_motion:
			_time += delta
		for i in _moths.size():
			FLIGHT.circle(_moths[i], FLIGHT.Kind.MOTH, _time, i * TAU / _moths.size(), 0.62, 1.32)
	if not _frog and _blooms.is_empty():
		return
	_time += delta
	_cooldown -= delta
	var eye := get_viewport().get_camera_3d()
	if not eye:
		return
	if _frog:
		var notes: int = [2, 1, 3][outing.variant] if outing.done else 1
		if _cooldown <= 0 and eye.global_position.distance_to(_frog.global_position) < 11.0:
			_cooldown = 5.0
			_song(_frog.global_position, "frog", notes)
		var elapsed := 5.0 - _cooldown
		var call := sin(PI * fmod(elapsed, 0.37) / 0.37) if elapsed < notes * 0.37 else 0.0
		var t := clampf((_time - 0.14) / 0.49, 0.0, 1.0) if outing.done and not Settings.less_motion else 0.0
		var jump := 4.0 * t * (1.0 - t)
		var crouch := sin(PI * minf(_time / 0.15, 1.0)) if outing.done else 0.0
		if outing.done and _time > 0.63:
			crouch = sin(PI * minf((_time - 0.63) / 0.17, 1.0))
		_frog.position.y = 0.04 + 0.34 * jump
		_frog.rotation.x = 0.4 * jump * (2.0 * t - 1.0)
		VISITORS.frog_pose(_frog, _time, call, jump, crouch)
	for stems in _blooms:
		if not Settings.less_motion:
			stems.rotation.z = sin(_time * 2.2) * 0.14
		if _cooldown <= 0 and eye.global_position.distance_to(stems.global_position) < 4.0:
			_cooldown = 4.0
			_song(stems.global_position, "cue_discover", 3 if outing.done and outing.variant == 2 else 2)


func _song(at: Vector3, sound: String, count: int) -> void:
	var song := create_tween()
	for i in count:
		var pitch := 0.82 + 0.18 * ((Session.garden.outing.variant + i) % 3)
		song.tween_callback(Sounds.play_at.bind(sound, at, -4.0, "Effects", pitch))
		song.tween_interval(0.37)
