class_name Home
extends StaticBody3D
## The house where gnomes sleep. Every garden has its own kind, all of them about the same
## size, with the front door facing +Z.

const FIELDSTONE := preload("res://assets/models/cottage/fieldstone.glb")
const SLATE := preload("res://assets/models/cottage/slate.glb")
const MOSS := preload("res://assets/models/cottage/moss.glb")
const ORGANIC_ROOF := preload("res://shaders/organic_roof.gdshader")
const MOSS_SHADER := preload("res://shaders/roof_moss.gdshader")
const DOOR := preload("res://assets/models/cottage/door.glb")
const PORTHOLE := preload("res://assets/models/cottage/porthole.glb")
const WINDOW := preload("res://assets/models/cottage/window.glb")
const PANE := preload("res://assets/models/cottage/pane.glb")
static var _pot_finish: ShaderMaterial
const POT := preload("res://assets/models/cottage/pot.glb")

const RESIDENCES := {"bramble": "farmhouse", "pip": "stump", "burdock": "chalet", "wren": "hut"}
# Depth and sill height of the regional door meshes, from tools/models/homes.py.
const THRESHOLDS := {
	"farmhouse": Vector2(2.51, 0), "chalet": Vector2(2.57, 0), "villa": Vector2(2.5, 0),
	"stump": Vector2(2.72, 0.038), "hut": Vector2(2.31, 0.248),
}

const REGIONAL := {
	"farmhouse": {
		"body": preload("res://assets/models/homes/farmhouse/body.glb"),
		"roof": preload("res://assets/models/homes/farmhouse/roof.glb"),
		"detail": preload("res://assets/models/homes/farmhouse/detail.glb"),
		"door": preload("res://assets/models/homes/farmhouse/door.glb"),
		"glass": preload("res://assets/models/homes/farmhouse/glass.glb"),
	},
	"stump": {
		"body": preload("res://assets/models/homes/stump/body.glb"),
		"roof": preload("res://assets/models/homes/stump/roof.glb"),
		"detail": preload("res://assets/models/homes/stump/detail.glb"),
		"door": preload("res://assets/models/homes/stump/door.glb"),
		"glass": preload("res://assets/models/homes/stump/glass.glb"),
	},
	"villa": {
		"body": preload("res://assets/models/homes/villa/body.glb"),
		"roof": preload("res://assets/models/homes/villa/roof.glb"),
		"detail": preload("res://assets/models/homes/villa/detail.glb"),
		"door": preload("res://assets/models/homes/villa/door.glb"),
		"glass": preload("res://assets/models/homes/villa/glass.glb"),
	},
	"chalet": {
		"body": preload("res://assets/models/homes/chalet/body.glb"),
		"roof": preload("res://assets/models/homes/chalet/roof.glb"),
		"detail": preload("res://assets/models/homes/chalet/detail.glb"),
		"door": preload("res://assets/models/homes/chalet/door.glb"),
		"glass": preload("res://assets/models/homes/chalet/glass.glb"),
	},
	"hut": {
		"body": preload("res://assets/models/homes/hut/body.glb"),
		"roof": preload("res://assets/models/homes/hut/roof.glb"),
		"detail": preload("res://assets/models/homes/hut/detail.glb"),
		"door": preload("res://assets/models/homes/hut/door.glb"),
		"glass": preload("res://assets/models/homes/hut/glass.glb"),
	},
}

const COTTAGE_HALF := Vector3(3.6, 2.7, 2.5)

## The material of windows and lamps, which shine at night.
var _glass: Material


func build(style: String, glass: Material) -> void:
	_glass = glass
	if not REGIONAL.has(style):
		_build_stone()
		return

	# All five meshes share the house origin. One glass mesh carries the light
	# from the garden clock to every pane, including the one in the door.
	var parts: Dictionary = REGIONAL[style]
	var finish := GardenKit.Finish.MASONRY
	if style == "stump":
		finish = GardenKit.Finish.BARK
	elif style == "hut":
		finish = GardenKit.Finish.JOINERY
	GardenKit.part(self, parts.body, finish, Color.WHITE)
	if style in ["stump", "hut"]:
		_painted_layer(parts.roof, ORGANIC_ROOF)
	else:
		GardenKit.part(self, parts.roof, GardenKit.Finish.SLATE, Color.WHITE)
	GardenKit.part(self, parts.detail, GardenKit.Finish.JOINERY, Color.WHITE)
	GardenKit.part(self, parts.door, GardenKit.Finish.JOINERY, Color.WHITE)
	Props.glow(self, _glass, GardenKit.mesh(parts.glass), Vector3.ZERO)
	match style:
		"farmhouse":
			_add_smoke(Vector3(2.2, 6.9, -0.7))
			Props.add_box(self, Vector3(7.3, 9.0, 5.1), Vector3.UP * 4.0)
		"stump":
			_add_smoke(Vector3(1.8, 8.0, -1.4))
			_add_round_body(2.75)
		"villa":
			Props.add_box(self, Vector3(7.7, 9.0, 5.4), Vector3(-0.1, 4.0, -0.1))
		"chalet":
			_add_smoke(Vector3(-2.0, 8.0, -0.8))
			Props.add_box(self, Vector3(7.8, 9.0, 5.4), Vector3(0.1, 4.0, 0.0))
		"hut":
			Props.add_box(self, Vector3(6.6, 9.0, 4.9), Vector3.UP * 4.0)
	if style != "stump":
		for side: float in [-1.0, 1.0]:
			var at := Vector3(side * 1.39, 0.0, 3.14)
			if style == "farmhouse":
				at = Vector3(side * 1.48, 0.0, 3.4)
			add_pot(self, at)


