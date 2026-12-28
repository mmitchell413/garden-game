class_name BoundaryKit
extends RefCounted
## The same lantern hangs on a post, under a market awning or above the jetty.
## Its glass stays separate so each owner can control the night glow.

const VINES := preload("res://shaders/gate_vines.gdshader")
const REGIONS := {
	"stone": {
		"picket": preload("res://assets/models/boundaries/stone/picket.glb"),
		"rail": preload("res://assets/models/boundaries/stone/rail.glb"),
		"gate": preload("res://assets/models/boundaries/stone/gate.glb"),
		"vines": preload("res://assets/models/boundaries/stone/vines.glb"),
		"support": preload("res://assets/models/boundaries/stone/support.glb"),
		"lantern": preload("res://assets/models/boundaries/stone/lantern.glb"),
		"glass": preload("res://assets/models/boundaries/stone/glass.glb"),
	},
	"farmhouse": {
		"picket": preload("res://assets/models/boundaries/farmhouse/picket.glb"),
		"rail": preload("res://assets/models/boundaries/farmhouse/rail.glb"),
		"gate": preload("res://assets/models/boundaries/farmhouse/gate.glb"),
		"vines": preload("res://assets/models/boundaries/farmhouse/vines.glb"),
		"support": preload("res://assets/models/boundaries/farmhouse/support.glb"),
		"lantern": preload("res://assets/models/boundaries/farmhouse/lantern.glb"),
		"glass": preload("res://assets/models/boundaries/farmhouse/glass.glb"),
	},
	"stump": {
		"picket": preload("res://assets/models/boundaries/stump/picket.glb"),
		"rail": preload("res://assets/models/boundaries/stump/rail.glb"),
		"gate": preload("res://assets/models/boundaries/stump/gate.glb"),
		"vines": preload("res://assets/models/boundaries/stump/vines.glb"),
		"support": preload("res://assets/models/boundaries/stump/support.glb"),
		"lantern": preload("res://assets/models/boundaries/stump/lantern.glb"),
		"glass": preload("res://assets/models/boundaries/stump/glass.glb"),
	},
	"villa": {
		"picket": preload("res://assets/models/boundaries/villa/picket.glb"),
		"rail": preload("res://assets/models/boundaries/villa/rail.glb"),
		"gate": preload("res://assets/models/boundaries/villa/gate.glb"),
		"vines": preload("res://assets/models/boundaries/villa/vines.glb"),
		"support": preload("res://assets/models/boundaries/villa/support.glb"),
		"lantern": preload("res://assets/models/boundaries/villa/lantern.glb"),
		"glass": preload("res://assets/models/boundaries/villa/glass.glb"),
	},
	"chalet": {
		"picket": preload("res://assets/models/boundaries/chalet/picket.glb"),
		"rail": preload("res://assets/models/boundaries/chalet/rail.glb"),
		"gate": preload("res://assets/models/boundaries/chalet/gate.glb"),
		"vines": preload("res://assets/models/boundaries/chalet/vines.glb"),
		"support": preload("res://assets/models/boundaries/chalet/support.glb"),
		"lantern": preload("res://assets/models/boundaries/chalet/lantern.glb"),
		"glass": preload("res://assets/models/boundaries/chalet/glass.glb"),
	},
	"hut": {
		"picket": preload("res://assets/models/boundaries/hut/picket.glb"),
		"rail": preload("res://assets/models/boundaries/hut/rail.glb"),
		"gate": preload("res://assets/models/boundaries/hut/gate.glb"),
		"vines": preload("res://assets/models/boundaries/hut/vines.glb"),
		"support": preload("res://assets/models/boundaries/hut/support.glb"),
		"lantern": preload("res://assets/models/boundaries/hut/lantern.glb"),
		"glass": preload("res://assets/models/boundaries/hut/glass.glb"),
	},
}


static func lantern(parent: Node3D, kit: Dictionary, glass: Material, at: Vector3, size := 1.0) -> void:
	var frame := Paint.part(parent, GardenKit.mesh(kit.lantern), Color.WHITE, at)
	frame.material_override = PieceModel.painted_finish()
	frame.scale = Vector3.ONE * size
	Props.glow(frame, glass, GardenKit.mesh(kit.glass), Vector3.ZERO)


static func batch(parent: Node3D, model: PackedScene, poses: Array[Transform3D], tints: Array[Color] = []) -> void:
	var group := Props.draw_many(parent, GardenKit.mesh(model), Color.WHITE, poses, tints)
	var size := group.multimesh.mesh.get_aabb().size
	group.material_override = GardenKit.painted(GardenKit.Finish.PICKET, Color.WHITE) if size.y > size.x else PieceModel.painted_finish()
