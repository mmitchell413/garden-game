class_name GardenKit
extends RefCounted
## Each GLB contains one painted mesh. Keep the mesh and release the import
## wrapper so repeated fruit and boards can share geometry without extra nodes.

const CAN := preload("res://assets/models/watering_can.glb")
const GRIP := preload("res://assets/models/grip.glb")
const WAVE := preload("res://assets/models/wave.glb")
const SLEEVE := preload("res://assets/models/sleeve.glb")
const BOARD := preload("res://assets/models/oak_board.glb")
const POST := preload("res://assets/models/oak_post.glb")
const RADISH := preload("res://assets/models/radish.glb")
const TOMATO := preload("res://assets/models/tomato.glb")
const CALYX := preload("res://assets/models/calyx.glb")

# Order matches the finish selector in painted.gdshader.
enum Finish { WOOL, FELT, HAIR, SKIN, LEATHER, TIN, TOOL, WICKER, BARK, MASONRY, SLATE, JOINERY, GOURD }
const PAINTED := preload("res://shaders/painted.gdshader")
static var _finishes: Dictionary[String, ShaderMaterial] = {}
static var _meshes: Dictionary[PackedScene, Mesh] = {}


static func mesh(scene: PackedScene) -> Mesh:
	if not _meshes.has(scene):
		var root := scene.instantiate()
		var part := root as MeshInstance3D
		if not part:
			part = root.find_children("*", "MeshInstance3D", true, false).front()
		_meshes[scene] = part.mesh
		root.free()
	return _meshes[scene]


static func painted(finish: Finish, tint: Color) -> ShaderMaterial:
	var key := "%d/%s" % [finish, tint.to_html()]
	if not _finishes.has(key):
		var material := ShaderMaterial.new()
		material.shader = PAINTED
		material.set_shader_parameter("finish", finish)
		material.set_shader_parameter("tint", tint)
		_finishes[key] = material
	return _finishes[key]


static func part(parent: Node3D, scene: PackedScene, finish: Finish, tint: Color,
		at := Vector3.ZERO, turn := Vector3.ZERO, stretch := Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh(scene)
	instance.material_override = painted(finish, tint)
	instance.position = at
	instance.rotation_degrees = turn
	instance.scale = stretch
	parent.add_child(instance)
	return instance


static func dress_hand(hand: Node3D, coat: Color, waving := false) -> MeshInstance3D:
	part(hand, WAVE if waving else GRIP, Finish.LEATHER, Color.WHITE)
	var sleeve := part(hand, SLEEVE, Finish.WOOL, coat.lightened(0.1))
	if waving:
		sleeve.position.y = -0.04
		sleeve.rotation_degrees.x = 90
	else:
		sleeve.position = Vector3(0.026, -0.014, 0.034)
	Paint.shelter(hand)
	return sleeve