static func add_pot(parent: Node3D, at: Vector3) -> MeshInstance3D:
	if not _pot_finish:
		_pot_finish = ShaderMaterial.new()
		_pot_finish.shader = preload("res://shaders/flowerpot.gdshader")
	var pot := MeshInstance3D.new()
	pot.mesh = GardenKit.mesh(POT)
	pot.material_override = _pot_finish
	pot.position = at
	parent.add_child(pot)
	return pot


func _painted_layer(scene: PackedScene, shader: Shader) -> void:
	var layer := MeshInstance3D.new()
	var material := ShaderMaterial.new()
	material.shader = shader
	layer.mesh = GardenKit.mesh(scene)
	layer.material_override = material
	add_child(layer)


func _build_stone() -> void:
	GardenKit.part(self, FIELDSTONE, GardenKit.Finish.MASONRY, Color.WHITE)
	GardenKit.part(self, SLATE, GardenKit.Finish.SLATE, Color.WHITE)
	_painted_layer(MOSS, MOSS_SHADER)
	var door := GardenKit.part(self, DOOR, GardenKit.Finish.JOINERY, Color.WHITE,
		Vector3(0.0, 0.0, COTTAGE_HALF.z))
	Props.glow(door, _glass, GardenKit.mesh(PORTHOLE), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		_cottage_window(Vector3(side * 2.25, 1.5, COTTAGE_HALF.z), 0.0)
		_cottage_window(Vector3(side * COTTAGE_HALF.x, 1.5, 0.2), side * 90.0)
		add_pot(self, Vector3(side * 1.19, 0.0, COTTAGE_HALF.z + 0.65))
	_cottage_window(Vector3(0.5, 1.5, -COTTAGE_HALF.z), 180.0)
	_add_smoke(Vector3(-2.3, 7.0, -0.7))
	Props.add_box(self, Vector3(COTTAGE_HALF.x * 2.0 + 0.1, 9.0, COTTAGE_HALF.z * 2.0 + 0.1), Vector3(0.0, 4.0, 0.0))


func _cottage_window(at: Vector3, yaw: float) -> void:
	var frame := GardenKit.part(self, WINDOW, GardenKit.Finish.JOINERY, Color.WHITE,
		at, Vector3(0.0, yaw, 0.0))
	Props.glow(frame, _glass, GardenKit.mesh(PANE), Vector3.ZERO)


func _add_smoke(at: Vector3) -> void:
	var smoke := CPUParticles3D.new()
	smoke.position = at
	smoke.amount = 28
	smoke.lifetime = 6.0
	smoke.preprocess = 6.0
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * 1.32
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/chimney.gdshader")
	puff.material = paint
	smoke.mesh = puff
	# Pass particle age to the shader in the alpha channel.
	smoke.color_ramp = Gradient.new()
	smoke.color_ramp.colors = PackedColorArray([Color.WHITE, Color.TRANSPARENT])
	smoke.direction = Vector3(0.25, 1.0, 0.1)
	smoke.spread = 8.0
	smoke.gravity = Vector3(0.05, 0.03, 0.0)
	smoke.initial_velocity_min = 0.5
	smoke.initial_velocity_max = 0.8
	var growth := Curve.new()
	growth.add_point(Vector2(0.0, 0.3))
	growth.add_point(Vector2(0.4, 1.0))
	growth.add_point(Vector2(1.0, 1.8))
	smoke.scale_amount_curve = growth
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke)


func _add_round_body(radius: float) -> void:
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = 9.0
	shape.shape = cylinder
	shape.position.y = 4.0
	add_child(shape)
