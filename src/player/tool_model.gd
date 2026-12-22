class_name ToolModel
extends Node3D
## Grip at the origin, working end towards -Z.

const SHOVEL := preload("res://assets/models/shovel.glb")
const HOE := preload("res://assets/models/hoe.glb")
const TROWEL := preload("res://assets/models/trowel.glb")
const UPPER := preload("res://assets/models/shears_upper.glb")
const LOWER := preload("res://assets/models/shears_lower.glb")
const BASKET := preload("res://assets/models/basket.glb")
const PIVOT := Vector3(0, 0, -0.135)

var _upper: MeshInstance3D
var _lower: MeshInstance3D


static func create(tool: Garden.Tool) -> ToolModel:
	var model := ToolModel.new()
	match tool:
		Garden.Tool.SHOVEL:
			GardenKit.part(model, SHOVEL, GardenKit.Finish.TOOL, Color.WHITE)
		Garden.Tool.HOE:
			GardenKit.part(model, HOE, GardenKit.Finish.TOOL, Color.WHITE)
		Garden.Tool.TROWEL:
			GardenKit.part(model, TROWEL, GardenKit.Finish.TOOL, Color.WHITE)
		Garden.Tool.CAN:
			GardenKit.part(model, GardenKit.CAN, GardenKit.Finish.TIN, Color.WHITE)
		Garden.Tool.SHEARS:
			model._upper = GardenKit.part(model, UPPER, GardenKit.Finish.TOOL, Color.WHITE, PIVOT)
			model._lower = GardenKit.part(model, LOWER, GardenKit.Finish.TOOL, Color.WHITE, PIVOT)
			model.snip(0.0)
		Garden.Tool.BASKET:
			GardenKit.part(model, BASKET, GardenKit.Finish.WICKER, Color.WHITE)
	return model


func snip(amount: float) -> void:
	var opening := 0.21 * (1.0 - amount)
	_upper.rotation.y = -opening
	_lower.rotation.y = opening
