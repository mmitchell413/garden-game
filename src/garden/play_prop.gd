class_name PlayProp
extends RefCounted
## The host advances one small state for each toy. The most recent cue and its age
## come from Minigame so a visitor sees the same show, even halfway through a bow.

const KINDS := ["snail_theatre", "play_stall", "wooden_scales", "matchbox_cart", "mouse_gate"] + SetToys.KINDS
const PRODUCE := ["apples", "carrots", "berries"]
const FRUIT := ["pear", "squash", "melon"]
const RIDE := 1.36
const CURTAIN := 0.69
const BOW := 1.25
const BOXES := {
	"snail_theatre": AABB(Vector3(-1.04, 0.43, -0.18), Vector3(2.08, 1.51, 0.52)),
	"play_stall": AABB(Vector3(-1.1, 0.15, -0.38), Vector3(1.07, 0.98, 0.76)),
	"wooden_scales": AABB(Vector3(-0.57, 0, -0.2), Vector3(1.14, 0.72, 0.4)),
	"matchbox_cart": AABB(Vector3(-0.64, 0, -0.19), Vector3(1.28, 0.61, 0.38)),
	"mouse_gate": AABB(Vector3(-0.36, 0, -0.1), Vector3(0.72, 0.49, 0.2)),
}

var kind: String
## 0 is an open stage, the first tray, or a toy at rest. The scales have four
## steps per fruit, starting with an empty pan at each multiple of four.
var step := 0


func _init(which: String) -> void:
	kind = which


static func target(which: String, eyes: Vector3, forward: Vector3) -> int:
	if which in SetToys.KINDS:
		return SetToys.target(which, eyes, forward)
	var box: AABB = BOXES[which]
	var hit: Variant = box.intersects_ray(eyes, forward)
	if hit == null:
		return -1
	if which == "snail_theatre":
		# Snail, curtains, bee. Project onto the plane of the rods from either side.
		var x: float = hit.x
		if absf(forward.z) > 0.05:
			x = eyes.x - eyes.z * forward.x / forward.z
		if absf(x) > 1.07:
			return -1
		return 1 if absf(x) < 0.2 else (0 if x < 0 else 2)
	return 0


func duration(cue: int) -> float:
	if kind in SetToys.KINDS:
		return SetToys.duration(kind, step)
	match kind:
		"snail_theatre":
			return CURTAIN if cue == 1 else BOW
		"matchbox_cart":
			return RIDE
		"mouse_gate":
			return 0.55
	return 0.45


func accepts(cue: int) -> bool:
	if kind in SetToys.KINDS:
		return SetToys.accepts(kind, cue)
	if kind == "snail_theatre":
		return cue == 1 or (step == 0 and cue in [0, 2])
	return cue == 0


func advance(cue: int) -> void:
	if kind in SetToys.KINDS:
		step = SetToys.advance(kind, step, cue)
		return
	match kind:
		"snail_theatre":
			if cue == 1:
				step = 1 - step
		"play_stall":
			step = (step + 1) % PRODUCE.size()
		"wooden_scales":
			step = ((fruit() + 1) % FRUIT.size()) * 4 if balanced() else step + 1
		"matchbox_cart", "mouse_gate":
			step = 1 - step


func fruit() -> int:
	return step >> 2


func apples() -> int:
	return step % 4


func balanced() -> bool:
	return apples() == fruit() + 1


func prompt(cue: int) -> String:
	match kind:
		"snail_theatre":
			if step:
				return "{interact}   Open the curtains" if cue == 1 else "Look in the middle to open the curtains"
			return ["{interact}   Bow with the snail", "{interact}   Close the curtains", "{interact}   Fly the bee"][cue]
		"play_stall":
			return "{interact}   Put out the %s" % PRODUCE[(step + 1) % PRODUCE.size()]
		"wooden_scales":
			if balanced():
				return "Just level.\n{interact}   Weigh the %s" % FRUIT[(fruit() + 1) % FRUIT.size()]
			return "{interact}   Add an apple to balance the %s" % FRUIT[fruit()]
		"mouse_gate":
			return "{interact}   Close the mouse gate" if step else "{interact}   Open the mouse gate"
		"matchbox_cart":
			return "{interact}   Send the acorn home" if step else "{interact}   Send the acorn for a ride"
	return ""
