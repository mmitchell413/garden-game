class_name CottageHollow
extends Node3D
## Everything placed by hand on the starting map: the mushroom cottage, garden fence,
## stepping stones, lanterns, pond life and other placeholder props.

const CREAM := Color("f1e3c6")
const CAP_RED := Color("cf5143")
const WOOD := Color("a57648")
const DARK_WOOD := Color("7a5236")
const STONE := Color("a9a59a")
const WARM_LIGHT := Color("ffc56b")
const LANTERNS: Array[Vector2] = [
	Vector2(-8.6, -17.6), Vector2(-1.9, -12.4), Vector2(1.9, 12.6), Vector2(18.2, -5.0), Vector2(18.6, 3.0),
]

var _map: MapData
var _rng := RandomNumberGenerator.new()
var _lamps: Array[OmniLight3D] = []
var _glass_material: ShaderMaterial
var _fireflies: CPUParticles3D
var _pollen: CPUParticles3D


func build(map: MapData) -> void:
	_map = map
	_rng.seed = 31
	# A material of its own, because its glow changes through the day.
	_glass_material = Paint.toon(Color("f7dc9a")).duplicate()
	_glass_material.set_shader_parameter("glow", WARM_LIGHT)
	_add_cottage()
	_add_fence()
	_add_stones()
	for spot in LANTERNS:
		_add_lantern(spot)
	_add_mushrooms()
	_add_pond_life()
	_add_garden_corner()
	_add_tiny_life()


func set_darkness(night: float) -> void:
	_glass_material.set_shader_parameter("glow_strength", night * 1.5)
	for lamp in _lamps:
		lamp.light_energy = night * 2.2
		lamp.visible = night > 0.01
	_fireflies.emitting = night > 0.6
	_pollen.emitting = night < 0.2


