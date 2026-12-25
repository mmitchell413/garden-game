class_name Backdrop
extends Node3D
## What lies beyond the edge of a garden: the sea, mountains or a wide plain, and one
## landmark that tells you where you are.

const SEA_SHADER := preload("res://shaders/sea.gdshader")
const FAR_SIZE := 1200.0
const HILL_SHADER := preload("res://shaders/hills.gdshader")
const PEAK_SHADER := preload("res://shaders/peaks.gdshader")
const ORCHARD := preload("res://assets/models/backdrop/orchard.glb")
const HOLLOW := preload("res://assets/models/backdrop/hollow.glb")
const PRAIRIE := preload("res://assets/models/backdrop/prairie.glb")
const ISLAND := preload("res://assets/models/backdrop/island.glb")
const LIGHTHOUSE := preload("res://assets/models/backdrop/lighthouse.glb")
const HAY := preload("res://assets/models/backdrop/hay.glb")
const PUMP := preload("res://assets/models/backdrop/pump.glb")
const ROTOR := preload("res://assets/models/backdrop/rotor.glb")

var sea_material: ShaderMaterial
## Rises and falls with the tide in the gardens that have one.
var sea_view: MeshInstance3D
var _hills := ShaderMaterial.new()
var _summit := ShaderMaterial.new()

var _map: MapData
var _rng := RandomNumberGenerator.new()
## Turns with the wind.
var _vanes: Array[Node3D] = []


func build(map: MapData, ground_material: Material) -> void:
	_map = map
	_rng.seed = 58
	if map.land.has("sea"):
		_add_sea()
	if map.land.get("horizon", false):
		_add_plain(-0.6, ground_material)
	if map.land.get("peaks", false):
		_add_plain(-26.5, ground_material)
		_add_peaks()
	match map.land["home"]:
		"stone":
			_distant(HOLLOW, Vector3.ZERO)
		"farmhouse":
			_distant(PRAIRIE, Vector3.ZERO)
			add_wind_pump(map.cottage + Vector2(-9.5, 3.5))
			_add_bales()
		"villa":
			_add_lighthouse(Vector3(92.0, map.sea, -34.0))
		"hut":
			_distant(ISLAND, Vector3(-95.0, map.sea, -120.0))
			_add_canoe()


func _distant(scene: PackedScene, at: Vector3) -> void:
	var view := GardenKit.part(self, scene, GardenKit.Finish.MASONRY, Color.WHITE, at)
	if scene in [HOLLOW, PRAIRIE, ISLAND]:
		_hills.shader = HILL_SHADER
		view.material_override = _hills
		# The far hills begin where the corners of the land end.
		if scene != ISLAND:
			var wider := float(_map.size) / MapData.USUAL_SIZE
			view.scale = Vector3(wider, 1.0, wider)
		if scene != ISLAND and not _map.orchard.is_empty():
			var grove := Props.draw_many(self, GardenKit.mesh(ORCHARD), Color.WHITE, _map.orchard, _map.orchard_tints)
			grove.material_override = _hills
			grove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if scene in [ISLAND, LIGHTHOUSE]:
		sea_material.set_shader_parameter("landmark", Vector2(at.x, at.z))
		sea_material.set_shader_parameter("is_island", scene == ISLAND)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func turn_vanes(breeze: float, delta: float) -> void:
	for vanes in _vanes:
		vanes.rotate_z(delta * (0.4 + breeze * 3.0))


func _add_sea() -> void:
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * FAR_SIZE
	sea.mesh = plane
	sea.position.y = _map.sea
	# Use the terrain vertices so the foam meets the same triangle as the beach.
	var width := _map.size + 1
	var heights := Image.create_from_data(width, width, false, Image.FORMAT_RF, _map.heights.to_byte_array())
	sea_material = ShaderMaterial.new()
	sea_material.shader = SEA_SHADER
	sea_material.set_shader_parameter("heights", ImageTexture.create_from_image(heights))
	if _map.land["home"] == "hut":
		sea_material.set_shader_parameter("clearness", 0.42)
	sea.material_override = sea_material
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	sea_view = sea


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


## Mountains behind the ledge, and lower blue ones across the valley.
func _add_peaks() -> void:
	_summit.shader = PEAK_SHADER
	var toward := deg_to_rad(_map.land["open"]["toward"])
	for i in 30:
		var angle := TAU * i / 30.0 + _rng.randf_range(-0.08, 0.08)
		var is_open := absf(angle_difference(angle, toward)) < deg_to_rad(_map.land["open"]["width"] * 0.5)
		var distance := _rng.randf_range(190.0, 260.0) if is_open else _rng.randf_range(132.0, 176.0)
		var height := _rng.randf_range(45.0, 75.0) if is_open else _rng.randf_range(43.0, 68.0)
		var at := Vector2.from_angle(angle) * distance
		_add_peak(Vector3(at.x, -28.0 if is_open else -8.0, at.y), height, minf(height * _rng.randf_range(0.68, 0.91), (distance - _map.half) / 1.35))


