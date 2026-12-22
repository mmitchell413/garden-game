class_name Home
extends StaticBody3D
## The house where gnomes sleep. Every garden has its own kind, all of them about the same
## size, with the front door facing +Z.

const LEAF_GREEN := Color("7c9f56")

var _rng := RandomNumberGenerator.new()
## The material of windows and lamps, which shine at night.
var _glass: Material
## Half the width and depth, and the height of the walls.
var _walls := Vector3(3.6, 2.7, 2.5)
var _rise := 2.9
var _overhang := 0.55
var _wood := Palette.HONEY_OAK
var _dark_wood := Palette.DARK_OAK
var _stone := Palette.FIELD_STONE
## Doors and shutters.
var _accent := Palette.DOOR_GREEN
var _tiles := Palette.TERRACOTTA
var _worn_tiles := Palette.DRY_SOIL
var _mossiness := 1.0


func build(style: String, glass: Material) -> void:
	_rng.seed = 31
	_glass = glass
	match style:
		"farmhouse":
			_build_farmhouse()
		"stump":
			_build_stump()
		"villa":
			_build_villa()
		"chalet":
			_build_chalet()
		"hut":
			_build_hut()
		_:
			_build_stone()


func _build_stone() -> void:
	Paint.part(self, Paint.box(Vector3(_walls.x * 2.0, _walls.y + 0.4, _walls.z * 2.0)), _stone.lightened(0.12),
		Vector3(0.0, _walls.y / 2.0 - 0.2, 0.0))
	_add_gables(_stone.lightened(0.12))
	_add_wall_stones()
	_add_roof()
	_add_door()
	for x: float in [-2.25, 2.25]:
		_add_window(Vector3(x, 1.55, _walls.z), 0.0)
	_add_window(Vector3(_walls.x, 1.55, 0.2), PI / 2.0)
	_add_window(Vector3(-_walls.x, 1.55, 0.2), -PI / 2.0)
	_add_window(Vector3(0.5, 1.55, -_walls.z), PI)

	Paint.part(self, Paint.rounded(Vector3(0.95, 2.6, 0.95), 0.18), _stone.darkened(0.08), Vector3(-2.1, 5.3, -0.7))
	Paint.part(self, Paint.rounded(Vector3(1.2, 0.26, 1.2), 0.3), _stone.darkened(0.2), Vector3(-2.1, 6.5, -0.7))
	for x: float in [-0.2, 0.2]:
		Paint.part(self, Paint.tube(0.16, 0.13, 0.4, 12), Palette.TERRACOTTA, Vector3(-2.1 + x, 6.8, -0.7))
	_add_smoke(Vector3(-2.3, 7.0, -0.7))
	# A flowering shrub in a pot on each side of the door.
	for x: float in [-1.15, 1.15]:
		_add_flowerpot(Vector3(x, 0.0, _walls.z + 0.65), 1.0)

	Props.add_box(self, Vector3(_walls.x * 2.0 + 0.1, 9.0, _walls.z * 2.0 + 0.1), Vector3(0.0, 4.0, 0.0))


## Rows of uneven field stones over every wall, leaving room for the door and windows.
func _add_wall_stones() -> void:
	const ROW := 0.42
	var stones: Array[Transform3D] = []
	var tints: Array[Color] = []
	for wall in 4:
		var turn := Basis(Vector3.UP, wall * PI / 2.0)
		var is_long := wall % 2 == 0
		var half := _walls.x if is_long else _walls.z
		var depth := _walls.z if is_long else _walls.x
		for row in 14:
			var height := 0.1 + row * ROW
			var reach := half
			if height > _walls.y:
				if is_long:
					break
				reach = half * (1.0 - (height - _walls.y) / _rise) - 0.25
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
				tints.append(_stone.lerp(Color("a8957c"), _rng.randf()).lerp(Palette.CREAM, _rng.randf() * 0.25))
	Props.draw_many(self, Paint.rounded(Vector3.ONE, 0.3), Color.WHITE, stones, tints)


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


