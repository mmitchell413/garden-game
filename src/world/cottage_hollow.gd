class_name CottageHollow
extends Node3D
## Everything placed by hand on the starting map: the stone cottage, garden fence,
## stepping stones, lanterns, pond life and other placeholder props.

const WOOD := Palette.HONEY_OAK
const DARK_WOOD := Palette.DARK_OAK
const STONE := Palette.FIELD_STONE
const LEAF_GREEN := Color("7c9f56")
## Half the cottage's width and depth, and the height of its walls.
const WALLS := Vector3(3.6, 2.7, 2.5)
const ROOF_RISE := 2.9
const ROOF_OVERHANG := 0.55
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
	_glass_material.set_shader_parameter("glow", Palette.BUTTER)
	_add_cottage()
	_add_fence()
	_add_stones()
	for spot in LANTERNS:
		_add_lantern(spot)
	_add_mushrooms()
	_add_pond_life()
	_add_garden_corner()
	_add_tiny_life()


## Fireflies come out on warm nights, and pollen drifts on dry, warm days.
func set_life(night: float, high: float, falling: float) -> void:
	_glass_material.set_shader_parameter("glow_strength", night * 1.5)
	for lamp in _lamps:
		lamp.light_energy = night * 2.2
		lamp.visible = night > 0.01
	_fireflies.emitting = night > 0.6 and high > 66.0 and falling < 0.1
	_pollen.emitting = night < 0.2 and high > 50.0 and falling < 0.1


func _add_cottage() -> void:
	var cottage := StaticBody3D.new()
	cottage.position = _map.on_ground(MapData.COTTAGE)
	# The door faces the path.
	cottage.rotation.y = 0.14
	add_child(cottage)

	Paint.part(cottage, Paint.box(Vector3(WALLS.x * 2.0, WALLS.y + 0.4, WALLS.z * 2.0)), STONE.lightened(0.12),
		Vector3(0.0, WALLS.y / 2.0 - 0.2, 0.0))
	for side: float in [-1.0, 1.0]:
		var gable := PrismMesh.new()
		gable.size = Vector3(WALLS.z * 2.0, ROOF_RISE, 0.3)
		Paint.part(cottage, gable, STONE.lightened(0.12), Vector3(side * (WALLS.x - 0.15), WALLS.y + ROOF_RISE / 2.0, 0.0),
			Vector3(0.0, 90.0, 0.0))
	_add_wall_stones(cottage)
	_add_roof(cottage)
	_add_door(cottage)
	for x: float in [-2.25, 2.25]:
		_add_window(cottage, Vector3(x, 1.55, WALLS.z), 0.0)
	_add_window(cottage, Vector3(WALLS.x, 1.55, 0.2), PI / 2.0)
	_add_window(cottage, Vector3(-WALLS.x, 1.55, 0.2), -PI / 2.0)
	_add_window(cottage, Vector3(0.5, 1.55, -WALLS.z), PI)

	Paint.part(cottage, Paint.rounded(Vector3(0.95, 2.6, 0.95), 0.18), STONE.darkened(0.08), Vector3(-2.1, 5.3, -0.7))
	Paint.part(cottage, Paint.rounded(Vector3(1.2, 0.26, 1.2), 0.3), STONE.darkened(0.2), Vector3(-2.1, 6.5, -0.7))
	for x: float in [-0.2, 0.2]:
		Paint.part(cottage, Paint.tube(0.16, 0.13, 0.4, 12), Palette.TERRACOTTA, Vector3(-2.1 + x, 6.8, -0.7))
	_add_smoke(cottage, Vector3(-2.3, 7.0, -0.7))
	# A flowering shrub in a pot on each side of the door.
	for x: float in [-1.15, 1.15]:
		_add_flowerpot(cottage, Vector3(x, 0.0, WALLS.z + 0.65), 1.0)

	_add_box_shape(cottage, Vector3(WALLS.x * 2.0 + 0.1, 9.0, WALLS.z * 2.0 + 0.1), Vector3(0.0, 4.0, 0.0))