## Continuous ridges carry the same crest down through the foothills.
func _add_peak(at: Vector3, height: float, radius: float) -> void:
	const SIDES := 36
	const RINGS := 16
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var phase := at.x * 0.73 + at.z
	for ring in RINGS + 1:
		var share := float(ring) / RINGS
		for side in SIDES:
			var angle := TAU * side / SIDES
			var contour := 0.15 * sin(angle * 4.0 + phase + share) + 0.08 * cos(angle * 9.0 - phase + 2.0 * share)
			var shoulder := sin(share * 8.0 + phase) * sin(PI * share) * 0.13
			var width := radius * pow(1.0 - share, 0.71 + 0.16 * cos(phase)) * (1.0 + contour + shoulder)
			var drift := sin(share * 3.8 + phase) * radius * 0.14
			surface.set_uv(Vector2(contour, share))
			surface.add_vertex(Vector3(cos(angle) * width + drift, height * share, sin(angle) * width + share * radius * 0.19 * cos(phase)))
			if ring > 0:
				var a := (ring - 1) * SIDES + side
				var b := (ring - 1) * SIDES + (side + 1) % SIDES
				for index: int in [a, b, a + SIDES]:
					surface.add_index(index)
				if ring != RINGS:
					for index: int in [b, b + SIDES, a + SIDES]:
						surface.add_index(index)
	surface.generate_normals()
	var peak := MeshInstance3D.new()
	peak.mesh = surface.commit()
	peak.position = at
	peak.material_override = _summit
	peak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(peak)


func add_wind_pump(spot: Vector2) -> void:
	var tower := StaticBody3D.new()
	tower.position = _map.on_ground(spot)
	tower.rotation.y = 0.5
	add_child(tower)
	GardenKit.part(tower, PUMP, GardenKit.Finish.TIN, Color.WHITE)
	Props.add_box(tower, Vector3(2.8, 6.0, 2.8), Vector3(0.0, 3.0, 0.0))
	_vanes.append(GardenKit.part(tower, ROTOR, GardenKit.Finish.TIN, Color.WHITE, Vector3(0.0, 9.7, 0.6)))


func _add_bales() -> void:
	for spot: Vector2 in [Vector2(25.0, -19.0), Vector2(27.4, -18.2), Vector2(-24.0, 19.0), Vector2(33.0, 9.0), Vector2(-9.0, 26.0)]:
		var bale := StaticBody3D.new()
		bale.position = _map.on_ground(spot)
		bale.rotation.y = _rng.randf() * TAU
		add_child(bale)
		GardenKit.part(bale, HAY, GardenKit.Finish.WICKER, Color.WHITE, Vector3(0, 0.85, 0))
		Props.add_box(bale, Vector3(1.5, 1.9, 1.7), Vector3(0.0, 0.9, 0.0))


func _add_lighthouse(at: Vector3) -> void:
	_distant(LIGHTHOUSE, at)
	var glass := Paint.part(self, Paint.tube(1.3, 1.3, 2.4, 16), Palette.BUTTER, at + Vector3.UP * 25.77)
	glass.material_override = Paint.toon(Palette.BUTTER, Palette.BUTTER, 0.6)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_canoe() -> void:
	var canoe := StaticBody3D.new()
	var spot := _map.canoe_spot()
	canoe.position = _map.on_ground(spot) + Vector3.UP * 0.15
	canoe.rotation = Vector3(0.0, MapData.CANOE_TURN, 0.12)
	add_child(canoe)
	const HULL := preload("res://assets/models/landmarks/canoe.glb")
	# Rest the keel on the slope without changing the collision anchor.
	var along := Vector2.DOWN.rotated(-MapData.CANOE_TURN)
	var rise := _map.on_ground(spot + along).y - _map.on_ground(spot - along).y
	var boat := GardenKit.part(canoe, HULL, GardenKit.Finish.JOINERY, Color.WHITE)
	boat.position.y = -0.12
	boat.rotation.x = -atan(rise * 0.5)
	Props.add_box(canoe, Vector3(1.5, 1.4, 4.8), Vector3(0.0, 0.5, 0.0))
