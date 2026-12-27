class_name OldStump
extends Node3D
## The old stump by the gate of Mossy Wood, where Hazel comes for the pinecones that are left for her.

const STUMP := preload("res://assets/models/structures/old_stump.glb")
const CONES := preload("res://assets/models/structures/stump_cones.glb")
const REACH := 2.4
const TOP := 0.3

var _cones: MeshInstance3D


func _ready() -> void:
	position = Place.here.map().on_ground(Market.HAZEL_SPOT)
	rotation.y = atan2(Market.HAZEL_SPOT.x, Market.HAZEL_SPOT.y) + PI
	var body := StaticBody3D.new()
	add_child(body)
	var shape := CollisionShape3D.new()
	var round_top := CylinderShape3D.new()
	round_top.radius = 0.4
	round_top.height = TOP + 0.3
	shape.shape = round_top
	shape.position.y = TOP - round_top.height / 2.0
	body.add_child(shape)
	for scene: PackedScene in [STUMP, CONES]:
		var part := GardenKit.part(self, scene, GardenKit.Finish.JOINERY, Color.WHITE)
		part.material_override = PieceModel.painted_finish()
		_cones = part
	Session.garden_replaced.connect(refresh)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("market"):
			refresh())
	refresh()


func refresh() -> void:
	var market := Session.garden.market
	_cones.visible = market.cones_left and not market.has_companion("hazel")
