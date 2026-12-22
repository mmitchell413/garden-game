class_name Backdrop
extends Node3D
## What lies beyond the edge of a garden: the sea, mountains or a wide plain, and one
## landmark that tells you where you are.

const SEA_SHADER := preload("res://shaders/sea.gdshader")
const FAR_SIZE := 1200.0
const SNOW := Color("dfe8f2")
const ROCK := Color("8d90a6")

var _map: MapData
var _rng := RandomNumberGenerator.new()
## Turns with the wind.
var _vanes: Node3D


func build(map: MapData, field: Texture2D, ground_material: Material) -> void:
	_map = map
	_rng.seed = 58
	if map.land.has("sea"):
		_add_sea(field)
	if map.land.get("horizon", false):
		_add_plain(-0.6, ground_material)
	if map.land.get("peaks", false):
		_add_plain(-26.5, ground_material)
		_add_peaks()
	match map.land["home"]:
		"farmhouse":
			_add_wind_pump(map.cottage + Vector2(-9.5, 3.5))
			_add_bales()
		"villa":
			_add_lighthouse(Vector3(92.0, map.sea, -34.0))
		"hut":
			_add_island(Vector3(-95.0, map.sea, -120.0))
			_add_canoe()


func turn_vanes(breeze: float, delta: float) -> void:
	if _vanes:
		_vanes.rotate_z(delta * (0.4 + breeze * 3.0))


func _add_sea(field: Texture2D) -> void:
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * FAR_SIZE
	sea.mesh = plane
	sea.position.y = _map.sea
	var material := ShaderMaterial.new()
	material.shader = SEA_SHADER
	material.set_shader_parameter("field", field)
	material.set_shader_parameter("ground_size", float(MapData.SIZE))
	material.set_shader_parameter("sea_level", _map.sea)
	sea.material_override = material
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)


## Open land as far as the eye can see, in the same colors as the meadow.
func _add_plain(height: float, ground_material: Material) -> void:
	var plain := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * FAR_SIZE
	plain.mesh = plane
	plain.position.y = height
	plain.material_override = ground_material
	plain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plain)
	for i in 26:
		var at := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(100.0, 260.0)
		var size := _rng.randf_range(14.0, 40.0)
		var hill := Paint.part(self, Paint.ball(size), Color.WHITE, Vector3(at.x, height - size * 0.1, at.y), Vector3.ZERO, Vector3(1.5, 0.16, 1.2))
		hill.material_override = ground_material
		hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Mountains behind the ledge, and lower blue ones across the valley.
func _add_peaks() -> void:
	var toward := deg_to_rad(_map.land["open"]["toward"])
	for i in 30:
		var angle := TAU * i / 30.0 + _rng.randf_range(-0.08, 0.08)
		var is_open := absf(angle_difference(angle, toward)) < deg_to_rad(_map.land["open"]["width"] * 0.5)
		var distance := _rng.randf_range(190.0, 260.0) if is_open else _rng.randf_range(95.0, 150.0)
		var height := _rng.randf_range(45.0, 75.0) if is_open else _rng.randf_range(48.0, 92.0)
		var at := Vector2.from_angle(angle) * distance
		_add_peak(Vector3(at.x, -28.0 if is_open else -8.0, at.y), height, height * _rng.randf_range(0.6, 0.85))


