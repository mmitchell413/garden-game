class_name Scenery
extends Node3D
## Everything placed by hand around one garden: the fence, stepping stones, lanterns, pond
## life and other placeholder props. The house is a Home.

const WOOD := Palette.HONEY_OAK
const DARK_WOOD := Palette.DARK_OAK
const STONE := Palette.FIELD_STONE
## The color of the garden fence beside each kind of house.
const FENCES := {
	"stone": WOOD, "farmhouse": Color("e9e2d2"), "stump": Color("8f6f52"), "villa": Color("7fa3bd"), "chalet": Color("a5714a"), "hut": Color("cfae72"),
}

var _map: MapData
var _rng := RandomNumberGenerator.new()
var _lamps: Array[OmniLight3D] = []
var _glass: ShaderMaterial
var _fence_color: Color
var _fireflies: CPUParticles3D
var _pollen: CPUParticles3D


func build(map: MapData) -> void:
	_map = map
	_rng.seed = 31
	# A material of its own, because its glow changes through the day.
	_glass = Paint.toon(Color("f7dc9a")).duplicate()
	_glass.set_shader_parameter("glow", Palette.BUTTER)
	_fence_color = FENCES[map.land["home"]]
	var home := Home.new()
	home.position = map.on_ground(map.cottage)
	home.rotation.y = map.cottage_turn
	add_child(home)
	home.build(map.land["home"], _glass)
	var road := MoleRoad.new()
	add_child(road)
	road.build(map, _glass)
	if map.land.has("landmark"):
		var landmark := Landmark.new()
		add_child(landmark)
		landmark.build(map)
	_add_fence()
	_add_stones()
	for spot: Array in map.land["lanterns"]:
		_add_lantern(MapData.point_of(spot))
	_add_mushrooms()
	_add_pond_life()
	_add_garden_corner()
	_add_tiny_life()


## Fireflies come out on warm nights, and pollen drifts on dry, warm days.
func set_life(night: float, high: float, falling: float) -> void:
	_glass.set_shader_parameter("glow_strength", night * 1.5)
	for lamp in _lamps:
		lamp.light_energy = night * 2.2
		lamp.visible = night > 0.01
	_fireflies.emitting = night > 0.6 and high > 66.0 and falling < 0.1
	_pollen.emitting = night < 0.2 and high > 50.0 and falling < 0.1


## A paling fence around the garden with openings where paths meet it.
func _add_fence() -> void:
	var half := MapData.GARDEN_HALF + Vector2(0.6, 0.6)
	var corners: Array[Vector2] = [
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y),
	]
	var picket := Paint.rounded(Vector3(0.27, 1.1, 0.12), 0.25)
	var pickets: Array[Transform3D] = []
	var tints: Array[Color] = []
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
				var rail := Paint.part(body, Paint.box(Vector3(span_length, 0.11, 0.07)), _fence_color.darkened(0.25),
					Vector3(middle.x, rail_height, middle.y))
				rail.basis = turn
			Props.add_box(body, Vector3(span_length, 2.4, 0.3), Vector3(middle.x, 1.2, middle.y), turn)
			var count := roundi(span_length / 0.5)
			for j in count + 1:
				var at := from + along * lerpf(span.x, span.y, float(j) / count)
				var jitter := _rng.randf_range(-0.08, 0.08)
				var lean := turn * Basis(Vector3.BACK, _rng.randf_range(-0.05, 0.05))
				pickets.append(Transform3D(lean, Vector3(at.x, 0.44 + jitter, at.y)))
				tints.append(_fence_color.lerp(_fence_color.darkened(0.3), _rng.randf() * 0.6))
	Props.draw_many(self, picket, Color.WHITE, pickets, tints)
	for z: float in [-half.y, half.y]:
		_add_arch(Vector2(0.0, z))


