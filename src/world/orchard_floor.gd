extends MeshInstance3D
## One non-colliding mesh of folded litter per garden. Positions are independent
## of gameplay RNG and stay fixed when the season changes.
var _rng := RandomNumberGenerator.new()
var _has_litter := false
var _surface := SurfaceTool.new()


func build(map: MapData) -> MeshInstance3D:
	_rng.seed = 4319
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pose in map.orchard:
		_cluster(map, Vector2(pose.origin.x, pose.origin.z), pose.basis.x.length() * 1.45, true)
	for tree: Array in map.land.trees:
		_cluster(map, MapData.point_of(tree), tree[2] * 0.71, false)
	if _has_litter:
		mesh = _surface.commit()
		_surface.clear()
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://shaders/orchard_floor.gdshader")
		material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 26.0
	return self


func _cluster(map: MapData, center: Vector2, radius: float, blossom: bool) -> void:
	for group in 5:
		var patch := center + Vector2.from_angle(_rng.randf() * TAU) * radius * _rng.randf_range(0.28, 1.0)
		for i in _rng.randi_range(3, 7):
			var point := patch + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.04, 0.48)
			if MapData.garden_distance(point) < 0.24 or map.pond_distance(point) < 0.3 or not map.is_dry(point):
				continue
			_has_litter = true
			var petal := blossom and group < 3
			var twig := not petal and i == 0
			var half_length := 0.035 if petal else (0.146 if twig else 0.091)
			half_length *= _rng.randf_range(0.68, 1.26)
			var axis := Vector2.from_angle(_rng.randf() * TAU) * half_length
			var side := axis.orthogonal() * (0.62 if petal else (0.064 if twig else 0.42))
			var a := map.on_ground(point - axis) + Vector3.UP * 0.009
			var b := map.on_ground(point + axis) + Vector3.UP * _rng.randf_range(0.012, 0.038)
			var c := map.on_ground(point) + Vector3.UP * 0.008
			var kind := 2.0 if petal else (1.0 if twig else 0.0)
			for sign_side: float in [-1.0, 1.0]:
				var lip := map.on_ground(point + sign_side * side) + Vector3.UP * _rng.randf_range(0.014, 0.029)
				for vertex: Vector3 in [a, lip, c, c, lip, b]:
					_surface.set_normal(Vector3.UP)
					_surface.set_uv(Vector2(kind, sign_side if vertex == lip else 0.0))
					_surface.add_vertex(vertex)