## A rough cone, white where the snow never melts.
func _add_peak(at: Vector3, height: float, radius: float) -> void:
	const SIDES := 11
	const RINGS := 7
	var rows: Array[PackedVector3Array] = []
	for ring in RINGS + 1:
		var share := float(ring) / RINGS
		var row := PackedVector3Array()
		for side in SIDES:
			var angle := TAU * (side + 0.5 * (ring % 2)) / SIDES
			var out := radius * pow(1.0 - share, 1.15) * _rng.randf_range(0.8, 1.2)
			row.append(Vector3(cos(angle) * out, height * share + (_rng.randf_range(-0.04, 0.04) * height if ring < RINGS else 0.0), sin(angle) * out))
		rows.append(row)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in RINGS:
		for side in SIDES:
			var next := (side + 1) % SIDES
			var low := rows[ring]
			var high := rows[ring + 1]
			if ring % 2 == 0:
				_add_facet(surface, low[side], high[side], low[next], height)
				_add_facet(surface, low[next], high[side], high[next], height)
			else:
				_add_facet(surface, low[side], high[side], high[next], height)
				_add_facet(surface, low[side], high[next], low[next], height)
	var peak := Paint.part(self, surface.commit(), Color.WHITE, at)
	peak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_facet(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, height: float) -> void:
	var normal := (c - a).cross(b - a).normalized()
	if normal.y < 0.0:
		normal = -normal
	var middle := (a + b + c) / 3.0
	var is_white := middle.y / height + _rng.randf_range(-0.09, 0.09) > 0.64
	var color := SNOW if is_white else ROCK.lerp(Color("7f8a80"), clampf(0.5 - middle.y / height, 0.0, 1.0)).darkened(_rng.randf() * 0.1)
	for corner: Vector3 in [a, b, c]:
		surface.set_color(color)
		surface.set_normal(normal)
		surface.add_vertex(corner)


func _add_wind_pump(spot: Vector2) -> void:
	var tower := StaticBody3D.new()
	tower.position = _map.on_ground(spot)
	tower.rotation.y = 0.5
	add_child(tower)
	const HEIGHT := 9.5
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var foot := Vector3(x * 1.3, 0.0, z * 1.3)
			var top := Vector3(x * 0.25, HEIGHT, z * 0.25)
			var leg := Paint.part(tower, Paint.tube(0.1, 0.07, HEIGHT, 7), Palette.TIN, (foot + top) / 2.0)
			leg.quaternion = Quaternion(Vector3.UP, (top - foot).normalized())
	for i in 4:
		var y := 1.6 + i * 2.0
		var half := lerpf(1.3, 0.25, y / HEIGHT)
		for side: float in [-1.0, 1.0]:
			Paint.part(tower, Paint.box(Vector3(half * 2.0, 0.09, 0.09)), Palette.TIN.darkened(0.1), Vector3(0.0, y, side * half))
			Paint.part(tower, Paint.box(Vector3(0.09, 0.09, half * 2.0)), Palette.TIN.darkened(0.1), Vector3(side * half, y, 0.0))
	Props.add_box(tower, Vector3(2.8, 6.0, 2.8), Vector3(0.0, 3.0, 0.0))
	_vanes = Node3D.new()
	_vanes.position = Vector3(0.0, HEIGHT + 0.2, 0.6)
	tower.add_child(_vanes)
	Paint.part(_vanes, Paint.ball(0.3), Palette.BRICK_RED)
	for i in 12:
		var angle := TAU * i / 12.0
		var blade := Paint.part(_vanes, Paint.box(Vector3(0.5, 1.5, 0.05)), Palette.CREAM if i % 2 else Palette.BRICK_RED.lightened(0.1),
			Vector3(-sin(angle), cos(angle), 0.0) * 1.25)
		blade.basis = Basis(Vector3.BACK, angle) * Basis(Vector3.UP, 0.35)
	var tail := PrismMesh.new()
	tail.size = Vector3(1.2, 1.5, 0.06)
	Paint.part(tower, Paint.box(Vector3(0.08, 0.08, 2.0)), Palette.TIN, Vector3(0.0, HEIGHT + 0.2, -0.7))
	Paint.part(tower, tail, Palette.BRICK_RED, Vector3(0.0, HEIGHT + 0.2, -2.0), Vector3(-90.0, 90.0, 0.0))


func _add_bales() -> void:
	for spot: Vector2 in [Vector2(25.0, -19.0), Vector2(27.4, -18.2), Vector2(-24.0, 19.0), Vector2(33.0, 9.0), Vector2(-9.0, 26.0)]:
		var bale := StaticBody3D.new()
		bale.position = _map.on_ground(spot)
		bale.rotation.y = _rng.randf() * TAU
		add_child(bale)
		Paint.part(bale, Paint.tube(0.95, 0.95, 1.5, 22), Color("d9b65f"), Vector3(0.0, 0.85, 0.0), Vector3(0.0, 0.0, 90.0))
		for ring in 4:
			Paint.part(bale, Paint.tube(0.8 - ring * 0.2, 0.8 - ring * 0.2, 1.53 + ring * 0.01, 20), Color("c69f4c") if ring % 2 else Color("e2c47a"), Vector3(0.0, 0.85, 0.0), Vector3(0.0, 0.0, 90.0))
		Props.add_box(bale, Vector3(1.5, 1.9, 1.7), Vector3(0.0, 0.9, 0.0))