func _add_cottage() -> void:
	var cottage := StaticBody3D.new()
	cottage.position = _map.on_ground(MapData.COTTAGE)
	# The door faces the path.
	cottage.rotation.y = 0.18
	add_child(cottage)

	Paint.part(cottage, Paint.lathe([
		Vector2(3.55, -0.3), Vector2(3.5, 0.3), Vector2(3.15, 1.3), Vector2(2.9, 2.4),
		Vector2(2.85, 3.4), Vector2(3.0, 4.4),
	], 40), CREAM)
	Paint.part(cottage, Paint.lathe([Vector2(3.75, -0.3), Vector2(3.72, 0.35), Vector2(3.5, 0.5)], 40), STONE)
	Paint.part(cottage, Paint.lathe([
		Vector2(2.4, 4.0), Vector2(4.6, 3.55), Vector2(5.1, 3.7), Vector2(5.15, 4.0), Vector2(4.85, 4.9),
		Vector2(4.1, 5.9), Vector2(2.9, 6.75), Vector2(1.5, 7.2), Vector2(0.0, 7.35),
	], 48), CAP_RED)
	# Pale spots lie flat on the cap.
	for spot: Vector3 in [Vector3(0.2, 4.55, 0.62), Vector3(1.2, 4.7, 0.5), Vector3(2.3, 4.5, 0.66), Vector3(3.4, 4.75, 0.55),
			Vector3(4.3, 4.55, 0.6), Vector3(5.5, 4.7, 0.52), Vector3(0.7, 6.0, 0.5), Vector3(1.9, 6.1, 0.42),
			Vector3(3.0, 5.95, 0.5), Vector3(4.9, 6.05, 0.46), Vector3(5.9, 6.0, 0.4)]:
		var reach := 4.96 if spot.y < 5.0 else 3.9
		var out := Vector3(sin(spot.x), 0.0, cos(spot.x))
		var dot := Paint.part(cottage, Paint.ball(spot.z), CREAM, out * reach + Vector3.UP * spot.y)
		var facing := (out * 0.9 + Vector3.UP * (0.45 if spot.y < 5.0 else 1.1)).normalized()
		dot.basis = Basis(Quaternion(Vector3.UP, facing)).scaled_local(Vector3(1.0, 0.22, 1.0))

	# Round-topped door.
	var door := Node3D.new()
	door.position = Vector3(0.0, 0.0, 3.3)
	door.rotation_degrees.x = -7.0
	cottage.add_child(door)
	Paint.part(door, Paint.box(Vector3(1.75, 1.5, 0.3)), DARK_WOOD, Vector3(0.0, 0.8, 0.0))
	Paint.part(door, Paint.tube(0.875, 0.875, 0.3, 32), DARK_WOOD, Vector3(0.0, 1.55, 0.0), Vector3(90.0, 0.0, 0.0))
	Paint.part(door, Paint.box(Vector3(1.4, 1.45, 0.3)), Color("5f8f7a"), Vector3(0.0, 0.78, 0.06))
	Paint.part(door, Paint.tube(0.7, 0.7, 0.3, 32), Color("5f8f7a"), Vector3(0.0, 1.5, 0.06), Vector3(90.0, 0.0, 0.0))
	Paint.part(door, Paint.ball(0.07), Color("e8b84a"), Vector3(0.48, 0.95, 0.25))
	_glass(door, Paint.tube(0.26, 0.26, 0.32, 24), Vector3(0.0, 1.6, 0.07), Vector3(90.0, 0.0, 0.0))
	Paint.part(cottage, Paint.tube(1.35, 1.4, 0.16, 28), STONE, Vector3(0.0, 0.0, 4.0))

	for angle: float in [-0.95, 0.95, 2.4]:
		var window := Node3D.new()
		window.position = Vector3(sin(angle), 0.0, cos(angle)) * 2.88 + Vector3.UP * 2.35
		window.rotation.y = angle
		cottage.add_child(window)
		Paint.part(window, Paint.tube(0.62, 0.62, 0.28, 32), WOOD, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
		_glass(window, Paint.tube(0.48, 0.48, 0.32, 32), Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
		Paint.part(window, Paint.box(Vector3(0.07, 0.96, 0.07)), WOOD, Vector3(0.0, 0.0, 0.17))
		Paint.part(window, Paint.box(Vector3(0.96, 0.07, 0.07)), WOOD, Vector3(0.0, 0.0, 0.17))
		if absf(angle) < 1.0:
			_add_window_box(window)

	Paint.part(cottage, Paint.tube(0.42, 0.36, 1.9, 14), STONE, Vector3(-2.2, 6.7, -1.0), Vector3(0.0, 0.0, 6.0))
	Paint.part(cottage, Paint.tube(0.5, 0.5, 0.22, 14), DARK_WOOD, Vector3(-2.3, 7.65, -1.0), Vector3(0.0, 0.0, 6.0))
	_add_smoke(cottage, Vector3(-2.3, 7.8, -1.0))

	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 3.6
	cylinder.height = 8.0
	shape.shape = cylinder
	shape.position.y = 3.5
	cottage.add_child(shape)


func _add_window_box(window: Node3D) -> void:
	Paint.part(window, Paint.box(Vector3(1.3, 0.24, 0.34)), WOOD, Vector3(0.0, -0.78, 0.26))
	var colors: Array[Color] = [Color("e88aa0"), Color("f7cf4f"), Color("e88aa0"), Color("9d86d8"), Color("f7cf4f")]
	for i in colors.size():
		var x := -0.5 + 0.25 * i
		Paint.part(window, Paint.ball(0.15), Color("5d8f3a"), Vector3(x, -0.62, 0.28))
		Paint.part(window, Paint.ball(0.09), colors[i], Vector3(x, -0.47 + 0.04 * (i % 2), 0.32))


func _glass(parent: Node3D, mesh: Mesh, at: Vector3, turn: Vector3) -> void:
	Paint.part(parent, mesh, Color.WHITE, at, turn).material_override = _glass_material


## A picket fence around the garden with openings where paths meet it.
func _add_fence() -> void:
	var half := MapData.GARDEN_HALF + Vector2(0.6, 0.6)
	var corners: Array[Vector2] = [
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y),
	]
	var picket := Paint.box(Vector3(0.24, 0.95, 0.09))
	var tip := Paint.tube(0.165, 0.0, 0.2, 4)
	var pickets: Array[Transform3D] = []
	var tips: Array[Transform3D] = []
	for i in 4:
		var from := corners[i]
		var to := corners[(i + 1) % 4]
		var along := (to - from).normalized()
		var turn := Basis(Vector3.UP, -along.angle())
		var length := from.distance_to(to)
		var body := StaticBody3D.new()
		add_child(body)
		var gaps := [length / 2.0 - 1.5, length / 2.0 + 1.5] if i % 2 == 0 else [length, length]
		for span: Vector2 in [Vector2(0.0, gaps[0]), Vector2(gaps[1], length)]:
			var span_length := span.y - span.x
			if span_length <= 0.0:
				continue
			var middle := from + along * (span.x + span.y) / 2.0
			for rail_height: float in [0.35, 0.72]:
				var rail := Paint.part(body, Paint.box(Vector3(span_length, 0.11, 0.07)), CREAM.darkened(0.06),
					Vector3(middle.x, rail_height, middle.y))
				rail.basis = turn
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(span_length, 2.4, 0.3)
			shape.shape = box
			shape.transform = Transform3D(turn, Vector3(middle.x, 1.2, middle.y))
			body.add_child(shape)
			var count := roundi(span_length / 0.5)
			for j in count + 1:
				var at := from + along * lerpf(span.x, span.y, float(j) / count)
				var jitter := _rng.randf_range(-0.05, 0.05)
				var lean := turn * Basis(Vector3.BACK, _rng.randf_range(-0.03, 0.03))
				pickets.append(Transform3D(lean, Vector3(at.x, 0.44 + jitter, at.y)))
				tips.append(Transform3D(lean * Basis.from_scale(Vector3(1.0, 1.0, 0.4)) * Basis(Vector3.UP, PI / 4.0),
					Vector3(at.x, 1.01 + jitter, at.y)))
	_draw_many(picket, CREAM, pickets)
	_draw_many(tip, CREAM, tips)
	for z: float in [-half.y, half.y]:
		_add_arch(Vector2(0.0, z))


func _add_arch(at: Vector2) -> void:
	for x: float in [-1.5, 1.5]:
		Paint.part(self, Paint.box(Vector3(0.2, 2.5, 0.2)), WOOD, Vector3(at.x + x, 1.25, at.y))
	const PIECES := 9
	for i in PIECES:
		var angle := PI * (i + 0.5) / PIECES
		var piece := Paint.part(self, Paint.box(Vector3(0.62, 0.16, 0.2)), WOOD,
			Vector3(at.x + cos(angle) * 1.5, 2.45 + sin(angle) * 0.95, at.y))
		piece.rotation.z = atan2(cos(angle) * 0.95, -sin(angle) * 1.5)


func _add_stones() -> void:
	var slab := Paint.lathe([Vector2(0.5, -0.1), Vector2(0.5, 0.03), Vector2(0.42, 0.07), Vector2(0.0, 0.08)], 9)
	var stones: Array[Transform3D] = []
	for path in MapData.paths:
		for i in path.size() - 1:
			var count := maxi(1, roundi(path[i].distance_to(path[i + 1]) / 1.15))
			for j in count:
				var point := path[i].lerp(path[i + 1], float(j) / count)
				point += Vector2(_rng.randf_range(-0.14, 0.14), _rng.randf_range(-0.14, 0.14))
				var size := _rng.randf_range(0.8, 1.05)
				var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(size, 1.0, size * 0.85))
				stones.append(Transform3D(basis, _map.on_ground(point)))
	_draw_many(slab, STONE.lightened(0.18), stones)