## Rows of uneven field stones over every wall, leaving room for the door and windows.
func _add_wall_stones(cottage: Node3D) -> void:
	const ROW := 0.42
	var stones: Array[Transform3D] = []
	var tints: Array[Color] = []
	for wall in 4:
		var turn := Basis(Vector3.UP, wall * PI / 2.0)
		var is_long := wall % 2 == 0
		var half := WALLS.x if is_long else WALLS.z
		var depth := WALLS.z if is_long else WALLS.x
		for row in 14:
			var height := 0.1 + row * ROW
			var reach := half
			if height > WALLS.y:
				if is_long:
					break
				reach = half * (1.0 - (height - WALLS.y) / ROOF_RISE) - 0.25
			var x := -reach
			while x < reach - 0.15:
				var width := minf(_rng.randf_range(0.4, 0.85), reach - x)
				var middle := x + width / 2.0
				x += width
				if _is_opening(wall, middle, height):
					continue
				var size := Vector3(width - 0.05, ROW - 0.05 + _rng.randf_range(-0.03, 0.03), 0.24)
				var lean := turn * Basis(Vector3.BACK, _rng.randf_range(-0.04, 0.04))
				stones.append(Transform3D(lean.scaled_local(size), turn * Vector3(middle, height, depth)))
				tints.append(STONE.lerp(Color("a8957c"), _rng.randf()).lerp(Palette.CREAM, _rng.randf() * 0.25))
	_draw_many(Paint.rounded(Vector3.ONE, 0.3), Color.WHITE, stones, cottage, tints)


func _is_opening(wall: int, x: float, height: float) -> bool:
	var by_window := height > 0.85 and height < 2.25
	match wall:
		0:
			return (absf(x) < 0.95 and height < 2.5) or (by_window and absf(absf(x) - 2.25) < 0.75)
		1:
			return by_window and absf(x + 0.2) < 0.75
		2:
			return by_window and absf(x + 0.5) < 0.75
		_:
			return by_window and absf(x - 0.2) < 0.75


## Clay shingles that the moss is slowly winning.
func _add_roof(cottage: Node3D) -> void:
	var slope := Vector2(WALLS.z + ROOF_OVERHANG, ROOF_RISE * (WALLS.z + ROOF_OVERHANG) / WALLS.z)
	var angle := slope.angle()
	var length := slope.length()
	var ridge := WALLS.y + ROOF_RISE + 0.12
	var half_width := WALLS.x + ROOF_OVERHANG
	var patches := FastNoiseLite.new()
	patches.seed = 3
	patches.frequency = 0.28
	const ROWS := 11
	var shingles: Array[Transform3D] = []
	var tints: Array[Color] = []
	for side: float in [-1.0, 1.0]:
		var tilt := Basis(Vector3.RIGHT, angle * side)
		var down := tilt * Vector3(0.0, 0.0, side)
		Paint.part(cottage, Paint.box(Vector3(half_width * 2.0, 0.14, length)), DARK_WOOD,
			Vector3(0.0, ridge, 0.0) + down * length / 2.0 - tilt.y * 0.12, Vector3(rad_to_deg(angle * side), 0.0, 0.0))
		for row in ROWS:
			var along := length * (row + 0.5) / ROWS
			var x := -half_width - (0.3 if row % 2 == 0 else 0.0)
			while x < half_width:
				var width := _rng.randf_range(0.48, 0.66)
				var middle := clampf(x + width / 2.0, -half_width + 0.2, half_width - 0.2)
				x += width
				var at := Vector3(middle, ridge, 0.0) + down * along + tilt.y * _rng.randf_range(0.0, 0.05)
				# Each row rests on the one below, so its lower edge lifts.
				var lift := tilt * Basis(Vector3.RIGHT, -0.10 * side) * Basis(Vector3.UP, _rng.randf_range(-0.05, 0.05))
				shingles.append(Transform3D(lift.scaled_local(Vector3(width - 0.02, 0.13, length / ROWS * 1.5)), at))
				var moss := smoothstep(-0.42, -0.02, patches.get_noise_2d(middle * 2.0, along * 2.0 * side))
				var clay := Palette.TERRACOTTA.lerp(Palette.DRY_SOIL, _rng.randf_range(0.2, 0.7))
				tints.append(clay.lerp(Palette.MOSS.lerp(Color("7f9450"), _rng.randf()), moss * 0.92))
	_draw_many(Paint.rounded(Vector3.ONE, 0.45), Color.WHITE, shingles, cottage, tints)
	var caps: Array[Transform3D] = []
	for i in 15:
		var x := lerpf(-half_width + 0.25, half_width - 0.25, i / 14.0)
		caps.append(Transform3D(Basis.from_scale(Vector3(0.64, 0.3, 0.5)), Vector3(x, ridge + 0.06, 0.0)))
	_draw_many(Paint.rounded(Vector3.ONE, 0.6), Palette.TERRACOTTA.lerp(Palette.DRY_SOIL, 0.4), caps, cottage)


