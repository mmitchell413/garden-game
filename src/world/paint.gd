class_name Paint
extends RefCounted
## Makes cartoon materials and simple placeholder shapes in one line each.

const TOON_SHADER := preload("res://shaders/toon.gdshader")

static var _materials: Dictionary[String, ShaderMaterial] = {}


static func toon(color: Color, glow := Color.BLACK, glow_strength := 0.0) -> ShaderMaterial:
	var key := "%s/%s/%s" % [color.to_html(), glow.to_html(), glow_strength]
	if not _materials.has(key):
		var material := ShaderMaterial.new()
		material.shader = TOON_SHADER
		material.set_shader_parameter("color", color)
		material.set_shader_parameter("glow", glow)
		material.set_shader_parameter("glow_strength", glow_strength)
		_materials[key] = material
	return _materials[key]


## Keeps snow and rain off something that moves around, such as a gnome.
static func shelter(root: Node3D) -> void:
	for part: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		part.set_instance_shader_parameter("sheltered", 1.0)


static func part(parent: Node3D, mesh: Mesh, color: Color, at := Vector3.ZERO,
		turn := Vector3.ZERO, stretch := Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = toon(color)
	instance.position = at
	instance.rotation_degrees = turn
	instance.scale = stretch
	parent.add_child(instance)
	return instance


static func ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	return mesh


## A tapered cylinder. A top of zero makes a cone.
static func tube(bottom: float, top: float, height: float, sides := 20) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


## A box with generously rounded corners, for stones, planks and shingles that look handmade.
## Lower softness is squarer and 1 is an oval.
static func rounded(size: Vector3, softness := 0.4, detail := 12) -> ArrayMesh:
	var ball_mesh := ball(1.0)
	ball_mesh.radial_segments = detail
	ball_mesh.rings = detail / 2
	var arrays := ball_mesh.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in vertices.size():
		var direction := vertices[i].rotated(Vector3.UP, TAU / detail / 2.0)
		vertices[i] = _soften(direction, softness) * size / 2.0
		normals[i] = (_soften(direction, 2.0 - softness) / size).normalized()
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _soften(direction: Vector3, power: float) -> Vector3:
	return direction.sign() * Vector3(
		pow(absf(direction.x), power), pow(absf(direction.y), power), pow(absf(direction.z), power))


## A smooth shape made by spinning a profile. Each point is (radius, height), bottom first.
static func lathe(profile: PackedVector2Array, sides := 28) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(0)
	for i in profile.size() - 1:
		for side in sides:
			var a := _spin(profile[i], side, sides)
			var b := _spin(profile[i], side + 1, sides)
			var c := _spin(profile[i + 1], side, sides)
			var d := _spin(profile[i + 1], side + 1, sides)
			for corner: Vector3 in [a, b, c, b, d, c]:
				surface.add_vertex(corner)
	surface.generate_normals()
	return surface.commit()


static func _spin(point: Vector2, side: int, sides: int) -> Vector3:
	# Wrapping keeps the seam's corners identical so it shades smoothly.
	var angle := TAU * (side % sides) / sides
	return Vector3(cos(angle) * point.x, point.y, sin(angle) * point.x)


## Which way the grain of a marked board runs, by the marks of tools/models/garden_kit.py.
const GRAIN := {2: Vector3.BACK, 22: Vector3.RIGHT, 23: Vector3.UP}


## The marks that choose a painted texture. Boards that were turned get the mark of their new way.
static func _turned_marks(arrays: Array, turn: Basis) -> PackedVector2Array:
	var marks := PackedVector2Array()
	if arrays[Mesh.ARRAY_TEX_UV]:
		marks = arrays[Mesh.ARRAY_TEX_UV]
	else:
		marks.resize(arrays[Mesh.ARRAY_VERTEX].size())
	var now := {}
	for mark: int in GRAIN:
		var way: int = (turn * GRAIN[mark]).abs().max_axis_index()
		now[mark] = [22, 23, 2][way]
	for i in marks.size():
		var mark := roundi(marks[i].x)
		if now.has(mark) and now[mark] != mark and absf(marks[i].x - mark) < 0.01:
			marks[i].x = now[mark]
	return marks


## Joins everything drawn under a node into one mesh with a surface for each color, so a
## model made of many parts is quick to draw.
static func fused(root: Node3D) -> ArrayMesh:
	var surfaces: Dictionary[Material, SurfaceTool] = {}
	for part_node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var place := part_node.transform
		var parent := part_node.get_parent() as Node3D
		while parent != root:
			place = parent.transform * place
			parent = parent.get_parent() as Node3D
		var material := part_node.material_override
		if not surfaces.has(material):
			surfaces[material] = SurfaceTool.new()
			surfaces[material].begin(Mesh.PRIMITIVE_TRIANGLES)
		# Keep the painted grain and pegs when batching the bed kit.
		var arrays := part_node.mesh.surface_get_arrays(0)
		var plain := []
		plain.resize(Mesh.ARRAY_MAX)
		plain[Mesh.ARRAY_TEX_UV] = _turned_marks(arrays, place.basis)
		for channel: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX]:
			plain[channel] = arrays[channel]
		var source := ArrayMesh.new()
		source.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, plain)
		surfaces[material].append_from(source, 0, place)
	var mesh := ArrayMesh.new()
	for material in surfaces:
		surfaces[material].commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	return mesh
