extends Node3D
## The pose of Clover, and the timing that perching_bird.gd shares. The parent owns the route
## and stays at the bird's feet, even while this model hops or banks.
var _chest: MeshInstance3D
var _head: MeshInstance3D
var _wings: Array[MeshInstance3D] = []
var _time := 0.0
var _pace := 1.0
var _tail := 1.0 # Clover faces +Z, the other birds face -Z.
var _settle := 0.0
var _airborne := false


func build(body: PackedScene, head: PackedScene, wing: PackedScene, phase: float, clover := false) -> void:
	_time = phase
	_pace = 1.0 + 0.11 * sin(phase * 3.7)
	_tail = -1.0 if clover else 1.0
	_chest = GardenKit.part(self, body, GardenKit.Finish.WILDLIFE, Color.WHITE)
	_chest.extra_cull_margin = 0.21
	var neck := Vector3(0, 0.45, 0.06) if clover else Vector3(0, 0.457, -0.09)
	_head = GardenKit.part(self, head, GardenKit.Finish.WILDLIFE, Color.WHITE, neck)
	for side: float in [-1.0, 1.0]:
		var shoulder := Vector3(0.156 * side, 0.292, -0.012) if clover else Vector3(0.149 * side, 0.321, 0.025)
		_wings.append(GardenKit.part(self, wing, GardenKit.Finish.WILDLIFE, Color.WHITE, shoulder))
	Paint.shelter(self)
	pose(0.0)


## A quick movement, a hold, and a slower release.
static func gesture(t: float, start: float, attack: float, hold: float, release: float) -> float:
	var end := start + attack + hold
	return smoothstep(start, start + attack, t) - smoothstep(end, end + release, t)


## Flight fraction runs from push-off to touchdown. Negative values let
## clock-driven visitors brace just before leaving the branch.
func pose(delta: float, flight := 1.0, bank := 0.0, greet := 0.0) -> void:
	var motion := 0.0 if Settings.less_motion else 1.0
	_time += delta * _pace * motion
	var flying := flight >= 0.0 and flight < 1.0
	_settle = 0.19 if _airborne and not flying else maxf(0.0, _settle - delta)
	_airborne = flying
	var open := gesture(flight, -0.025, 0.115, 0.78, 0.13)
	var tucked := gesture(flight, 0.0, 0.16, 0.58, 0.2)
	var brace := gesture(flight, -0.095, 0.075, 0.01, 0.05)
	var landing := sin(PI * _settle / 0.19)
	var idle := (1.0 - maxf(open, brace)) * motion
	var t := fmod(_time, 7.3)
	var glance := 0.68 * gesture(t, 0.36, 0.11, 0.84, 0.16) - 0.76 * gesture(t, 2.32, 0.13, 0.47, 0.14)
	glance += 0.43 * gesture(t, 4.87, 0.09, 0.32, 0.12) - 0.33 * gesture(t, 5.95, 0.16, 0.74, 0.2)
	var cock := gesture(t, 0.73, 0.13, 0.31, 0.15) - gesture(t, 6.12, 0.1, 0.19, 0.16)
	var dip := gesture(t, 3.31, 0.16, 0.08, 0.21) + 0.6 * gesture(t, 3.81, 0.1, 0.02, 0.17)
	var blink := gesture(t, 1.51, 0.052, 0.025, 0.078) + gesture(t, 5.57, 0.042, 0.02, 0.069)
	var flick := gesture(t, 1.78, 0.09, 0.04, 0.23) + gesture(t, 4.66, 0.08, 0.03, 0.16)
	var jump := clampf((t - 4.35) / 0.24, 0.0, 1.0)
	var hop := 4.0 * jump * (1.0 - jump) * idle
	var crouch := gesture(t, 4.18, 0.12, 0.01, 0.06) + gesture(t, 4.57, 0.07, 0.0, 0.14)
	var weight := crouch * idle + (landing + brace) * motion
	var breath := sin(_time * 4.6) * idle

	# Spread the folded primaries sideways first. The power stroke then
	# sweeps down from the shoulder. Coast briefly between bursts of beats.
	var cycle := _time * 31.0
	var stroke := sin(cycle - 0.23 * sin(cycle))
	var coast := gesture(flight, 0.27, 0.11, 0.19, 0.12)
	var beat := (1.0 - coast) * motion
	var spread := open + 0.13 * hop + 0.055 * flick * idle
	var upstroke := cos(cycle) * beat
	var sweep := (1.19 - 0.17 * upstroke) * open
	var flap := (0.13 + 0.84 * stroke * beat) * open
	var wing := Basis(Vector3.UP, _tail * sweep) * Basis(Vector3.BACK, 1.47 * spread)
	wing = Basis(Vector3.BACK, flap) * wing.scaled(Vector3(1.0 + (0.51 - 0.14 * upstroke) * open, 1, 1))
	_wings[0].basis = wing.scaled(Vector3(-1, 1, 1))
	_wings[1].basis = wing
	for feathers in _wings:
		feathers.set_instance_shader_parameter("feather_bend", -1.65 * upstroke * open)

	# Rotate in flight about the breast. On the ground keep the toes planted.
	var lean := -0.56 * tucked + 0.15 * open - 0.14 * dip * idle - 0.08 * weight
	var roll := bank * open * motion
	rotation = Vector3(_tail * lean, 0.0, roll)
	var pivot := Vector3.UP * (0.3 * open)
	scale.y = 1.0 + 0.012 * breath - 0.088 * weight
	position = pivot - basis * pivot
	position.y += 0.074 * hop - 0.011 * stroke * beat * open
	_head.rotation = Vector3(_tail * (-0.76 * lean - 0.58 * dip * idle - 0.15 * hop),
			glance * idle, (0.24 * cock + 0.33 * greet) * idle - 0.74 * roll)
	_head.set_instance_shader_parameter("blink", blink * idle)
	var tail_lift := 0.28 * flick * idle + 0.043 * breath - 0.42 * tucked
	_chest.set_instance_shader_parameter("bird_pose", Vector3(_tail, tucked, tail_lift))
