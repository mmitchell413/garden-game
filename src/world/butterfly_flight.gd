extends Node3D
## Familiar insects around a player-built sanctuary. Wildlife shares the same models.
const SPECIES := preload("res://src/garden/butterflies.gd")
const WINGS := [
	preload("res://assets/models/wildlife/wing_blue.glb"),
	preload("res://assets/models/wildlife/wing_lemon.glb"),
	preload("res://assets/models/wildlife/wing_rose.glb"),
	preload("res://assets/models/wildlife/wing_peacock.glb"),
	preload("res://assets/models/wildlife/wing_copper.glb"),
	preload("res://assets/models/wildlife/wing_snow.glb"),
]
enum Kind { BUTTERFLY, MOTH, BEE, DRAGONFLY }
var _flight: Array[MeshInstance3D] = []
var _kinds: Array[Kind] = []
var _day := -1
var _seen := -1
var _time := 0.0


static func kind_of(index: int) -> Kind:
	if index < SPECIES.ORIGINAL:
		return Kind.BUTTERFLY
	if index < SPECIES.ORIGINAL + 10:
		return Kind.MOTH
	return Kind.BEE if SPECIES.is_bee(index) else Kind.DRAGONFLY


static func butterfly(parent: Node3D, index: int) -> MeshInstance3D:
	var extra := index - SPECIES.ORIGINAL
	var model: PackedScene = preload("res://assets/models/wildlife/butterfly.glb") if extra < 0 else SPECIES.GUIDE.BUG_BODIES[extra]
	var wings: PackedScene = WINGS[index] if extra < 0 else SPECIES.GUIDE.BUG_WINGS[extra]
	return make_flier(parent, model, wings, kind_of(index))


static func make_flier(parent: Node3D, model: PackedScene, wings: PackedScene, kind: Kind) -> MeshInstance3D:
	var body := GardenKit.part(parent, model, GardenKit.Finish.WILDLIFE, Color.WHITE)
	for i in 2:
		var wing := GardenKit.part(body, wings, GardenKit.Finish.WILDLIFE, Color.WHITE)
		wing.position.y = 0.028 if kind == Kind.BEE else (0.02 if kind == Kind.DRAGONFLY else 0.006)
		wing.extra_cull_margin = 0.04
	pose(body, kind, 0.0, 0.0)
	return body


## Keep the stroke in real seconds even when a long game day slows the route.
## A butterfly suns itself between sips. Moths roof their wings, bees sweep
## them back over the abdomen and dragonflies hold both pairs out flat.
static func pose(body: MeshInstance3D, kind: Kind, time: float, flying: float, bank := 0.0, climb := 0.0) -> void:
	var motion := 0.0 if Settings.less_motion else 1.0
	var t := time * motion
	var fold := 0.0
	var sweep := 0.0
	var flap := 0.0
	var flex := 0.0
	var pitch := 0.0
	var sip := pow(maxf(0.0, sin(3.4 * t + 0.7 * sin(t))), 4.0) * motion
	match kind:
		Kind.BUTTERFLY, Kind.MOTH:
			var moth := kind == Kind.MOTH
			var cycle := t * (32.0 if moth else 21.0) + 0.68 * sin(4.1 * t)
			var coast := smoothstep(0.47, 0.92, sin(t * 3.8)) * (0.25 if moth else 0.86)
			var beat := (1.0 - coast) * motion
			flap = 0.43 + beat * 0.69 * sin(cycle + 0.23 * cos(cycle))
			flex = -1.3 * cos(cycle) * beat
			pitch = 0.09 - 0.084 * sin(cycle) * beat
			if moth:
				fold = 0.06 + 0.084 * sip
				sweep = 0.41 * (1.0 - flying)
			else:
				fold = 0.36 + 0.81 * smoothstep(-0.56, 0.94, sin(t * 2.3 + 0.6 * sin(t))) * motion
		Kind.BEE:
			var cycle := 58.0 * t + 0.5 * sin(5.0 * t)
			fold = 0.13 + 0.09 * sip
			flap = 0.29 + 0.58 * sin(cycle) * motion
			sweep = lerpf(0.76, -0.17 + 0.21 * cos(cycle) * motion, flying)
			pitch = -0.19 + 0.056 * sin(6.2 * t)
		Kind.DRAGONFLY:
			fold = 0.025 + 0.045 * sip
			flap = 0.08 + 0.34 * sin(47.0 * t)
			sweep = 0.09 * sin(47.0 * t + 0.9) * motion * flying
			pitch = -0.05
	var rest := -0.04 if kind == Kind.DRAGONFLY else -0.06 - 0.21 * sip
	body.rotation.x = lerpf(rest, pitch + climb * motion, flying)
	body.rotation.z = bank * flying * motion
	body.set_instance_shader_parameter("insect_tuck", flying)
	var wing := Basis(Vector3.UP, -sweep) * Basis(Vector3.BACK, lerpf(fold, flap, flying))
	var left := body.get_child(0) as MeshInstance3D
	var right := body.get_child(1) as MeshInstance3D
	left.basis = wing.scaled(Vector3(-1, 1, 1))
	right.basis = wing
	if kind == Kind.BUTTERFLY or kind == Kind.MOTH:
		left.set_instance_shader_parameter("wing_flex", flex * flying)
		right.set_instance_shader_parameter("wing_flex", flex * flying)


## Meandering circuits. Derive the heading from the tangent, including
## radial movement, so the insect faces into the turn as it comes closer.
static func circle(body: MeshInstance3D, kind: Kind, time: float, phase: float, radius: float, height: float) -> void:
	var t := time if not Settings.less_motion else 0.0
	var angle := t * 0.89 + phase + 0.23 * sin(t * 1.97 + phase)
	var sway := 2.0 * angle + phase
	var out := Vector3(cos(angle), 0, sin(angle))
	var r := radius * (1.0 + 0.135 * sin(sway))
	var direction := out.cross(Vector3.UP) * r + out * (radius * 0.27 * cos(sway))
	var dip := 2.7 * angle + phase
	body.position = out * r + Vector3.UP * (height + 0.14 * sin(dip) + 0.04 * sin(t * 7.1 + phase))
	body.rotation.y = atan2(-direction.x, -direction.z)
	pose(body, kind, t + phase, 1.0, -0.23 - 0.13 * sin(sway), 0.19 * cos(dip))


func _refresh() -> void:
	_day = Session.clock.day
	_seen = Session.garden.market.butterflies
	for body in _flight:
		body.queue_free()
	_flight.clear()
	_kinds.clear()
	# Rotate a full sanctuary through small groups, keeping flight paths clear.
	for offset in SPECIES.IDS.size():
		var i := (offset + 5 * (_day - 1)) % SPECIES.IDS.size()
		if _seen & (1 << i):
			_flight.append(butterfly(self, i))
			_kinds.append(kind_of(i))
			if _flight.size() == 6:
				break


func _process(delta: float) -> void:
	if not Session.is_active():
		return
	var camera := get_viewport().get_camera_3d()
	visible = SPECIES.flying(Session.clock.hour) and (not camera or camera.global_position.distance_squared_to(global_position) < 625.0)
	if not visible:
		return
	if _day != Session.clock.day or _seen != Session.garden.market.butterflies:
		_refresh()
	if not Settings.less_motion:
		_time += delta
	for i in _flight.size():
		circle(_flight[i], _kinds[i], _time, i * TAU / _flight.size(), 0.99, 1.03 + 0.31 * (i % 3))
