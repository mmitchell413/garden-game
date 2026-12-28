extends RefCounted
## The story props of Cottage Hollow, from tools/models/outings.py: season projects, outings,
## the first days and the weekend.

const FOLDER := "res://assets/models/outings/%s.glb"
const BIRD := preload("res://src/world/perching_bird.gd")
## Who lives in a nest house, how far below the hole its feet are, and how far behind.
const LODGERS := {
	"nest": ["barn_swallow", Vector3(0, 0.27, 0.12)],
	"shelter": ["carolina_wren", Vector3(0, 0.2, 0.2)],
	"acorn": ["dormouse", Vector3(0, 0.1, 0.24)],
}
const HOLE := Vector3(0, 1.29, 0)


static func put(parent: Node3D, model: String, at := Vector3.ZERO, turn := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var part := Paint.part(parent, GardenKit.mesh(load(FOLDER % model)), Color.WHITE, at, turn, size)
	part.material_override = PieceModel.painted_finish()
	return part


## Glass or a spark: painted, with a light of its own.
static func lit(parent: Node3D, model: String, light: Color, strength: float, at := Vector3.ZERO) -> MeshInstance3D:
	var part := put(parent, model, at)
	part.material_override = Paint.toon(Color.WHITE, light, strength)
	return part


## A bird that sits here and looks about. Its owner calls pose() on it.
static func bird(parent: Node3D, id: String, at: Vector3, turn: float, size: float, phase: float) -> Node3D:
	var guest: Node3D = BIRD.new()
	parent.add_child(guest)
	guest.build(id, phase)
	guest.position = at
	guest.rotation.y = turn
	guest.scale = Vector3.ONE * size
	guest.pose(0.0)
	return guest


## The new neighbor in a nest house, with its head out of the door.
static func lodger(parent: Node3D, project: String) -> FaunaModel:
	var who: Array = LODGERS[project]
	var guest := FaunaModel.new()
	guest.id = who[0]
	guest.kind = Fauna.KINDS.get(who[0], BIRD.KIND)
	parent.add_child(guest)
	guest.rotation.y = PI
	guest.scale = Vector3.ONE * 0.8
	guest.position = HOLE + Vector3(who[1].x, -who[1].y, who[1].z)
	return guest
