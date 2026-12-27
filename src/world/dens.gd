class_name Dens
extends RefCounted
## Where wandering animals live. Each kind is one model from tools/models/dens.py, in the size of
## whoever lives there. The way in faces -Z.

const MODELS := {
	"burrow": preload("res://assets/models/fauna/den_burrow.glb"), "hole": preload("res://assets/models/fauna/den_burrow.glb"),
	"sett": preload("res://assets/models/fauna/den_burrow.glb"), "nest": preload("res://assets/models/fauna/den_nest.glb"),
	"molehill": preload("res://assets/models/fauna/den_molehill.glb"),
}


static func build(kind: String, size: float) -> Node3D:
	var den := Node3D.new()
	var model := GardenKit.part(den, MODELS[kind], GardenKit.Finish.WILDLIFE, Color.WHITE)
	model.scale = Vector3.ONE * {"burrow": 1.7 * size, "hole": 1.25 * size, "sett": 2.0 * size, "nest": 1.9 * size, "molehill": size}[kind]
	return den