func _add_lantern(spot: Vector2) -> void:
	var lantern := Node3D.new()
	lantern.position = _map.on_ground(spot)
	lantern.rotation.y = _rng.randf() * TAU
	add_child(lantern)
	Paint.part(lantern, Paint.tube(0.08, 0.06, 1.7, 8), DARK_WOOD, Vector3(0.0, 0.85, 0.0))
	Paint.part(lantern, Paint.box(Vector3(0.5, 0.07, 0.07)), DARK_WOOD, Vector3(0.18, 1.66, 0.0))
	Paint.part(lantern, Paint.tube(0.17, 0.17, 0.04, 8), DARK_WOOD, Vector3(0.38, 1.18, 0.0))
	_glass(lantern, Paint.tube(0.13, 0.13, 0.28, 8), Vector3(0.38, 1.34, 0.0), Vector3.ZERO)
	Paint.part(lantern, Paint.tube(0.22, 0.03, 0.16, 8), CAP_RED, Vector3(0.38, 1.55, 0.0))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.38, 1.34, 0.0)
	lamp.light_color = WARM_LIGHT
	lamp.omni_range = 7.0
	lamp.omni_attenuation = 1.3
	lantern.add_child(lamp)
	_lamps.append(lamp)


func _add_mushrooms() -> void:
	var stem := Paint.lathe([Vector2(0.2, -0.1), Vector2(0.13, 0.3), Vector2(0.12, 0.62)], 14)
	var cap := Paint.lathe([
		Vector2(0.0, 0.52), Vector2(0.42, 0.5), Vector2(0.46, 0.58), Vector2(0.36, 0.8), Vector2(0.18, 0.93), Vector2(0.0, 0.97),
	], 20)
	var caps: Array[Color] = [CAP_RED, Color("d98a4a"), Color("b9785a")]
	for cluster: Vector2 in [Vector2(-22.6, -12.6), Vector2(-6.0, -27.6), Vector2(16.6, -21.4), Vector2(-26.6, 7.6),
			Vector2(-24.8, 29.6), Vector2(10.2, 27.4), Vector2(28.0, 22.6), Vector2(-34.6, -4.4)]:
		for i in _rng.randi_range(3, 5):
			var mushroom := Node3D.new()
			var point := cluster + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.2, 1.1)
			mushroom.position = _map.on_ground(point)
			mushroom.rotation = Vector3(_rng.randf_range(-0.12, 0.12), _rng.randf() * TAU, _rng.randf_range(-0.12, 0.12))
			mushroom.scale = Vector3.ONE * _rng.randf_range(0.6, 1.7)
			add_child(mushroom)
			Paint.part(mushroom, stem, CREAM)
			Paint.part(mushroom, cap, caps[_rng.randi() % caps.size()])
			for j in 4:
				var out := Vector3(cos(j * 1.7), 0.0, sin(j * 1.7))
				Paint.part(mushroom, Paint.ball(0.06), CREAM, out * 0.28 + Vector3.UP * 0.84)


