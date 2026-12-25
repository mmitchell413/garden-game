extends RefCounted
## Finds what a spot on the screen shows in 3D: which node and model, and where in the garden.
## Works on exact triangles, so it needs no collision shapes. Used only for developer notes and
## the dev bridge, because looking through every model takes a moment.

const MapSquares := preload("res://src/world/map_data.gd")
## Grass and the like have more copies than this. They are left out.
const MOST_COPIES := 3000
const MOST_THINGS := 3


## How the camera stood, so a spot can still be looked up after the camera has moved.
## Empty when nothing is shown in 3D.
static func view_of(tree: SceneTree) -> Dictionary:
	var camera := tree.root.get_camera_3d()
	if camera == null or camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		return {}
	return {"from": camera.global_transform.orthonormalized(), "fov": camera.fov, "near": camera.near, "size": Vector2(tree.root.size)}


## Which way a window pixel looks.
static func direction(view: Dictionary, pixel: Vector2) -> Vector3:
	var size: Vector2 = view["size"]
	var steep := tan(deg_to_rad(view["fov"]) / 2.0)
	var at := pixel / size * 2.0 - Vector2.ONE
	return ((view["from"] as Transform3D).basis * Vector3(at.x * steep * size.x / size.y, -at.y * steep, -1.0)).normalized()


## The window pixel of a place in the garden, or Vector2.INF if it is not in view.
static func pixel_of(view: Dictionary, point: Vector3) -> Vector2:
	var local: Vector3 = (view["from"] as Transform3D).affine_inverse() * point
	if local.z > -view["near"]:
		return Vector2.INF
	var size: Vector2 = view["size"]
	var steep := tan(deg_to_rad(view["fov"]) / 2.0)
	var at := Vector2(local.x / (-local.z * steep * size.x / size.y), -local.y / (-local.z * steep))
	var pixel := (at + Vector2.ONE) / 2.0 * size
	return pixel if Rect2(Vector2.ZERO, size).has_point(pixel) else Vector2.INF


## "point" and "square" of the nearest surface, and "things": the nearest models along the line.
static func at(tree: SceneTree, view: Dictionary, pixel: Vector2) -> Dictionary:
	if view.is_empty():
		return {}
	var from: Vector3 = (view["from"] as Transform3D).origin
	var towards := direction(view, pixel)
	var hits: Array[Array] = []
	for node: VisualInstance3D in tree.root.find_children("*", "VisualInstance3D", true, false):
		if not node.is_visible_in_tree():
			continue
		if node is GeometryInstance3D and node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		if node is MeshInstance3D and node.mesh:
			_try(hits, node, node.mesh, node.global_transform, from, towards)
		elif node is MultiMeshInstance3D and node.multimesh and node.multimesh.mesh:
			var copies: MultiMesh = node.multimesh
			var count := copies.instance_count if copies.visible_instance_count < 0 else copies.visible_instance_count
			if copies.transform_format != MultiMesh.TRANSFORM_3D or count > MOST_COPIES:
				continue
			for i in count:
				_try(hits, node, copies.mesh, node.global_transform * copies.get_instance_transform(i), from, towards)
	if hits.is_empty():
		return {}
	hits.sort_custom(func(one: Array, other: Array) -> bool: return one[0] < other[0])
	var point: Vector3 = hits[0][1]
	var things: Array[Dictionary] = []
	for hit in hits:
		var thing := _describe(hit[2], hit[3])
		if things.size() < MOST_THINGS and not things.any(func(other: Dictionary) -> bool: return other["path"] == thing["path"]):
			thing["distance"] = snappedf(hit[0], 0.01)
			things.append(thing)
	return {"point": numbers(point), "square": numbers2(MapSquares.spot_at(point)), "things": things}


## Adds [distance, point, node, mesh] when the line meets this mesh.
static func _try(hits: Array[Array], node: Node3D, mesh: Mesh, stands: Transform3D, from: Vector3, towards: Vector3) -> void:
	if is_zero_approx(stands.basis.determinant()):
		return
	var back := stands.affine_inverse()
	var local_from := back * from
	var local_towards := (back.basis * towards).normalized()
	var box := mesh.get_aabb().grow(0.001)
	if not box.has_point(local_from) and box.intersects_ray(local_from, local_towards) == null:
		return
	var triangles := mesh.generate_triangle_mesh()
	if triangles == null:
		return
	var hit := triangles.intersect_ray(local_from, local_towards)
	if hit.is_empty():
		return
	var point: Vector3 = stands * (hit["position"] as Vector3)
	hits.append([from.distance_to(point), point, node, mesh])


static func _describe(node: Node, mesh: Mesh) -> Dictionary:
	var found := {"path": str(node.get_path()).trim_prefix("/root/"), "script": owner_script(node)}
	if mesh.resource_path != "":
		found["model"] = mesh.resource_path.trim_prefix("res://")
	return found


## The script of the node, or of the closest parent that has one.
static func owner_script(node: Node) -> String:
	while node:
		var script: Script = node.get_script()
		if script:
			return script.resource_path.trim_prefix("res://")
		node = node.get_parent()
	return ""


static func numbers(point: Vector3) -> Array:
	return [snappedf(point.x, 0.01), snappedf(point.y, 0.01), snappedf(point.z, 0.01)]


static func numbers2(point: Vector2) -> Array:
	return [snappedf(point.x, 0.01), snappedf(point.y, 0.01)]