## Shingles that the moss is slowly winning.
func _add_roof() -> void:
	var slope := Vector2(_walls.z + _overhang, _rise * (_walls.z + _overhang) / _walls.z)
	var angle := slope.angle()
	var length := slope.length()
	var ridge := _walls.y + _rise + 0.12
	var half_width := _walls.x + _overhang
	var patches := FastNoiseLite.new()
	patches.seed = 3
	patches.frequency = 0.28
	const ROWS := 11
	var shingles: Array[Transform3D] = []
	var tints: Array[Color] = []
	for side: float in [-1.0, 1.0]:
		var tilt := Basis(Vector3.RIGHT, angle * side)
		var down := tilt * Vector3(0.0, 0.0, side)
		Paint.part(self, Paint.box(Vector3(half_width * 2.0, 0.14, length)), _dark_wood,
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
				var clay := _tiles.lerp(_worn_tiles, _rng.randf_range(0.2, 0.7))
				tints.append(clay.lerp(Palette.MOSS.lerp(Color("7f9450"), _rng.randf()), moss * 0.92 * _mossiness))
	Props.draw_many(self, Paint.rounded(Vector3.ONE, 0.45), Color.WHITE, shingles, tints)
	var caps: Array[Transform3D] = []
	for i in 15:
		var x := lerpf(-half_width + 0.25, half_width - 0.25, i / 14.0)
		caps.append(Transform3D(Basis.from_scale(Vector3(0.64, 0.3, 0.5)), Vector3(x, ridge + 0.06, 0.0)))
	Props.draw_many(self, Paint.rounded(Vector3.ONE, 0.6), _tiles.lerp(_worn_tiles, 0.4), caps)


func _add_door() -> void:
	var door := Node3D.new()
	door.position = Vector3(0.0, 0.0, _walls.z)
	add_child(door)
	for x: float in [-0.72, 0.72]:
		Paint.part(door, Paint.rounded(Vector3(0.24, 2.2, 0.4), 0.2), _wood, Vector3(x, 1.05, 0.0))
	Paint.part(door, Paint.rounded(Vector3(1.9, 0.3, 0.46), 0.2), _wood, Vector3(0.0, 2.2, 0.0))
	for i in 4:
		var tone := _accent.darkened(0.05 * (i % 2))
		Paint.part(door, Paint.rounded(Vector3(0.33, 2.05, 0.2), 0.14), tone, Vector3(-0.47 + i * 0.313, 1.02, 0.02))
	Paint.part(door, Paint.ball(0.07), Palette.BUTTER.darkened(0.2), Vector3(0.42, 1.0, 0.16))
	Props.glow(door, _glass, Paint.box(Vector3(0.5, 0.42, 0.1)), Vector3(0.0, 1.62, 0.1), Vector3.ZERO)
	for turn: float in [0.0, 90.0]:
		Paint.part(door, Paint.box(Vector3(0.05, 0.5 if turn == 0.0 else 0.56, 0.12)), _wood, Vector3(0.0, 1.62, 0.11),
			Vector3(0.0, 0.0, turn))
	Paint.part(self, Paint.rounded(Vector3(2.2, 0.24, 1.1), 0.3), _stone.darkened(0.06), Vector3(0.0, 0.0, _walls.z + 0.6))


## A small paned window with shutters and a flower box.
func _add_window(at: Vector3, turn: float) -> void:
	var window := Node3D.new()
	window.position = at
	window.rotation.y = turn
	add_child(window)
	Props.glow(window, _glass, Paint.box(Vector3(0.9, 1.0, 0.16)), Vector3.ZERO, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		Paint.part(window, Paint.rounded(Vector3(0.13, 1.16, 0.28), 0.2), _wood, Vector3(0.47 * side, 0.0, 0.03))
		Paint.part(window, Paint.rounded(Vector3(1.06, 0.13, 0.28), 0.2), _wood, Vector3(0.0, 0.52 * side, 0.03))
		Paint.part(window, Paint.rounded(Vector3(0.36, 1.15, 0.1), 0.16), _accent, Vector3(0.74 * side, 0.0, 0.16),
			Vector3(0.0, 9.0 * side, 0.0))
	Paint.part(window, Paint.box(Vector3(0.06, 1.0, 0.2)), _wood, Vector3(0.0, 0.0, 0.03))
	Paint.part(window, Paint.box(Vector3(0.9, 0.06, 0.2)), _wood, Vector3(0.0, 0.0, 0.03))
	_add_window_box(window)


func _add_window_box(window: Node3D) -> void:
	Paint.part(window, Paint.box(Vector3(1.2, 0.24, 0.34)), _wood, Vector3(0.0, -0.72, 0.28))
	var colors: Array[Color] = [Palette.BLOSSOM, Palette.BUTTER, Palette.BLOSSOM, Color("9a86c4"), Palette.CREAM]
	for i in colors.size():
		var x := -0.5 + 0.25 * i
		Paint.part(window, Paint.ball(0.15), LEAF_GREEN, Vector3(x, -0.56, 0.3))
		Paint.part(window, Paint.ball(0.09), colors[i], Vector3(x, -0.42 + 0.04 * (i % 2), 0.36))


func _add_flowerpot(at: Vector3, size: float) -> void:
	var pot := Node3D.new()
	pot.position = at
	pot.scale = Vector3.ONE * size
	add_child(pot)
	Paint.part(pot, Paint.lathe([
		Vector2(0.0, 0.0), Vector2(0.24, 0.0), Vector2(0.33, 0.42), Vector2(0.38, 0.43), Vector2(0.38, 0.55), Vector2(0.3, 0.55), Vector2(0.0, 0.5),
	], 20), Palette.TERRACOTTA)
	Paint.part(pot, Paint.ball(0.4), LEAF_GREEN, Vector3(0.0, 0.78, 0.0), Vector3.ZERO, Vector3(1.0, 0.85, 1.0))
	for i in 14:
		var y := lerpf(0.95, 0.05, i / 13.0)
		var ring := sqrt(1.0 - y * y)
		var out := Vector3(cos(i * 2.4) * ring, y * 0.85, sin(i * 2.4) * ring)
		Paint.part(pot, Paint.ball(0.075), Palette.CREAM if i % 3 else Palette.BLOSSOM, Vector3(0.0, 0.78, 0.0) + out * 0.4)


func _add_smoke(at: Vector3) -> void:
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
	add_child(smoke)


func _add_gables(color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var gable := PrismMesh.new()
		gable.size = Vector3(_walls.z * 2.0, _rise, 0.3)
		Paint.part(self, gable, color, Vector3(side * (_walls.x - 0.15), _walls.y + _rise / 2.0, 0.0), Vector3(0.0, 90.0, 0.0))


## Red boards, white trim and a porch, with a wind pump turning beside it (see Backdrop).
func _build_farmhouse() -> void:
	const BOARDS := Color("b5564a")
	_wood = Color("efe7d6")
	_dark_wood = Color("6d5a4e")
	_accent = Color("efe7d6")
	_tiles = Color("7f8790")
	_worn_tiles = Color("6a6f78")
	_mossiness = 0.0
	_rise = 3.3
	Paint.part(self, Paint.box(Vector3(_walls.x * 2.0, _walls.y + 0.4, _walls.z * 2.0)), BOARDS, Vector3(0.0, _walls.y / 2.0 - 0.2, 0.0))
	_add_gables(BOARDS)
	# Overlapping boards all the way up.
	for row in 9:
		var y := 0.2 + row * 0.3
		for side: float in [-1.0, 1.0]:
			Paint.part(self, Paint.box(Vector3(_walls.x * 2.0 + 0.08, 0.05, 0.06)), BOARDS.darkened(0.16), Vector3(0.0, y, side * _walls.z))
			Paint.part(self, Paint.box(Vector3(0.06, 0.05, _walls.z * 2.0 + 0.08)), BOARDS.darkened(0.16), Vector3(side * _walls.x, y, 0.0))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			Paint.part(self, Paint.box(Vector3(0.24, _walls.y, 0.24)), _wood, Vector3(x * _walls.x, _walls.y / 2.0, z * _walls.z))
	_add_roof()
	_add_door()
	for x: float in [-2.25, 2.25]:
		_add_window(Vector3(x, 1.55, _walls.z), 0.0)
	_add_window(Vector3(_walls.x, 1.55, 0.2), PI / 2.0)
	_add_window(Vector3(-_walls.x, 1.55, 0.2), -PI / 2.0)
	# A small round window under each gable.
	for side: float in [-1.0, 1.0]:
		Paint.part(self, Paint.tube(0.5, 0.5, 0.12, 20), _wood, Vector3(side * (_walls.x + 0.02), 4.0, 0.0), Vector3(0.0, 0.0, 90.0))
		Props.glow(self, _glass, Paint.tube(0.38, 0.38, 0.16, 20), Vector3(side * (_walls.x + 0.03), 4.0, 0.0), Vector3(0.0, 0.0, 90.0))
	Paint.part(self, Paint.box(Vector3(0.8, 2.4, 0.8)), Color("9c6a58"), Vector3(2.2, 5.4, -0.7))
	Paint.part(self, Paint.box(Vector3(1.0, 0.2, 1.0)), Color("7d5648"), Vector3(2.2, 6.6, -0.7))
	_add_smoke(Vector3(2.2, 6.9, -0.7))
	for x: float in [-1.15, 1.15]:
		_add_flowerpot(Vector3(x, 0.0, _walls.z + 0.65), 1.0)
	Props.add_box(self, Vector3(_walls.x * 2.0 + 0.1, 9.0, _walls.z * 2.0 + 0.1), Vector3(0.0, 4.0, 0.0))


## The stump of an enormous old tree, with a mushroom for a roof.
func _build_stump() -> void:
	const BARK := Color("7d5f49")
	_accent = Color("8a5a3c")
	var trunk := Paint.lathe([
		Vector2(4.0, -0.4), Vector2(3.2, 0.1), Vector2(2.75, 0.9), Vector2(2.55, 2.2), Vector2(2.6, 3.4), Vector2(2.75, 3.9), Vector2(0.0, 3.9),
	], 30)
	Paint.part(self, trunk, BARK)
	# Ridges of bark, and roots that spread wide.
	for i in 26:
		var angle := TAU * i / 26.0
		var out := Vector3(sin(angle), 0.0, cos(angle))
		if out.z > 0.86:
			continue
		var ridge := Paint.part(self, Paint.rounded(Vector3(0.34, 3.7, 0.3), 0.5), BARK.darkened(0.06 + 0.1 * (i % 3)), out * 2.68 + Vector3.UP * 1.9)
		ridge.rotation = Vector3(0.03, angle, _rng.randf_range(-0.05, 0.05))
	for i in 7:
		var angle := TAU * (i + 0.5) / 7.0
		var out := Vector3(sin(angle), 0.0, cos(angle))
		var root := Paint.part(self, Paint.ball(0.8), BARK.darkened(0.08), out * 3.3 + Vector3.UP * 0.05)
		root.basis = Basis(Vector3.UP, angle).scaled_local(Vector3(0.6, 0.55, 1.5))
	# The cap, with its gills and pale spots.
	Paint.part(self, Paint.lathe([Vector2(2.3, 3.6), Vector2(4.3, 4.0), Vector2(4.35, 4.1)], 34), Color("ead9bd"))
	Paint.part(self, Paint.lathe([
		Vector2(4.35, 4.05), Vector2(4.5, 4.35), Vector2(4.1, 5.3), Vector2(3.1, 6.3), Vector2(1.7, 7.0), Vector2(0.0, 7.2),
	], 34), Color("b4523f"))
	for i in 17:
		var angle := i * 2.39996
		var ring := sqrt((i + 0.6) / 17.0)
		var height := 4.25 + 2.85 * sqrt(1.0 - pow(ring * 0.9, 2.0))
		var spot := Paint.part(self, Paint.ball(_rng.randf_range(0.26, 0.5)), Palette.CREAM, Vector3(sin(angle) * ring * 4.1, height, cos(angle) * ring * 4.1))
		spot.scale = Vector3(1.0, 0.35, 1.0)
	for i in 12:
		var angle := TAU * i / 12.0 + 0.3
		Paint.part(self, Paint.ball(_rng.randf_range(0.3, 0.6)), Palette.MOSS.darkened(_rng.randf() * 0.3),
			Vector3(sin(angle) * 3.1, 0.15, cos(angle) * 3.1), Vector3.ZERO, Vector3(1.3, 0.6, 1.0))
	_add_round_door(Vector3(0.0, 0.0, 2.55))
	for angle: float in [0.75, -0.75, 2.2, -2.2]:
		_add_round_window(Vector3(sin(angle) * 2.62, 2.1, cos(angle) * 2.62), angle)
	Paint.part(self, Paint.tube(0.28, 0.24, 1.6, 12), Palette.TIN.darkened(0.2), Vector3(1.8, 6.9, -1.4))
	Paint.part(self, Paint.tube(0.45, 0.1, 0.35, 12), Palette.TIN.darkened(0.3), Vector3(1.8, 7.85, -1.4))
	_add_smoke(Vector3(1.8, 8.0, -1.4))
	_add_round_body(2.75)


func _add_round_body(radius: float) -> void:
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = 9.0
	shape.shape = cylinder
	shape.position.y = 4.0
	add_child(shape)


func _add_round_door(at: Vector3) -> void:
	Paint.part(self, Paint.tube(1.12, 1.12, 0.3, 28), _wood, at + Vector3(0.0, 1.0, 0.0), Vector3(90.0, 0.0, 0.0))
	Paint.part(self, Paint.tube(0.94, 0.94, 0.4, 28), _accent, at + Vector3(0.0, 1.0, 0.0), Vector3(90.0, 0.0, 0.0))
	for x: float in [-0.45, 0.0, 0.45]:
		Paint.part(self, Paint.box(Vector3(0.04, 1.7 if x == 0.0 else 1.5, 0.05)), _accent.darkened(0.25), at + Vector3(x, 1.0, 0.2))
	Props.glow(self, _glass, Paint.tube(0.26, 0.26, 0.12, 18), at + Vector3(0.0, 1.45, 0.2), Vector3(90.0, 0.0, 0.0))
	Paint.part(self, Paint.ball(0.08), Palette.BUTTER.darkened(0.2), at + Vector3(0.62, 0.95, 0.26))
	Paint.part(self, Paint.rounded(Vector3(2.0, 0.24, 1.0), 0.3), _stone.darkened(0.06), at + Vector3(0.0, 0.0, 0.5))


func _add_round_window(at: Vector3, turn: float) -> void:
	var window := Node3D.new()
	window.position = at
	window.rotation.y = turn
	add_child(window)
	Paint.part(window, Paint.tube(0.56, 0.56, 0.22, 22), _wood, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	Props.glow(window, _glass, Paint.tube(0.43, 0.43, 0.3, 22), Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	for turned: float in [0.0, 90.0]:
		Paint.part(window, Paint.box(Vector3(0.06, 0.86, 0.34)), _wood, Vector3.ZERO, Vector3(0.0, 0.0, turned))


## Whitewashed walls, blue shutters and warm clay tiles.
func _build_villa() -> void:
	const PLASTER := Color("f3ead9")
	_wood = Color("d8c7a8")
	_accent = Color("4f86b0")
	_stone = Color("dccbb0")
	_tiles = Color("d08a5c")
	_worn_tiles = Color("b9744c")
	_mossiness = 0.0
	_rise = 1.5
	Paint.part(self, Paint.box(Vector3(_walls.x * 2.0, _walls.y + 0.4, _walls.z * 2.0)), PLASTER, Vector3(0.0, _walls.y / 2.0 - 0.2, 0.0))
	_add_gables(PLASTER)
	_add_roof()
	# A tower room with a blue dome at one end.
	Paint.part(self, Paint.box(Vector3(2.6, 5.4, 2.6)), PLASTER.lightened(0.1), Vector3(-2.6, 2.5, -1.4))
	Paint.part(self, Paint.box(Vector3(2.9, 0.22, 2.9)), _stone, Vector3(-2.6, 5.2, -1.4))
	Paint.part(self, Paint.ball(1.25), _accent, Vector3(-2.6, 5.3, -1.4), Vector3.ZERO, Vector3(1.0, 0.9, 1.0))
	Paint.part(self, Paint.tube(0.06, 0.02, 0.6, 8), _stone, Vector3(-2.6, 6.6, -1.4))
	for turn: float in [0.0, -PI / 2.0]:
		var out := Vector3(sin(turn), 0.0, cos(turn))
		Paint.part(self, Paint.tube(0.4, 0.4, 0.1, 18), _wood, Vector3(-2.6, 4.2, -1.4) + out * 1.3, Vector3(90.0, rad_to_deg(turn), 0.0))
		Props.glow(self, _glass, Paint.tube(0.3, 0.3, 0.14, 18), Vector3(-2.6, 4.2, -1.4) + out * 1.3, Vector3(90.0, rad_to_deg(turn), 0.0))
	_add_door()
	for x: float in [-2.25, 2.25]:
		_add_window(Vector3(x, 1.55, _walls.z), 0.0)
	_add_window(Vector3(_walls.x, 1.55, 0.2), PI / 2.0)
	_add_window(Vector3(-_walls.x, 1.55, 0.6), -PI / 2.0)
	# Bougainvillea climbs one corner.
	for i in 34:
		var climb := _rng.randf()
		var at := Vector3(3.5 - _rng.randf() * (0.5 + climb * 1.2), 0.2 + climb * 3.0, _walls.z + 0.1 + _rng.randf() * 0.15)
		Paint.part(self, Paint.ball(_rng.randf_range(0.14, 0.28)), LEAF_GREEN if i % 3 == 0 else Color("c65b8f").lightened(_rng.randf() * 0.2), at)
	for x: float in [-1.15, 1.15]:
		_add_flowerpot(Vector3(x, 0.0, _walls.z + 0.65), 1.0)
	Props.add_box(self, Vector3(_walls.x * 2.0 + 0.5, 9.0, _walls.z * 2.0 + 0.4), Vector3(-0.1, 4.0, -0.1))


## Stacked logs under a steep roof that lets the snow slide off.
func _build_chalet() -> void:
	const LOG := Color("a5714a")
	_wood = Color("e3cfa8")
	_dark_wood = Color("6b4a35")
	_accent = Color("a8483d")
	_tiles = Color("7a5a45")
	_worn_tiles = Color("5f4a3d")
	_mossiness = 0.25
	_rise = 4.0
	_overhang = 0.95
	Paint.part(self, Paint.box(Vector3(_walls.x * 2.0 - 0.3, _walls.y + 0.4, _walls.z * 2.0 - 0.3)), LOG.darkened(0.3), Vector3(0.0, _walls.y / 2.0 - 0.2, 0.0))
	_add_gables(LOG.darkened(0.12))
	# Logs lie one on another and cross at the corners.
	for row in 8:
		var y := 0.42 + row * 0.33
		for side: float in [-1.0, 1.0]:
			var tone := LOG.darkened(_rng.randf() * 0.14)
			Paint.part(self, Paint.tube(0.19, 0.19, _walls.x * 2.0 + 0.7, 10), tone, Vector3(0.0, y, side * (_walls.z - 0.1)), Vector3(0.0, 0.0, 90.0))
			Paint.part(self, Paint.tube(0.19, 0.19, _walls.z * 2.0 + 0.7, 10), tone.darkened(0.05), Vector3(side * (_walls.x - 0.1), y - 0.16, 0.0), Vector3(90.0, 0.0, 0.0))
	Paint.part(self, Paint.rounded(Vector3(_walls.x * 2.0 + 0.5, 0.5, _walls.z * 2.0 + 0.5), 0.2), _stone.darkened(0.12), Vector3(0.0, 0.08, 0.0))
	_add_roof()
	_add_door()
	for x: float in [-2.25, 2.25]:
		_add_window(Vector3(x, 1.55, _walls.z + 0.06), 0.0)
	_add_window(Vector3(_walls.x + 0.06, 1.55, 0.2), PI / 2.0)
	_add_window(Vector3(-_walls.x - 0.06, 1.55, 0.2), -PI / 2.0)
	for side: float in [-1.0, 1.0]:
		_add_window(Vector3(side * _walls.x, 4.2, 0.0), side * PI / 2.0)
	Paint.part(self, Paint.rounded(Vector3(1.1, 3.4, 1.1), 0.18), _stone.darkened(0.08), Vector3(-2.0, 6.0, -0.8))
	Paint.part(self, Paint.rounded(Vector3(1.35, 0.26, 1.35), 0.3), _stone.darkened(0.25), Vector3(-2.0, 7.7, -0.8))
	_add_smoke(Vector3(-2.0, 8.0, -0.8))
	# Firewood stacked against the wall for the long winter.
	for row in 4:
		for i in 7 - row:
			Paint.part(self, Paint.tube(0.17, 0.17, 0.7, 9), LOG.lightened(0.1 + 0.06 * ((i + row) % 3)),
				Vector3(_walls.x + 0.5, 0.2 + row * 0.3, -1.9 + i * 0.34 + row * 0.17), Vector3(0.0, 0.0, 90.0))
	for x: float in [-1.15, 1.15]:
		_add_flowerpot(Vector3(x, 0.0, _walls.z + 0.75), 0.9)
	Props.add_box(self, Vector3(_walls.x * 2.0 + 0.6, 9.0, _walls.z * 2.0 + 0.4), Vector3(0.1, 4.0, 0.0))


## Bamboo walls on short stilts under a shaggy palm roof.
func _build_hut() -> void:
	const BAMBOO := Color("d3b878")
	const THATCH := Color("b8955a")
	_wood = Color("8f6a48")
	_dark_wood = Color("6b4c36")
	_accent = Color("3f8f8b")
	_stone = Color("a3825c")
	const FLOOR := 0.35
	Paint.part(self, Paint.box(Vector3(7.4, 0.2, 5.6)), _wood, Vector3(0.0, FLOOR - 0.1, 0.0))
	for x: float in [-3.4, 0.0, 3.4]:
		for z: float in [-2.6, 2.6]:
			Paint.part(self, Paint.tube(0.16, 0.14, 0.8, 9), _dark_wood, Vector3(x, 0.0, z))
	Paint.part(self, Paint.box(Vector3(6.2, 2.6, 4.4)), BAMBOO.darkened(0.25), Vector3(0.0, FLOOR + 1.3, 0.0))
	var canes: Array[Transform3D] = []
	var tints: Array[Color] = []
	for wall in 4:
		var turn := Basis(Vector3.UP, wall * PI / 2.0)
		var half := 3.1 if wall % 2 == 0 else 2.2
		var depth := 2.2 if wall % 2 == 0 else 3.1
		for i in roundi(half * 2.0 / 0.2) + 1:
			var x := -half + i * 0.2
			if wall == 0 and absf(x) < 0.7:
				continue
			canes.append(Transform3D(turn, turn * Vector3(x, FLOOR + 1.3, depth)))
			tints.append(BAMBOO.darkened(_rng.randf() * 0.16))
	Props.draw_many(self, Paint.tube(0.105, 0.105, 2.65, 7), Color.WHITE, canes, tints)
	for height: float in [0.6, 1.9]:
		for side: float in [-1.0, 1.0]:
			Paint.part(self, Paint.box(Vector3(6.5, 0.1, 0.1)), _dark_wood, Vector3(0.0, FLOOR + height, side * 2.32))
			Paint.part(self, Paint.box(Vector3(0.1, 0.1, 4.7)), _dark_wood, Vector3(side * 3.22, FLOOR + height, 0.0))
	# Layers of palm leaves, each hanging over the one below.
	for layer in 5:
		var share := layer / 5.0
		var half := Vector2(lerpf(4.5, 1.6, share), lerpf(3.6, 0.8, share))
		var y := lerpf(2.75, 5.0, share)
		var roof := Paint.tube(sqrt(2.0), sqrt(2.0) * 0.62, 1.05, 4)
		var skirt := Paint.part(self, roof, THATCH.darkened(0.05 * (layer % 2)), Vector3(0.0, y + 0.5, 0.0))
		skirt.basis = Basis.from_scale(Vector3(half.x, 1.0, half.y)) * Basis(Vector3.UP, PI / 4.0)
		var fringe: Array[Transform3D] = []
		var tones: Array[Color] = []
		for wall in 4:
			var turn := Basis(Vector3.UP, wall * PI / 2.0)
			var width := half.x if wall % 2 == 0 else half.y
			var depth := half.y if wall % 2 == 0 else half.x
			for i in roundi(width * 2.0 / 0.24) + 1:
				var lean := turn * Basis(Vector3.RIGHT, _rng.randf_range(-0.5, -0.25)) * Basis(Vector3.BACK, _rng.randf_range(-0.2, 0.2))
				fringe.append(Transform3D(lean, turn * Vector3(-width + i * 0.24, y - 0.05, depth)))
				tones.append(THATCH.lerp(Color("8f7a48"), _rng.randf() * 0.7))
		Props.draw_many(self, Paint.tube(0.02, 0.13, 0.62, 4), Color.WHITE, fringe, tones)
	Paint.part(self, Paint.rounded(Vector3(3.0, 0.4, 0.5), 0.5), THATCH.darkened(0.2), Vector3(0.0, 5.95, 0.0))
	# Shutters propped open, and a teal door.
	for i in 3:
		Paint.part(self, Paint.box(Vector3(0.42, 2.0, 0.12)), _accent.darkened(0.06 * (i % 2)), Vector3(-0.43 + i * 0.43, FLOOR + 1.0, 2.3))
	Paint.part(self, Paint.ball(0.07), Palette.BUTTER, Vector3(0.45, FLOOR + 1.0, 2.42))
	for x: float in [-2.0, 2.0]:
		_add_hut_window(Vector3(x, FLOOR + 1.35, 2.34), 0.0)
	_add_hut_window(Vector3(3.24, FLOOR + 1.35, 0.0), PI / 2.0)
	_add_hut_window(Vector3(-3.24, FLOOR + 1.35, 0.0), -PI / 2.0)
	Paint.part(self, Paint.box(Vector3(1.7, 0.16, 0.5)), _wood.lightened(0.1), Vector3(0.0, 0.1, 3.0))
	for x: float in [-1.4, 1.4]:
		_add_flowerpot(Vector3(x, 0.0, 3.1), 0.9)
	Props.add_box(self, Vector3(6.6, 9.0, 4.9), Vector3(0.0, 4.0, 0.0))


func _add_hut_window(at: Vector3, turn: float) -> void:
	var window := Node3D.new()
	window.position = at
	window.rotation.y = turn
	add_child(window)
	Props.glow(window, _glass, Paint.box(Vector3(1.0, 0.8, 0.1)), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		Paint.part(window, Paint.box(Vector3(0.1, 0.96, 0.16)), _dark_wood, Vector3(0.5 * side, 0.0, 0.0))
		Paint.part(window, Paint.box(Vector3(1.1, 0.1, 0.16)), _dark_wood, Vector3(0.0, 0.43 * side, 0.0))
	Paint.part(window, Paint.box(Vector3(1.1, 0.75, 0.06)), _accent, Vector3(0.0, 0.62, 0.32), Vector3(-62.0, 0.0, 0.0))
