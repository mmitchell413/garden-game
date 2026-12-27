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
const ROD := preload("res://assets/models/structures/pond_rod.glb")
const ROD_TIP := Vector3(0, -0.108, -1.82)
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
# Working edges relative to the rear glove, from tools.py and gathering.py.
const EDGES := {
	Garden.Tool.SHOVEL: Vector3(0, 0.061, -0.96) - CROSSBAR,
	Garden.Tool.HOE: Vector3(0, -0.219, -0.702) - HOE_END,
	Garden.Tool.PICK: Vector3(0, -0.312, -0.64) - HOE_END,
	Garden.Tool.HATCHET: Vector3(0, -0.177, -0.375),
	Garden.Tool.TROWEL: Vector3(0, 0.013, -0.416),
}
const SWING_SECONDS := 0.46
const CONTACT := 0.4
const HIT_SECONDS := SWING_SECONDS * CONTACT

var _upper: MeshInstance3D
var _lower: MeshInstance3D
var reel_lift := 0.0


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
		Garden.Tool.ROD:
			GardenKit.part(model, ROD, GardenKit.Finish.TOOL, Color.WHITE)
	return model


# The glove's thumb is on +Z. Turn it towards the working end, then roll
# the wrist around the handle without rolling the blade or the can.
static func grip_basis(roll: float) -> Basis:
	return Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, PI)


## Both views use the same timing. The three pose weights run from rest to
## windup, through contact and follow-through, then back to rest.
class Stroke:
	var windup := 0.0
	var contact := 0.0
	var follow := 0.0
	var reach := 0.0
	var pry := 0.0
	var rebound := 0.0
	var snip := 0.0
	var pour := 0.0
	var _previous: Stroke

	func _init(previous: Stroke = null) -> void:
		_previous = previous

	func pose(rest: Vector3, ready: Vector3, hit: Vector3, finish: Vector3) -> Vector3:
		return rest + (ready - rest) * windup + (hit - rest) * contact + (finish - rest) * follow

	func sample(tool: int, t: float) -> void:
		var drive := smoothstep(0.18, CONTACT, t)
		if tool == Garden.Tool.PICK or tool == Garden.Tool.HATCHET:
			# Accelerate into a hard stop. The head bounces before the arms recover.
			var drop := clampf((t - 0.2) / (CONTACT - 0.2), 0.0, 1.0)
			drive = drop * drop
		var release := smoothstep(0.46, 0.68, t)
		windup = smoothstep(0.0, 0.2, t) * (1.0 - drive)
		contact = drive * (1.0 - release)
		follow = release * (1.0 - smoothstep(0.68, 1.0, t))
		reach = smoothstep(0.0, 0.36, t) * (1.0 - smoothstep(0.55, 1.0, t))
		pry = smoothstep(CONTACT, 0.52, t) * (1.0 - smoothstep(0.52, 0.68, t))
		rebound = smoothstep(CONTACT, 0.48, t) * (1.0 - smoothstep(0.48, 0.6, t))
		snip = smoothstep(0.29, CONTACT, t) * (1.0 - smoothstep(0.54, 0.75, t))
		pour = smoothstep(0.0, 0.26, t) * (1.0 - smoothstep(0.58, 0.96, t))
		# A held button can start the next stroke before the last one settles.
		if _previous:
			var blend := smoothstep(0.0, 0.2, t)
			contact = lerpf(_previous.contact, contact, blend)
			follow = lerpf(_previous.follow, follow, blend)
			reach = lerpf(_previous.reach, reach, blend)
			pry = lerpf(_previous.pry, pry, blend)
			snip = lerpf(_previous.snip, snip, blend)
			pour = lerpf(_previous.pour, pour, blend)
			if t >= 0.2:
				_previous = null
		if Settings.less_motion:
			windup *= 0.28
			rebound = 0.0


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


func reel_in() -> void:
	if Settings.less_motion:
		return
	var lift := create_tween().set_trans(Tween.TRANS_SINE)
	lift.tween_property(self, "reel_lift", 0.61, 0.2).set_ease(Tween.EASE_OUT)
	lift.tween_property(self, "reel_lift", 0.0, 0.58).set_ease(Tween.EASE_IN_OUT)