func _add_door(cottage: Node3D) -> void:
	var door := Node3D.new()
	door.position = Vector3(0.0, 0.0, WALLS.z)
	cottage.add_child(door)
	for x: float in [-0.72, 0.72]:
		Paint.part(door, Paint.rounded(Vector3(0.24, 2.2, 0.4), 0.2), WOOD, Vector3(x, 1.05, 0.0))
	Paint.part(door, Paint.rounded(Vector3(1.9, 0.3, 0.46), 0.2), WOOD, Vector3(0.0, 2.2, 0.0))
	for i in 4:
		var tone := Palette.DOOR_GREEN.darkened(0.05 * (i % 2))
		Paint.part(door, Paint.rounded(Vector3(0.33, 2.05, 0.2), 0.14), tone, Vector3(-0.47 + i * 0.313, 1.02, 0.02))
	Paint.part(door, Paint.ball(0.07), Palette.BUTTER.darkened(0.2), Vector3(0.42, 1.0, 0.16))
	_glass(door, Paint.box(Vector3(0.5, 0.42, 0.1)), Vector3(0.0, 1.62, 0.1), Vector3.ZERO)
	for turn: float in [0.0, 90.0]:
		Paint.part(door, Paint.box(Vector3(0.05, 0.5 if turn == 0.0 else 0.56, 0.12)), WOOD, Vector3(0.0, 1.62, 0.11),
			Vector3(0.0, 0.0, turn))
	Paint.part(cottage, Paint.rounded(Vector3(2.2, 0.24, 1.1), 0.3), STONE.darkened(0.06), Vector3(0.0, 0.0, WALLS.z + 0.6))