func _add_pond_life() -> void:
	var center := Vector3(MapData.POND.x, MapData.WATER_LEVEL + 0.03, MapData.POND.y)
	var pad := Paint.tube(0.55, 0.55, 0.04, 20)
	for spot: Vector3 in [Vector3(1.8, 0.0, 1.3), Vector3(2.7, 0.0, 0.4), Vector3(-2.2, 0.0, -2.0), Vector3(-1.4, 0.0, -3.0),
			Vector3(0.4, 0.0, 3.2), Vector3(-3.4, 0.0, 1.4)]:
		Paint.part(self, pad, Color("6ea557"), center + spot, Vector3.ZERO, Vector3.ONE * _rng.randf_range(0.8, 1.4))
	for spot: Vector3 in [Vector3(1.8, 0.05, 1.3), Vector3(-2.2, 0.05, -2.0)]:
		for i in 8:
			var petal := Paint.part(self, Paint.ball(0.16), Color("f3b7c8"), center + spot)
			petal.rotation = Vector3(0.7, TAU * i / 8.0, 0.0)
			petal.scale = Vector3(0.6, 0.35, 1.3)
			petal.translate_object_local(Vector3(0.0, 0.1, 0.13))
		Paint.part(self, Paint.ball(0.1), Color("f7cf4f"), center + spot + Vector3.UP * 0.12)
	# Reeds around the far shore, and a few boulders.
	var reeds: Array[Transform3D] = []
	var heads: Array[Transform3D] = []
	for i in 46:
		var angle := _rng.randf_range(-1.3, 1.5)
		var point := MapData.POND + Vector2.from_angle(angle) * (MapData.POND_RADIUS + _rng.randf_range(-0.7, 0.5))
		var height := _rng.randf_range(0.8, 1.8)
		var lean := Basis.from_euler(Vector3(_rng.randf_range(-0.12, 0.12), 0.0, _rng.randf_range(-0.12, 0.12)))
		var foot := _map.on_ground(point)
		reeds.append(Transform3D(lean.scaled_local(Vector3(1.0, height, 1.0)), foot + lean.y * height / 2.0))
		if i % 3 == 0:
			heads.append(Transform3D(lean, foot + lean.y * height))
	_draw_many(Paint.tube(0.035, 0.015, 1.0, 5), Color("7d9a4c"), reeds)
	_draw_many(Paint.tube(0.07, 0.07, 0.34, 8), Color("7a5236"), heads)
	for boulder: Vector3 in [Vector3(20.2, 11.6, 0.9), Vector3(21.2, 12.6, 0.6), Vector3(31.8, 1.8, 1.1), Vector3(24.6, 0.9, 0.55)]:
		_add_boulder(Vector2(boulder.x, boulder.y), boulder.z)