func _add_arch(at: Vector2) -> void:
	for x: float in [-1.5, 1.5]:
		Paint.part(self, Paint.box(Vector3(0.2, 2.5, 0.2)), _fence_color, Vector3(at.x + x, 1.25, at.y))
	const PIECES := 9
	for i in PIECES:
		var angle := PI * (i + 0.5) / PIECES
		var piece := Paint.part(self, Paint.box(Vector3(0.62, 0.16, 0.2)), _fence_color,
			Vector3(at.x + cos(angle) * 1.5, 2.45 + sin(angle) * 0.95, at.y))
		piece.rotation.z = atan2(cos(angle) * 0.95, -sin(angle) * 1.5)


func _add_stones() -> void:
	var slab := Paint.lathe([Vector2(0.5, -0.1), Vector2(0.5, 0.03), Vector2(0.42, 0.07), Vector2(0.0, 0.08)], 9)
	var stones: Array[Transform3D] = []
	for path in _map.paths:
		for i in path.size() - 1:
			var count := maxi(1, roundi(path[i].distance_to(path[i + 1]) / 1.15))
			for j in count:
				var point := path[i].lerp(path[i + 1], float(j) / count)
				point += Vector2(_rng.randf_range(-0.14, 0.14), _rng.randf_range(-0.14, 0.14))
				var size := _rng.randf_range(0.8, 1.05)
				var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(size, 1.0, size * 0.85))
				stones.append(Transform3D(basis, _map.on_ground(point)))
	Props.draw_many(self, slab, STONE.lightened(0.06), stones)


func _add_lantern(spot: Vector2) -> void:
	var lantern := StaticBody3D.new()
	lantern.position = _map.on_ground(spot)
	lantern.rotation.y = _rng.randf() * TAU
	add_child(lantern)
	Props.add_box(lantern, Vector3(0.3, 4.0, 0.3), Vector3(0.0, 2.0, 0.0))
	Paint.part(lantern, Paint.tube(0.08, 0.06, 1.7, 8), DARK_WOOD, Vector3(0.0, 0.85, 0.0))
	Paint.part(lantern, Paint.box(Vector3(0.5, 0.07, 0.07)), DARK_WOOD, Vector3(0.18, 1.66, 0.0))
	Paint.part(lantern, Paint.tube(0.17, 0.17, 0.04, 8), DARK_WOOD, Vector3(0.38, 1.18, 0.0))
	Props.glow(lantern, _glass, Paint.tube(0.13, 0.13, 0.28, 8), Vector3(0.38, 1.34, 0.0), Vector3.ZERO)
	Paint.part(lantern, Paint.tube(0.22, 0.03, 0.16, 8), Palette.TIN, Vector3(0.38, 1.55, 0.0))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.38, 1.34, 0.0)
	lamp.light_color = Palette.BUTTER
	lamp.omni_range = 7.0
	lamp.omni_attenuation = 1.3
	lantern.add_child(lamp)
	_lamps.append(lamp)


## Springy enough to bounce on.
func _add_mushrooms() -> void:
	var stem := Paint.lathe([Vector2(0.2, -0.1), Vector2(0.13, 0.3), Vector2(0.12, 0.62)], 14)
	var cap := Paint.lathe([
		Vector2(0.0, 0.52), Vector2(0.42, 0.5), Vector2(0.46, 0.58), Vector2(0.36, 0.8), Vector2(0.18, 0.93), Vector2(0.0, 0.97),
	], 20)
	var caps: Array[Color] = [Palette.BRICK_RED, Color("c98650"), Color("a9745a")]
	for spot: Array in _map.land["mushrooms"]:
		var cluster := MapData.point_of(spot)
		for i in _rng.randi_range(3, 5):
			var mushroom := StaticBody3D.new()
			mushroom.add_to_group(Gnome.BOUNCY)
			var point := cluster + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.2, 1.1)
			mushroom.position = _map.on_ground(point)
			mushroom.rotation = Vector3(_rng.randf_range(-0.12, 0.12), _rng.randf() * TAU, _rng.randf_range(-0.12, 0.12))
			mushroom.scale = Vector3.ONE * _rng.randf_range(0.6, 1.7)
			add_child(mushroom)
			var shape := CollisionShape3D.new()
			var cylinder := CylinderShape3D.new()
			cylinder.radius = 0.44
			cylinder.height = 0.92
			shape.shape = cylinder
			shape.position.y = 0.46
			mushroom.add_child(shape)
			Paint.part(mushroom, stem, Palette.CREAM)
			Paint.part(mushroom, cap, caps[_rng.randi() % caps.size()])
			for j in 4:
				var out := Vector3(cos(j * 1.7), 0.0, sin(j * 1.7))
				Paint.part(mushroom, Paint.ball(0.06), Palette.CREAM, out * 0.28 + Vector3.UP * 0.84)