func _add_lighthouse(at: Vector3) -> void:
	var light := Node3D.new()
	light.position = at
	add_child(light)
	for i in 6:
		var out := Vector2.from_angle(TAU * i / 6.0) * 5.0
		Paint.part(light, Paint.ball(_rng.randf_range(4.0, 7.0)), Color("b3a18c"), Vector3(out.x, -1.0, out.y), Vector3.ZERO, Vector3(1.2, 0.7, 1.0))
	for i in 5:
		var low := 3.0 - i * 0.28
		Paint.part(light, Paint.tube(low, low - 0.28, 4.0, 20), Palette.CREAM if i % 2 == 0 else Palette.BRICK_RED, Vector3(0.0, 4.5 + i * 4.0, 0.0))
	Paint.part(light, Paint.tube(2.4, 2.4, 0.5, 20), Palette.TIN.darkened(0.3), Vector3(0.0, 24.6, 0.0))
	Paint.part(light, Paint.tube(1.3, 1.3, 2.4, 14), Palette.BUTTER, Vector3(0.0, 26.0, 0.0)).material_override = Paint.toon(Palette.BUTTER, Palette.BUTTER, 0.6)
	Paint.part(light, Paint.tube(1.9, 0.1, 1.8, 16), Palette.BRICK_RED, Vector3(0.0, 28.1, 0.0))


## A sleepy green mountain across the water.
func _add_island(at: Vector3) -> void:
	for hump: Array in [[Vector3.ZERO, 46.0, 34.0], [Vector3(38.0, 0.0, 10.0), 34.0, 14.0], [Vector3(-36.0, 0.0, 6.0), 30.0, 11.0]]:
		var width: float = hump[1]
		var height: float = hump[2]
		Paint.part(self, Paint.lathe([
			Vector2(width, -2.0), Vector2(width * 0.62, height * 0.3), Vector2(width * 0.3, height * 0.75), Vector2(width * 0.14, height), Vector2(0.0, height * 0.94),
		], 18), Color("5f9a62"), at + hump[0])
	Paint.part(self, Paint.tube(60.0, 58.0, 1.4, 26), Color("e6d6a8"), at + Vector3(0.0, 0.2, 5.0))


func _add_canoe() -> void:
	var canoe := StaticBody3D.new()
	var spot := Vector2.from_angle(0.35)
	spot *= _map.reach_towards(0.35) - 3.5
	canoe.position = _map.on_ground(spot) + Vector3.UP * 0.15
	canoe.rotation = Vector3(0.0, 0.9, 0.12)
	add_child(canoe)
	const WOOD := Color("a8673f")
	for side: float in [-1.0, 1.0]:
		for i in 7:
			var along := (i - 3) / 3.5
			Paint.part(canoe, Paint.rounded(Vector3(0.12, 0.62, 0.78), 0.3), WOOD.lightened(0.08 * (i % 2)),
				Vector3(side * 0.62 * sqrt(1.0 - along * along * 0.9), 0.3 + along * along * 0.25, along * 2.3), Vector3(0.0, -side * along * 34.0, side * 10.0))
	Paint.part(canoe, Paint.rounded(Vector3(1.1, 0.14, 4.0), 0.5), WOOD.darkened(0.2), Vector3(0.0, 0.05, 0.0))
	for z: float in [-0.9, 0.9]:
		Paint.part(canoe, Paint.box(Vector3(1.1, 0.08, 0.3)), Palette.HONEY_OAK, Vector3(0.0, 0.45, z))
	Paint.part(canoe, Paint.tube(0.04, 0.04, 2.6, 7), Palette.HONEY_OAK, Vector3(0.1, 0.65, 0.2), Vector3(82.0, 8.0, 0.0))
	Props.add_box(canoe, Vector3(1.5, 1.4, 4.8), Vector3(0.0, 0.5, 0.0))