## A small paned window with shutters and a flower box.
func _add_window(cottage: Node3D, at: Vector3, turn: float) -> void:
	var window := Node3D.new()
	window.position = at
	window.rotation.y = turn
	cottage.add_child(window)
	_glass(window, Paint.box(Vector3(0.9, 1.0, 0.16)), Vector3.ZERO, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		Paint.part(window, Paint.rounded(Vector3(0.13, 1.16, 0.28), 0.2), WOOD, Vector3(0.47 * side, 0.0, 0.03))
		Paint.part(window, Paint.rounded(Vector3(1.06, 0.13, 0.28), 0.2), WOOD, Vector3(0.0, 0.52 * side, 0.03))
		Paint.part(window, Paint.rounded(Vector3(0.36, 1.15, 0.1), 0.16), Palette.DOOR_GREEN, Vector3(0.74 * side, 0.0, 0.16),
			Vector3(0.0, 9.0 * side, 0.0))
	Paint.part(window, Paint.box(Vector3(0.06, 1.0, 0.2)), WOOD, Vector3(0.0, 0.0, 0.03))
	Paint.part(window, Paint.box(Vector3(0.9, 0.06, 0.2)), WOOD, Vector3(0.0, 0.0, 0.03))
	_add_window_box(window)


func _add_flowerpot(parent: Node3D, at: Vector3, size: float) -> void:
	var pot := Node3D.new()
	pot.position = at
	pot.scale = Vector3.ONE * size
	parent.add_child(pot)
	Paint.part(pot, Paint.lathe([
		Vector2(0.0, 0.0), Vector2(0.24, 0.0), Vector2(0.33, 0.42), Vector2(0.38, 0.43), Vector2(0.38, 0.55), Vector2(0.3, 0.55), Vector2(0.0, 0.5),
	], 20), Palette.TERRACOTTA)
	Paint.part(pot, Paint.ball(0.4), LEAF_GREEN, Vector3(0.0, 0.78, 0.0), Vector3.ZERO, Vector3(1.0, 0.85, 1.0))
	for i in 14:
		var y := lerpf(0.95, 0.05, i / 13.0)
		var ring := sqrt(1.0 - y * y)
		var out := Vector3(cos(i * 2.4) * ring, y * 0.85, sin(i * 2.4) * ring)
		Paint.part(pot, Paint.ball(0.075), Palette.CREAM if i % 3 else Palette.BLOSSOM, Vector3(0.0, 0.78, 0.0) + out * 0.4)


func _add_box_shape(body: StaticBody3D, size: Vector3, at: Vector3, turn := Basis.IDENTITY) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.transform = Transform3D(turn, at)
	body.add_child(shape)


func _add_window_box(window: Node3D) -> void:
	Paint.part(window, Paint.box(Vector3(1.2, 0.24, 0.34)), WOOD, Vector3(0.0, -0.72, 0.28))
	var colors: Array[Color] = [Palette.BLOSSOM, Palette.BUTTER, Palette.BLOSSOM, Color("9a86c4"), Palette.CREAM]
	for i in colors.size():
		var x := -0.5 + 0.25 * i
		Paint.part(window, Paint.ball(0.15), LEAF_GREEN, Vector3(x, -0.56, 0.3))
		Paint.part(window, Paint.ball(0.09), colors[i], Vector3(x, -0.42 + 0.04 * (i % 2), 0.36))


func _glass(parent: Node3D, mesh: Mesh, at: Vector3, turn: Vector3) -> void:
	Paint.part(parent, mesh, Color.WHITE, at, turn).material_override = _glass_material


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
				var rail := Paint.part(body, Paint.box(Vector3(span_length, 0.11, 0.07)), DARK_WOOD,
					Vector3(middle.x, rail_height, middle.y))
				rail.basis = turn
			_add_box_shape(body, Vector3(span_length, 2.4, 0.3), Vector3(middle.x, 1.2, middle.y), turn)
			var count := roundi(span_length / 0.5)
			for j in count + 1:
				var at := from + along * lerpf(span.x, span.y, float(j) / count)
				var jitter := _rng.randf_range(-0.08, 0.08)
				var lean := turn * Basis(Vector3.BACK, _rng.randf_range(-0.05, 0.05))
				pickets.append(Transform3D(lean, Vector3(at.x, 0.44 + jitter, at.y)))
				tints.append(WOOD.lerp(DARK_WOOD, _rng.randf() * 0.6))
	_draw_many(picket, Color.WHITE, pickets, self, tints)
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
	_draw_many(slab, STONE.lightened(0.06), stones)


func _add_lantern(spot: Vector2) -> void:
	var lantern := StaticBody3D.new()
	lantern.position = _map.on_ground(spot)
	lantern.rotation.y = _rng.randf() * TAU
	add_child(lantern)
	_add_box_shape(lantern, Vector3(0.3, 4.0, 0.3), Vector3(0.0, 2.0, 0.0))
	Paint.part(lantern, Paint.tube(0.08, 0.06, 1.7, 8), DARK_WOOD, Vector3(0.0, 0.85, 0.0))
	Paint.part(lantern, Paint.box(Vector3(0.5, 0.07, 0.07)), DARK_WOOD, Vector3(0.18, 1.66, 0.0))
	Paint.part(lantern, Paint.tube(0.17, 0.17, 0.04, 8), DARK_WOOD, Vector3(0.38, 1.18, 0.0))
	_glass(lantern, Paint.tube(0.13, 0.13, 0.28, 8), Vector3(0.38, 1.34, 0.0), Vector3.ZERO)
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
	for cluster: Vector2 in [Vector2(-22.6, -12.6), Vector2(-6.0, -27.6), Vector2(16.6, -21.4), Vector2(-26.6, 7.6),
			Vector2(-24.8, 29.6), Vector2(10.2, 27.4), Vector2(28.0, 22.6), Vector2(-34.6, -4.4)]:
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
	var center := Vector3(MapData.POND.x, MapData.WATER_LEVEL + 0.03, MapData.POND.y)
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
	for i in 38:
		var angle := TAU * i / 38.0
		if absf(angle_difference(angle, PI + 0.65)) < 0.3:
			continue
		var point := MapData.POND + Vector2.from_angle(angle) * (MapData.POND_RADIUS + 0.55 + _rng.randf_range(-0.12, 0.12))
		var turn := Basis(Vector3.UP, -angle + _rng.randf_range(-0.2, 0.2))
		rim.append(Transform3D(turn.scaled_local(Vector3(0.8, 0.42, _rng.randf_range(0.9, 1.2))), _map.on_ground(point)))
		rim_tints.append(STONE.lerp(Color("a8957c"), _rng.randf()))
	_draw_many(Paint.rounded(Vector3.ONE, 0.5), Color.WHITE, rim, self, rim_tints)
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
	_draw_many(Paint.tube(0.035, 0.015, 1.0, 5), Color("8b9c56"), reeds)
	_draw_many(Paint.tube(0.07, 0.07, 0.34, 8), DARK_WOOD, heads)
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
	var barrel := StaticBody3D.new()
	barrel.position = _map.on_ground(Vector2(-17.6, -20.6))
	add_child(barrel)
	_add_box_shape(barrel, Vector3(1.1, 1.2, 1.1), Vector3(0.0, 0.6, 0.0))
	Paint.part(barrel, Paint.lathe([
		Vector2(0.5, 0.0), Vector2(0.62, 0.45), Vector2(0.62, 0.75), Vector2(0.5, 1.2), Vector2(0.42, 1.2), Vector2(0.42, 1.05), Vector2(0.0, 1.05),
	], 18), WOOD)
	for height: float in [0.28, 0.92]:
		Paint.part(barrel, Paint.tube(0.6, 0.6, 0.08, 18), Palette.TIN.darkened(0.15), Vector3(0.0, height, 0.0))

	var barrow := StaticBody3D.new()
	barrow.position = _map.on_ground(Vector2(-12.6, -8.4))
	barrow.rotation.y = 0.7
	add_child(barrow)
	_add_box_shape(barrow, Vector3(1.0, 1.0, 2.1), Vector3(0.0, 0.5, 0.2))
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
	sign_post.position = _map.on_ground(Vector2(-2.6, -15.0))
	# Turned to greet gnomes stepping off the path from the cottage.
	sign_post.rotation.y = PI / 2.0 - 0.25
	add_child(sign_post)
	_add_box_shape(sign_post, Vector3(1.5, 3.0, 0.3), Vector3(0.0, 1.5, 0.0))
	Paint.part(sign_post, Paint.box(Vector3(0.14, 0.9, 0.1)), DARK_WOOD, Vector3(0.0, 0.4, -0.1))
	Paint.part(sign_post, Paint.box(Vector3(1.5, 0.55, 0.1)), WOOD, Vector3(0.0, 1.1, -0.1), Vector3(0.0, 0.0, 2.0))
	for face: float in [-1.0, 1.0]:
		var words := Label3D.new()
		words.text = "Cottage Hollow"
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


func _draw_many(mesh: Mesh, color: Color, transforms: Array[Transform3D], parent: Node3D = self,
		tints: Array[Color] = []) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
		multimesh.set_instance_color(i, tints[i] if i < tints.size() else Color.WHITE)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = Paint.toon(color)
	parent.add_child(instance)
