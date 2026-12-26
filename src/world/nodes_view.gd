class_name NodesView
extends Node3D
## Shows today's resource nodes, always matching Session.garden, and answers every use of a
## tool on them with a sound and a few chips.

const NODES := {
	"wood": preload("res://assets/models/structures/node_wood.glb"),
	"stone": preload("res://assets/models/structures/node_stone.glb"),
	"clay": preload("res://assets/models/structures/node_clay.glb"),
	"willow": preload("res://assets/models/structures/node_willow.glb"),
	"pinecone": preload("res://assets/models/structures/node_pinecone.glb"),
	"straw": preload("res://assets/models/structures/node_straw.glb"),
	"moss": preload("res://assets/models/structures/node_moss.glb"),
	"shells": preload("res://assets/models/structures/node_shells.glb"),
	"wool": preload("res://assets/models/structures/node_wool.glb"),
	"bamboo": preload("res://assets/models/structures/node_bamboo.glb"),
}
const MATERIALS := {
	"wood": preload("res://assets/models/structures/material_wood.glb"),
	"stone": preload("res://assets/models/structures/material_stone.glb"),
	"clay": preload("res://assets/models/structures/material_clay.glb"),
	"willow": preload("res://assets/models/structures/material_willow.glb"),
	"pinecone": preload("res://assets/models/structures/material_pinecone.glb"),
	"straw": preload("res://assets/models/structures/material_straw.glb"),
	"moss": preload("res://assets/models/structures/material_moss.glb"),
	"shells": preload("res://assets/models/structures/material_shells.glb"),
	"wool": preload("res://assets/models/structures/material_wool.glb"),
	"bamboo": preload("res://assets/models/structures/material_bamboo.glb"),
	"beeswax": preload("res://assets/models/structures/material_beeswax.glb"),
}
const SOUNDS := {"wood": "chop", "stone": "crack", "clay": "dig", "willow": "snip", "pinecone": "pick",
	"straw": "snip", "moss": "moss", "shells": "shells", "wool": "wool", "bamboo": "chop"}
const CHIPS := {
	"wood": Color("c08a4e"), "stone": Color("a59a8b"), "clay": Color("b5694a"),
	"willow": Color("9db558"), "pinecone": Color("8b5a35"), "straw": Color("dcb25c"),
	"moss": Color("779643"), "shells": Color("f0d2b8"), "wool": Color("f3e8d0"), "bamboo": Color("9fae5c"),
}
## Only what a gnome would bump into. The rest is soft or flat enough to walk over.
const SOLID := {"wood": Vector3(0.62, 0.46, 1.4), "stone": Vector3(1.0, 0.56, 0.8), "moss": Vector3(0.5, 0.42, 1.3), "bamboo": Vector3(0.5, 1.4, 0.4)}
const WOBBLE_SECONDS := 0.28
## Large enough to spot over the tall grass, and a little smaller with each use.
const FULL_SIZE := 1.25
const LEAST_SIZE := 0.9

static var _drift_mesh: Mesh
var _map: MapData
var _shown: Dictionary[int, Node3D] = {}


static func make_material(id: String) -> Node3D:
	var model := Node3D.new()
	_dress(model, MATERIALS[id])
	return model


static func _dress(parent: Node3D, scene: PackedScene) -> MeshInstance3D:
	var part := Paint.part(parent, GardenKit.mesh(scene), Color.WHITE)
	part.material_override = PieceModel.painted_finish()
	return part


func build(map: MapData) -> void:
	_map = map
	Session.garden_replaced.connect(refresh)
	Session.garden_changed.connect(_on_garden_changed)
	refresh()


func refresh() -> void:
	for id: int in _shown.keys():
		_shown[id].queue_free()
	_shown.clear()
	# While traveling, the garden changes a moment before the land does.
	if _map != Place.here.map():
		return
	for id in Session.garden.wilds.standing:
		_show(id)


func _show(id: int) -> void:
	var node := Session.garden.wilds.standing[id]
	var kind: String = node["kind"]
	var body := StaticBody3D.new()
	body.position = _map.on_ground(node["at"])
	# Turn each one its own way, the same for everyone.
	var turn := fposmod(node["at"].x * 2.7 + node["at"].y * 1.9, TAU)
	body.basis = _slope_at(node["at"]) * Basis(Vector3.UP, turn)
	add_child(body)
	if node.has("drift"):
		var drift := Paint.part(body, _driftwood(), Color.WHITE)
		drift.material_override = PlantShapes.material()
		drift.scale = Vector3.ONE * _size_of(node)
	else:
		_dress(body, NODES[kind]).scale = Vector3.ONE * _size_of(node)
	if SOLID.has(kind):
		Props.add_box(body, SOLID[kind], Vector3.UP * SOLID[kind].y / 2.0)
	_shown[id] = body


static func _driftwood() -> Mesh:
	if not _drift_mesh:
		var model: Node3D = preload("res://src/world/find_model.gd").build("driftwood")
		_drift_mesh = (model.get_child(0) as MeshInstance3D).mesh
		model.free()
	return _drift_mesh


func _slope_at(point: Vector2) -> Basis:
	var across := _map.on_ground(point + Vector2.RIGHT * 0.5) - _map.on_ground(point - Vector2.RIGHT * 0.5)
	var along := _map.on_ground(point + Vector2.DOWN * 0.5) - _map.on_ground(point - Vector2.DOWN * 0.5)
	return Basis(Quaternion(Vector3.UP, along.cross(across).normalized()))


func _size_of(node: Dictionary) -> float:
	return lerpf(LEAST_SIZE, FULL_SIZE, (node["left"] - 1.0) / maxf(RawMaterial.find(node["kind"]).most - 1.0, 1.0))


static func work_point(map: MapData, node: Dictionary) -> Vector3:
	var height := 0.35
	match node["kind"]:
		"stone": height = 0.48
		"clay": height = 0.08
	return map.on_ground(node["at"]) + Vector3.UP * height


func _on_garden_changed(patch: Dictionary) -> void:
	var delay := ToolModel.HIT_SECONDS if patch.has("gathered") else 0.0
	for id: int in patch.get("nodes", {}):
		if not _shown.has(id):
			continue
		var body := _shown[id]
		var part := body.get_child(0) as MeshInstance3D
		if patch["nodes"][id] == null:
			_shown.erase(id)
			# Nothing left to bump into while the last of it sinks away.
			for shape in body.find_children("*", "CollisionShape3D", false, false):
				shape.queue_free()
			var sinking := body.create_tween()
			sinking.tween_interval(delay)
			if not Settings.less_motion:
				sinking.tween_property(part, "scale", Vector3.ONE * 0.05, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			sinking.tween_callback(body.queue_free)
		else:
			var size := Vector3.ONE * _size_of(patch["nodes"][id])
			var hit := part.create_tween()
			hit.tween_interval(delay)
			if Settings.less_motion:
				hit.tween_property(part, "scale", size, 0.0)
			else:
				hit.tween_property(part, "scale", size * Vector3(1.07, 0.88, 1.07), 0.035)
				hit.tween_property(part, "scale", size, WOBBLE_SECONDS - 0.035).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if patch.has("gathered") and _map == Place.here.map():
		var gathered: Dictionary = patch["gathered"]
		create_tween().tween_callback(_impact.bind(gathered["kind"], work_point(_map, gathered))).set_delay(delay)


func _impact(kind: String, at: Vector3) -> void:
	Sounds.play_at(SOUNDS[kind], at)
	GardenView.burst(self, at, GardenView.CRUMB, CHIPS[kind], 11, 0.045, 2.0)
