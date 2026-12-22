class_name Ground
extends StaticBody3D
## The land itself: one mesh to look at and a matching shape to walk on.

const GROUND_SHADER := preload("res://shaders/ground.gdshader")
const WATER_SHADER := preload("res://shaders/water.gdshader")
const WALL_SEGMENTS := 40
const WALL_HEIGHT := 14.0


var _ground_material: ShaderMaterial


func build(map: MapData, field: Texture2D) -> void:
	var mesh := _make_mesh(map)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	_ground_material = _make_material(GROUND_SHADER, field)
	visual.material_override = _ground_material
	add_child(visual)

	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	add_child(shape)

	var water := MeshInstance3D.new()
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * (MapData.POND_RADIUS + 1.0) * 2.0
	water.mesh = disc
	water.position = Vector3(MapData.POND.x, MapData.WATER_LEVEL, MapData.POND.y)
	water.material_override = _make_material(WATER_SHADER, field)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

	_add_wall_ring(Vector2.ZERO, MapData.EDGE_RADIUS - 1.2, WALL_SEGMENTS)
	_add_wall_ring(MapData.POND, MapData.POND_RADIUS - 2.2, 16)


## Which path to paint on each square of the lawn, as a picture with one pixel for each.
func set_built(built: Texture2D) -> void:
	_ground_material.set_shader_parameter("built", built)


func _make_material(shader: Shader, field: Texture2D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("field", field)
	material.set_shader_parameter("ground_size", float(MapData.SIZE))
	return material


func _make_mesh(map: MapData) -> ArrayMesh:
	var width := MapData.SIZE + 1
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for z in width:
		for x in width:
			var point := Vector2(x - MapData.HALF, z - MapData.HALF)
			vertices.append(Vector3(point.x, map.heights[z * width + x], point.y))
			var slope_x := map.height_at(point.x - 1.0, point.y) - map.height_at(point.x + 1.0, point.y)
			var slope_z := map.height_at(point.x, point.y - 1.0) - map.height_at(point.x, point.y + 1.0)
			normals.append(Vector3(slope_x, 2.0, slope_z).normalized())
	for z in MapData.SIZE:
		for x in MapData.SIZE:
			var a := z * width + x
			var b := a + 1
			var c := a + width
			var d := c + 1
			indices.append_array([a, b, c, b, d, c])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Unseen walls: the hedge line, and the deep part of the pond.
func _add_wall_ring(center: Vector2, radius: float, segments: int) -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(TAU * radius / segments * 1.15, WALL_HEIGHT, 1.0)
	for i in segments:
		var angle := TAU * i / segments
		var wall := CollisionShape3D.new()
		wall.shape = box
		wall.position = Vector3(center.x + cos(angle) * radius, 0.0, center.y + sin(angle) * radius)
		wall.rotation.y = PI / 2.0 - angle
		add_child(wall)