func _add_boulder(point: Vector2, radius: float) -> void:
	var body := StaticBody3D.new()
	body.position = _map.on_ground(point)
	add_child(body)
	Paint.part(body, Paint.ball(radius), STONE, Vector3(0.0, radius * 0.2, 0.0),
		Vector3(10.0, _rng.randf() * 360.0, 6.0), Vector3(1.2, 0.72, 0.95))
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius * 0.95
	shape.shape = sphere
	body.add_child(shape)


## A corner of tools that hints at the gardening to come.
func _add_garden_corner() -> void:
	var barrel := Node3D.new()
	barrel.position = _map.on_ground(Vector2(-16.8, -19.0)) + Vector3(0.0, 0.0, 1.2)
	add_child(barrel)
	Paint.part(barrel, Paint.lathe([
		Vector2(0.5, 0.0), Vector2(0.62, 0.45), Vector2(0.62, 0.75), Vector2(0.5, 1.2), Vector2(0.42, 1.2), Vector2(0.42, 1.05), Vector2(0.0, 1.05),
	], 18), WOOD)
	for height: float in [0.28, 0.92]:
		Paint.part(barrel, Paint.tube(0.6, 0.6, 0.08, 18), STONE.darkened(0.25), Vector3(0.0, height, 0.0))

	var barrow := Node3D.new()
	barrow.position = _map.on_ground(Vector2(-12.6, -8.4))
	barrow.rotation.y = 0.7
	add_child(barrow)
	var tub := Paint.part(barrow, Paint.tube(0.42, 0.72, 0.5, 4), Color("5f8f7a"), Vector3(0.0, 0.62, 0.0))
	tub.rotation.y = PI / 4.0
	Paint.part(barrow, Paint.tube(0.26, 0.26, 0.12, 18), DARK_WOOD, Vector3(0.0, 0.26, -0.72), Vector3(0.0, 0.0, 90.0))
	for x: float in [-0.3, 0.3]:
		Paint.part(barrow, Paint.box(Vector3(0.07, 0.07, 2.1)), WOOD, Vector3(x, 0.45, 0.3), Vector3(-8.0, 0.0, 0.0))
		Paint.part(barrow, Paint.box(Vector3(0.07, 0.45, 0.07)), WOOD, Vector3(x, 0.22, 0.6))
	for i in 5:
		Paint.part(barrow, Paint.ball(0.24), Color("6b4a34"), Vector3(cos(i * 1.26) * 0.24, 0.88, sin(i * 1.26) * 0.24))
	Paint.part(barrow, Paint.ball(0.3), Color("6b4a34"), Vector3(0.0, 0.94, 0.0))

	var sign_post := Node3D.new()
	sign_post.position = _map.on_ground(Vector2(-2.6, -15.0))
	sign_post.rotation.y = 0.35 - PI / 2.0
	add_child(sign_post)
	Paint.part(sign_post, Paint.box(Vector3(0.14, 1.3, 0.14)), DARK_WOOD, Vector3(0.0, 0.6, 0.0))
	Paint.part(sign_post, Paint.box(Vector3(1.5, 0.55, 0.1)), WOOD, Vector3(0.0, 1.1, -0.1), Vector3(0.0, 0.0, 2.0))
	var words := Label3D.new()
	words.text = "Cottage Hollow"
	words.font_size = 64
	words.pixel_size = 0.0028
	words.outline_size = 0
	words.modulate = CREAM
	words.shaded = false
	words.position = Vector3(0.0, 1.1, -0.16)
	words.rotation_degrees = Vector3(0.0, 180.0, -2.0)
	sign_post.add_child(words)


