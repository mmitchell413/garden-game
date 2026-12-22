class_name Props
extends RefCounted
## Small helpers for building houses and scenery out of simple shapes.


## Draws one shape many times, each with its own tint.
static func draw_many(parent: Node3D, mesh: Mesh, color: Color, transforms: Array[Transform3D], tints: Array[Color] = []) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
		multimesh.set_instance_color(i, tints[i] if i < tints.size() else Color.WHITE)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = Paint.toon(color)
	parent.add_child(instance)
	return instance


static func add_box(body: StaticBody3D, size: Vector3, at: Vector3, turn := Basis.IDENTITY) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.transform = Transform3D(turn, at)
	body.add_child(shape)


## A window or lamp that shines at night.
static func glow(parent: Node3D, glass: Material, mesh: Mesh, at: Vector3, turn := Vector3.ZERO) -> void:
	Paint.part(parent, mesh, Color.WHITE, at, turn).material_override = glass
