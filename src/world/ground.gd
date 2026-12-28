class_name Ground
extends StaticBody3D
## The land itself: one mesh to look at and a matching shape to walk on.

const GROUND_SHADER := preload("res://shaders/ground.gdshader")
const LOOSE_CONTACTS := preload("res://assets/models/landscape/contacts.png")
const WATER_SHADER := preload("res://shaders/water.gdshader")
const WALL_SEGMENTS := 40
const WALL_HEIGHT := 60.0
const WALL_CENTER := -4.0


var ground_material: ShaderMaterial
var pond_material: ShaderMaterial
## Streams and lakes in the grounds beyond the old edge.
var stream_materials: Array[ShaderMaterial] = []
var brook_material: ShaderMaterial


func build(map: MapData, field: Texture2D) -> void:
	var mesh := _make_mesh(map)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	# The rolling hills cast long evening shadows. Offset only the caster below
	# the turf to keep the flat lawn from shadowing itself at grazing angles.
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hills := MeshInstance3D.new()
	hills.mesh = mesh
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	hills.position.y = -0.12
	ground_material = _make_material(GROUND_SHADER, field, map)
	var contacts := _contacts(map)
	ground_material.set_shader_parameter("contacts", contacts)
	# The active garden owns the texture for as long as the terrain is visible.
	RenderingServer.global_shader_parameter_set("crown_map", contacts.get_rid())
	add_child(preload("res://src/world/orchard_floor.gd").new().build(map))
	ground_material.set_shader_parameter("pastures", map.land["home"] in ["stone", "farmhouse"])
	ground_material.set_shader_parameter("pasture_start", map.edge + 2.0)
	var barrow: Array = map.land.barrow
	var along := Vector2.RIGHT.rotated(-float(barrow[2]))
	ground_material.set_shader_parameter("barrow", Vector4(barrow[0], barrow[1], along.x, along.y))
	ground_material.set_shader_parameter("loose_contacts", LOOSE_CONTACTS)
	ground_material.set_shader_parameter("sea_level", maxf(map.sea, -1000.0))
	ground_material.set_shader_parameter("coral_sand", 1.0 if map.land["home"] == "hut" else 0.0)
	if map.land.get("grounds", {}).has("pools"):
		var pools: Dictionary = map.land["grounds"]["pools"]
		var toward := Vector2.from_angle(deg_to_rad((pools["from"] + pools["to"]) / 2.0))
		ground_material.set_shader_parameter("rock_shelf", Vector4(toward.x, toward.y, cos(deg_to_rad((pools["to"] - pools["from"]) / 2.0)), 49.0))
	if map.land.get("grounds", {}).has("scree"):
		var scree: Dictionary = map.land["grounds"]["scree"]
		var uphill := Vector2.from_angle(deg_to_rad((scree["from"] + scree["to"]) / 2.0))
		ground_material.set_shader_parameter("loose_slope", Vector4(uphill.x, uphill.y, cos(deg_to_rad((scree["to"] - scree["from"]) / 2.0)), MapData.EDGE_RADIUS))
	ground_material.set_shader_parameter("rockiness", 1.0 if map.land.get("rock", false) else 0.0)
	if map.land.has("path"):
		ground_material.set_shader_parameter("path_color", Color(map.land["path"]))
	visual.material_override = ground_material
	add_child(visual)
	add_child(hills)

	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	add_child(shape)

	var water := MeshInstance3D.new()
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * (map.pond_radius + 1.0) * 2.0
	water.mesh = disc
	water.position = Vector3(map.pond.x, MapData.WATER_LEVEL, map.pond.y)
	pond_material = _make_material(WATER_SHADER, field, map)
	pond_material.set_shader_parameter("radius", map.pond_radius)
	water.material_override = pond_material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	if map.has_brook:
		_add_brook(map, field)
	for stream in map.streams:
		_add_stream(map, stream, field)

	_add_wall_ring(Vector2.ZERO, WALL_SEGMENTS * map.size / MapData.USUAL_SIZE, func(angle: float) -> float: return map.reach_towards(angle) - 1.2)
	# Puddle swims there.
	_add_wall_ring(map.pond, 16, func(_angle: float) -> float: return map.pond_radius - 2.2).add_to_group(&"pond_deep")