func _add_smoke(cottage: Node3D, at: Vector3) -> void:
	var smoke := CPUParticles3D.new()
	smoke.position = at
	smoke.amount = 14
	smoke.lifetime = 6.0
	smoke.preprocess = 6.0
	smoke.mesh = Paint.ball(0.3)
	smoke.mesh.material = Paint.toon(Color("eeeae4"))
	smoke.direction = Vector3(0.25, 1.0, 0.1)
	smoke.spread = 8.0
	smoke.gravity = Vector3(0.05, 0.03, 0.0)
	smoke.initial_velocity_min = 0.5
	smoke.initial_velocity_max = 0.8
	var growth := Curve.new()
	growth.add_point(Vector2(0.0, 0.3))
	growth.add_point(Vector2(0.4, 1.0))
	growth.add_point(Vector2(1.0, 0.0))
	smoke.scale_amount_curve = growth
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cottage.add_child(smoke)


func _add_tiny_life() -> void:
	_fireflies = _make_drifters(70, 0.035, Color("f6f29a"), 7.0)
	_fireflies.mesh.material = Paint.toon(Color("f6f29a"), Color("e9ef7a"), 2.5)
	_pollen = _make_drifters(60, 0.03, Color("fffbe6"), 9.0)


func _make_drifters(amount: int, size: float, color: Color, lifetime: float) -> CPUParticles3D:
	var drifters := CPUParticles3D.new()
	drifters.amount = amount
	drifters.lifetime = lifetime
	drifters.randomness = 1.0
	drifters.mesh = Paint.ball(size)
	drifters.mesh.material = Paint.toon(color)
	drifters.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drifters.emission_box_extents = Vector3(32.0, 0.9, 30.0)
	drifters.position.y = 1.5
	drifters.gravity = Vector3.ZERO
	drifters.direction = Vector3(1.0, 0.2, 0.3)
	drifters.spread = 180.0
	drifters.initial_velocity_min = 0.2
	drifters.initial_velocity_max = 0.6
	drifters.tangential_accel_min = -0.2
	drifters.tangential_accel_max = 0.2
	var pulse := Curve.new()
	for i in 9:
		pulse.add_point(Vector2(i / 8.0, 1.0 if i % 2 == 1 else (0.0 if i in [0, 8] else 0.35)))
	drifters.scale_amount_curve = pulse
	drifters.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drifters)
	return drifters


func _draw_many(mesh: Mesh, color: Color, transforms: Array[Transform3D]) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = Paint.toon(color)
	add_child(instance)
