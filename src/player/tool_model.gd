class_name ToolModel
extends Node3D
## Grip at the origin, working end towards -Z.

const SHOVEL := preload("res://assets/models/shovel.glb")
const HOE := preload("res://assets/models/hoe.glb")
const TROWEL := preload("res://assets/models/trowel.glb")
const UPPER := preload("res://assets/models/shears_upper.glb")
const LOWER := preload("res://assets/models/shears_lower.glb")
const BASKET := preload("res://assets/models/basket.glb")
const HATCHET := preload("res://assets/models/hatchet.glb")
const SOFT_BRUSH := preload("res://assets/models/soft_brush.glb")
const PICK := preload("res://assets/models/pick.glb")
## The tools that take both hands.
const LONG: Array[Garden.Tool] = [Garden.Tool.SHOVEL, Garden.Tool.HOE, Garden.Tool.PICK]
## In hand only while brushing flowers, so it has no place among the tools.
const BRUSH := -2
const BRUSH_SECONDS := 1.0
# Rear grips and the supporting hand's position along the shaft.
const CROSSBAR := Vector3(0, 0, 0.294)
const HOE_END := Vector3(0, 0, 0.19)
const SUPPORT := Vector3(0, 0, -0.22)
const PIVOT := Vector3(0, 0, -0.135)

var _upper: MeshInstance3D
var _lower: MeshInstance3D


static func create(tool: int) -> ToolModel:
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
		Garden.Tool.HATCHET:
			GardenKit.part(model, HATCHET, GardenKit.Finish.TOOL, Color.WHITE)
		BRUSH:
			GardenKit.part(model, SOFT_BRUSH, GardenKit.Finish.JOINERY, Color.WHITE)
		Garden.Tool.PICK:
			GardenKit.part(model, PICK, GardenKit.Finish.TOOL, Color.WHITE)
	return model


# The glove's thumb is on +Z. Turn it towards the working end, then roll
# the wrist around the handle without rolling the blade or the can.
static func grip_basis(roll: float) -> Basis:
	return Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, PI)


# Ease into contact, linger briefly, then settle before the next use.
static func stroke(t: float) -> float:
	return smoothstep(0.0, 0.43, t) * (1.0 - smoothstep(0.52, 1.0, t))


## How far the brush reaches out, from 0 to 1, over the seconds it is in hand.
static func brush_reach(t: float) -> float:
	return smoothstep(0.0, 0.24, t) * (1.0 - smoothstep(0.78, 1.0, t))


## Small dabs from flower to flower, from -1 to 1.
static func brush_dab(t: float) -> float:
	return sin(t * TAU * 3.5) * brush_reach(t)


func snip(amount: float) -> void:
	var opening := 0.21 * (1.0 - amount)
	_upper.rotation.y = -opening
	_lower.rotation.y = opening
