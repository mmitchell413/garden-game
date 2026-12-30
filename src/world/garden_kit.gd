class_name GardenKit
extends RefCounted
## Each GLB contains one painted mesh. Keep the mesh and release the import
## wrapper so repeated fruit and boards can share geometry without extra nodes.

const CAN := preload("res://assets/models/watering_can.glb")
const GRIP := preload("res://assets/models/grip.glb")
const WAVE := preload("res://assets/models/wave.glb")
const SLEEVE := preload("res://assets/models/sleeve.glb")
const FOREARM := preload("res://assets/models/clothes/forearm.glb")
const FOREARM_CUFF := preload("res://assets/models/clothes/forearm_cuff.glb")
const BOARD := preload("res://assets/models/oak_board.glb")
const POST := preload("res://assets/models/oak_post.glb")
const RADISH := preload("res://assets/models/radish.glb")
const TOMATO := preload("res://assets/models/tomato.glb")
const CALYX := preload("res://assets/models/calyx.glb")

# Order matches the finish selector in painted.gdshader.
enum Finish { WOOL, FELT, HAIR, SKIN, LEATHER, TIN, TOOL, WICKER, BARK, MASONRY, SLATE, JOINERY, GOURD, WILDLIFE, BOTANICAL, PICKET, CLAY, COTTON, GLOSSY }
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


static func painted(finish: Finish, tint: Color, trim := Color.WHITE) -> ShaderMaterial:
	# Light skin goes past white, which to_html() would cut off.
	var key := "%d/%s/%s" % [finish, tint, trim.to_html()]
	if not _finishes.has(key):
		var material := ShaderMaterial.new()
		material.shader = PAINTED
		material.set_shader_parameter("finish", finish)
		material.set_shader_parameter("tint", tint)
		material.set_shader_parameter("trim", trim)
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


static func dress_wave(hand: Node3D, look: Dictionary) -> void:
	part(hand, WAVE, Finish.LEATHER, Color.WHITE)
	var arm := forearm(hand, look)
	arm.position = Vector3(0, -0.04, 0)
	arm.rotation_degrees = Vector3(90, 0, 0)
	Paint.shelter(hand)


## The arm a player sees in first person: the sleeve of the top, or skin above the cuff of the glove.
static func forearm(parent: Node3D, look: Dictionary) -> MeshInstance3D:
	if not "arms" in Garment.worn(look, "top").bares:
		var top := Garment.worn(look, "top")
		if top.sleeve != "":
			return part(parent, SLEEVE, Finish.COTTON, Color(top.sleeve))
		return part(parent, SLEEVE, Finish[String(top.parts[0]["finish"]).to_upper()], Garment.color_of(look, "top").lightened(0.1))
	var arm := part(parent, FOREARM, Finish.SKIN, GnomeProfile.skin_tint(look))
	part(arm, FOREARM_CUFF, Finish.LEATHER, Color.WHITE, Vector3(0, 0, -0.012))
	return arm