# The ribbon follows the channel, including the bends of the forest stream.
# Store downstream distance in UV so brush strokes follow the current.
func _add_brook(map: MapData, field: Texture2D) -> void:
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 61:
		var z := 11.25 + i * 0.25
		var along := clampf(z, 13.4, 22.0)
		for side: float in [-1.0, 1.0]:
			var x := side * (map.stream_width(along) + 0.78)
			var at := Vector2(map.stream_center(along) + x, z) * map.cottage.sign()
			strip.set_uv(Vector2(x, z))
			strip.set_normal(Vector3.UP)
			strip.add_vertex(Vector3(at.x, -0.115, at.y))
	var surface := MeshInstance3D.new()
	var ribbon := strip.commit()
	if map.approach_kind == "sluice":
		# Parabolic spill, narrowing as the water accelerates. The secondary
		# UV distinguishes the falling sheet from the receiving surface.
		var spill := SurfaceTool.new()
		spill.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 13:
			var t := i / 12.0
			for side: float in [-1.0, 1.0]:
				var x := side * (0.46 - 0.13 * t)
				var at := Vector2(6.0 + x, 22.02 - 1.48 * t) * map.cottage.sign()
				var fall := maxf(t - 0.69, 0.0) / 0.31
				spill.set_uv(Vector2(x, 22.0 - t * 2.04))
				spill.set_uv2(Vector2(1, fall))
				spill.set_normal(Vector3(0, 1, -map.cottage.sign().y * fall * 4.0).normalized())
				spill.add_vertex(Vector3(at.x, 0.751 - 0.93 * fall * fall, at.y))
		spill.commit(ribbon)
	surface.mesh = ribbon
	var finish := _make_material(preload("res://shaders/brook.gdshader"), field, map)
	if map.approach_kind == "lagoon":
		finish.set_shader_parameter("pool", Color("269b9f"))
	elif map.approach_kind == "mill":
		finish.set_shader_parameter("impact", 19.8)
	elif map.approach_kind == "sluice":
		finish.set_shader_parameter("impact", 20.54)
	brook_material = finish
	surface.material_override = finish
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)


## Water in the grounds beyond the old edge: a ribbon along a stream, or a disc for a lake.
func _add_stream(map: MapData, stream: MapData.Stream, field: Texture2D) -> void:
	var sheet := SurfaceTool.new()
	var wide := stream.width + 1.0
	if stream.line.size() == 1:
		sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 48:
			for corner: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * i / 48.0) * wide, Vector2.from_angle(TAU * (i + 1) / 48.0) * wide]:
				sheet.set_uv(corner * 0.35)
				sheet.set_normal(Vector3.UP)
				sheet.add_vertex(Vector3(stream.line[0].x + corner.x, stream.level, stream.line[0].y + corner.y))
	else:
		sheet.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var curve := Curve2D.new()
		for point in stream.line:
			curve.add_point(point)
		var steps := ceili(curve.get_baked_length() / 0.8)
		for i in steps + 1:
			var away := curve.get_baked_length() * i / steps
			# Wide steps before and after soften the corners of the line.
			var side := curve.sample_baked(maxf(away - 1.6, 0.0)).direction_to(curve.sample_baked(minf(away + 1.6, curve.get_baked_length()))).orthogonal()
			for across: float in [-1.0, 1.0]:
				var at := curve.sample_baked(away) + side * across * wide
				sheet.set_uv(Vector2(across * wide, away))
				sheet.set_normal(Vector3.UP)
				sheet.add_vertex(Vector3(at.x, stream.level, at.y))
	var water := MeshInstance3D.new()
	water.mesh = sheet.commit()
	var finish := _make_material(preload("res://shaders/brook.gdshader"), field, map)
	water.material_override = finish
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	stream_materials.append(finish)


## Which path to paint on each square of the lawn, as a picture with one pixel for each.
func set_built(built: Texture2D) -> void:
	ground_material.set_shader_parameter("built", built)