func _add_pond_life() -> void:
	var center := Vector3(_map.pond.x, MapData.WATER_LEVEL + 0.03, _map.pond.y)
	var pad := Paint.tube(0.55, 0.55, 0.04, 20)
	for spot: Vector3 in [Vector3(1.8, 0.0, 1.3), Vector3(2.7, 0.0, 0.4), Vector3(-2.2, 0.0, -2.0), Vector3(-1.4, 0.0, -3.0),
			Vector3(0.4, 0.0, 3.2), Vector3(-3.4, 0.0, 1.4)]:
		Paint.part(self, pad, Color("6f9a55"), center + spot, Vector3.ZERO, Vector3.ONE * _rng.randf_range(0.8, 1.4))
	for spot: Vector3 in [Vector3(1.8, 0.05, 1.3), Vector3(-2.2, 0.05, -2.0)]:
		for i in 8:
			var out := Basis(Vector3.UP, TAU * i / 8.0)
			var petal := Paint.part(self, Paint.ball(0.17), Palette.CREAM.lerp(Palette.BLOSSOM, 0.35 * (i % 2)),
				center + spot + out * Vector3(0.0, 0.12, 0.17))
			petal.basis = (out * Basis(Vector3.RIGHT, -0.6)).scaled_local(Vector3(0.55, 0.3, 1.25))
		Paint.part(self, Paint.ball(0.09), Palette.BUTTER, center + spot + Vector3.UP * 0.14)
	# A ring of flat stones, open where the path arrives.
	var rim: Array[Transform3D] = []
	var rim_tints: Array[Color] = []
	var path := _map.paths[1]
	var arrival := (path[path.size() - 1] - _map.pond).angle()
	for i in 38:
		var angle := TAU * i / 38.0
		if absf(angle_difference(angle, arrival)) < 0.3:
			continue
		var point := _map.pond + Vector2.from_angle(angle) * (_map.pond_radius + 0.55 + _rng.randf_range(-0.12, 0.12))
		var turn := Basis(Vector3.UP, -angle + _rng.randf_range(-0.2, 0.2))
		rim.append(Transform3D(turn.scaled_local(Vector3(0.8, 0.42, _rng.randf_range(0.9, 1.2))), _map.on_ground(point)))
		rim_tints.append(STONE.lerp(Color("a8957c"), _rng.randf()))
	Props.draw_many(self, Paint.rounded(Vector3.ONE, 0.5), Color.WHITE, rim, rim_tints)
	# Reeds around the far shore, and a few boulders.
	var reeds: Array[Transform3D] = []
	var heads: Array[Transform3D] = []
	for i in 46:
		var angle := arrival + PI + _rng.randf_range(-1.4, 1.4)
		var point := _map.pond + Vector2.from_angle(angle) * (_map.pond_radius + _rng.randf_range(-0.7, 0.5))
		var height := _rng.randf_range(0.8, 1.8)
		var lean := Basis.from_euler(Vector3(_rng.randf_range(-0.12, 0.12), 0.0, _rng.randf_range(-0.12, 0.12)))
		var foot := _map.on_ground(point)
		reeds.append(Transform3D(lean.scaled_local(Vector3(1.0, height, 1.0)), foot + lean.y * height / 2.0))
		if i % 3 == 0:
			heads.append(Transform3D(lean, foot + lean.y * height))
	Props.draw_many(self, Paint.tube(0.035, 0.015, 1.0, 5), Color("8b9c56"), reeds)
	Props.draw_many(self, Paint.tube(0.07, 0.07, 0.34, 8), DARK_WOOD, heads)
	for boulder: Array in _map.land["boulders"]:
		_add_boulder(MapData.point_of(boulder), boulder[2])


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
	var barrel := StaticBody3D.new()
	barrel.position = _map.on_ground(MapData.point_of(_map.land["barrel"]))
	add_child(barrel)
	Props.add_box(barrel, Vector3(1.1, 1.2, 1.1), Vector3(0.0, 0.6, 0.0))
	Paint.part(barrel, Paint.lathe([
		Vector2(0.5, 0.0), Vector2(0.62, 0.45), Vector2(0.62, 0.75), Vector2(0.5, 1.2), Vector2(0.42, 1.2), Vector2(0.42, 1.05), Vector2(0.0, 1.05),
	], 18), WOOD)
	for height: float in [0.28, 0.92]:
		Paint.part(barrel, Paint.tube(0.6, 0.6, 0.08, 18), Palette.TIN.darkened(0.15), Vector3(0.0, height, 0.0))

	var barrow := StaticBody3D.new()
	barrow.position = _map.on_ground(MapData.point_of(_map.land["barrow"]))
	barrow.rotation.y = _map.land["barrow"][2]
	add_child(barrow)
	Props.add_box(barrow, Vector3(1.0, 1.0, 2.1), Vector3(0.0, 0.5, 0.2))
	var tub := Paint.part(barrow, Paint.tube(0.42, 0.72, 0.5, 4), Palette.TIN, Vector3(0.0, 0.62, 0.0))
	tub.rotation.y = PI / 4.0
	Paint.part(barrow, Paint.tube(0.26, 0.26, 0.12, 18), DARK_WOOD, Vector3(0.0, 0.26, -0.72), Vector3(0.0, 0.0, 90.0))
	for x: float in [-0.3, 0.3]:
		Paint.part(barrow, Paint.box(Vector3(0.07, 0.07, 2.1)), WOOD, Vector3(x, 0.45, 0.3), Vector3(-8.0, 0.0, 0.0))
		Paint.part(barrow, Paint.box(Vector3(0.07, 0.45, 0.07)), WOOD, Vector3(x, 0.22, 0.6))
	for i in 5:
		Paint.part(barrow, Paint.ball(0.24), Palette.DRY_SOIL, Vector3(cos(i * 1.26) * 0.24, 0.88, sin(i * 1.26) * 0.24))
	Paint.part(barrow, Paint.ball(0.3), Palette.DRY_SOIL, Vector3(0.0, 0.94, 0.0))

	var sign_post := StaticBody3D.new()
	sign_post.position = _map.on_ground(MapData.point_of(_map.land["sign"]))
	# Turned to greet gnomes stepping off the path from the cottage.
	sign_post.rotation.y = _map.land["sign"][2]
	add_child(sign_post)
	Props.add_box(sign_post, Vector3(1.5, 3.0, 0.3), Vector3(0.0, 1.5, 0.0))
	Paint.part(sign_post, Paint.box(Vector3(0.14, 0.9, 0.1)), DARK_WOOD, Vector3(0.0, 0.4, -0.1))
	Paint.part(sign_post, Paint.box(Vector3(1.5, 0.55, 0.1)), WOOD, Vector3(0.0, 1.1, -0.1), Vector3(0.0, 0.0, 2.0))
	for face: float in [-1.0, 1.0]:
		var words := Label3D.new()
		words.text = Place.here.title
		words.font = CozyTheme.FONT
		words.font_size = 64
		words.pixel_size = 0.0028
		words.outline_size = 0
		words.modulate = Palette.CREAM
		words.shaded = false
		words.double_sided = false
		words.position = Vector3(0.0, 1.1, -0.1 + 0.06 * face)
		words.rotation_degrees = Vector3(0.0, 90.0 - 90.0 * face, 2.0 * face)
		sign_post.add_child(words)


func _add_tiny_life() -> void:
	_fireflies = _make_drifters(70, 0.035, Color("f6f29a"), 7.0)
	_fireflies.mesh.material = Paint.toon(Color("f6f29a"), Color("e9ef7a"), 2.5)
	_pollen = _make_drifters(60, 0.03, Palette.CREAM, 9.0)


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