# Bake soft footprints once for stationary props, including in light detail mode.
func _contacts(map: MapData) -> ImageTexture:
	const SCALE := 12
	var marks := Image.create_empty(map.size * SCALE, map.size * SCALE, false, Image.FORMAT_RG8)
	var spots := [[map.cottage, 5.2], [map.tunnel, 2.0]]
	if map.has_brook:
		spots.append([MapData.CROSSING * map.cottage.sign(), 2.18])
	elif map.approach_kind == "well":
		spots.append([MapData.WELL * map.cottage.sign(), 1.76])
	for home: Vector2 in map.homes.values():
		spots.append([home, 3.7])
	if map.land.has("landmark"):
		var origin := MapData.point_of(map.land.landmark)
		match map.land.home:
			"farmhouse":
				spots.append([origin, 2.37])
			"stump":
				# Keep the middle of the walk-through log clear.
				var axis := Vector2.RIGHT.rotated(-float(map.land.landmark[2]))
				for side: float in [-1.0, 1.0]:
					for i in range(-2, 3):
						spots.append([origin + axis * 1.15 * side + axis.orthogonal() * i, 0.94])
			"villa", "chalet":
				spots.append([origin, 1.48])
			"hut":
				var boat := map.canoe_spot()
				var keel := Vector2.DOWN.rotated(-MapData.CANOE_TURN)
				for i in range(-4, 5):
					spots.append([boat + keel * (i * 0.46), 0.88 - 0.093 * absf(i)])
	for key in ["barrow", "barrel", "sign"]:
		spots.append([MapData.point_of(map.land[key]), 1.25])
	for key in ["boulders", "trees", "lanterns"]:
		for item: Array in map.land[key]:
			if key == "trees" and map.home_distance(MapData.point_of(item)) < 4.8:
				continue
			var radius := 0.65 if key == "lanterns" else float(item[2]) * (0.33 if key == "trees" else 1.26)
			spots.append([MapData.point_of(item), radius])
			if key == "trees":
				# Green stores the wider crown footprint for grass and ground.
				spots.append([MapData.point_of(item), float(item[2]) * 0.78, true])
	for pose in map.orchard:
		var foot := Vector2(pose.origin.x, pose.origin.z)
		var radius := pose.basis.x.length()
		spots.append([foot, 0.61 * radius])
		spots.append([foot, 1.51 * radius, true])
	for spot: Array in spots:
		var center: Vector2 = (spot[0] + Vector2.ONE * map.half) * SCALE
		var radius: float = spot[1] * SCALE
		for y in range(maxi(0, floori(center.y - radius)), mini(marks.get_height(), ceili(center.y + radius))):
			for x in range(maxi(0, floori(center.x - radius)), mini(marks.get_width(), ceili(center.x + radius))):
				var d := center.distance_squared_to(Vector2(x + 0.5, y + 0.5)) / (radius * radius)
				var strength := 1.0 - smoothstep(0.05, 1.0, d)
				var mark := marks.get_pixel(x, y)
				if spot.size() == 3:
					mark.g = maxf(mark.g, strength)
				else:
					mark.r = maxf(mark.r, strength)
				marks.set_pixel(x, y, mark)
	marks.generate_mipmaps()
	return ImageTexture.create_from_image(marks)


func _make_material(shader: Shader, field: Texture2D, map: MapData) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("field", field)
	material.set_shader_parameter("ground_size", float(map.size))
	return material


func _make_mesh(map: MapData) -> ArrayMesh:
	var width := map.size + 1
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for z in width:
		for x in width:
			var point := Vector2(x - map.half, z - map.half)
			vertices.append(Vector3(point.x, map.heights[z * width + x], point.y))
			var slope_x := map.height_at(point.x - 1.0, point.y) - map.height_at(point.x + 1.0, point.y)
			var slope_z := map.height_at(point.x, point.y - 1.0) - map.height_at(point.x, point.y + 1.0)
			normals.append(Vector3(slope_x, 2.0, slope_z).normalized())
	for z in map.size:
		for x in map.size:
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


## Unseen walls: the hedge line or the shallows, and the deep part of the pond. "reach" gives
## how far out the ring is in each direction.
func _add_wall_ring(center: Vector2, segments: int, reach: Callable) -> StaticBody3D:
	# On a body of its own, because a camera looks right through it.
	var ring := StaticBody3D.new()
	ring.add_to_group(&"unseen")
	add_child(ring)
	for i in segments:
		var from := center + Vector2.from_angle(TAU * i / segments) * float(reach.call(TAU * i / segments))
		var to := center + Vector2.from_angle(TAU * (i + 1) / segments) * float(reach.call(TAU * (i + 1) / segments))
		var box := BoxShape3D.new()
		box.size = Vector3(from.distance_to(to) + 0.8, WALL_HEIGHT, 1.0)
		var wall := CollisionShape3D.new()
		wall.shape = box
		wall.position = Vector3((from.x + to.x) / 2.0, WALL_CENTER, (from.y + to.y) / 2.0)
		wall.rotation.y = -(to - from).angle()
		ring.add_child(wall)
	return ring
