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
var _flight: Array[MeshInstance3D] = []
var _day := -1
var _seen := -1
var _time := 0.0


static func butterfly(parent: Node3D, index: int) -> MeshInstance3D:
	var extra := index - SPECIES.ORIGINAL
	var model: PackedScene = preload("res://assets/models/wildlife/butterfly.glb") if extra < 0 else SPECIES.GUIDE.BUG_BODIES[extra]
	var wings: PackedScene = WINGS[index] if extra < 0 else SPECIES.GUIDE.BUG_WINGS[extra]
	var body := GardenKit.part(parent, model, GardenKit.Finish.WILDLIFE, Color.WHITE)
	for side in [-1, 1]:
		var wing := GardenKit.part(body, wings, GardenKit.Finish.WILDLIFE, Color.WHITE)
		wing.position.y = 0.006 if extra < 10 else (0.028 if extra < 20 else 0.02)
		wing.scale.x = side
		wing.rotation.z = side * 0.32
	return body


func _refresh() -> void:
	_day = Session.clock.day
	_seen = Session.garden.market.butterflies
	for body in _flight:
		body.queue_free()
	_flight.clear()
	# Rotate a full sanctuary through small groups, keeping flight paths clear.
	for offset in SPECIES.IDS.size():
		var i := (offset + 5 * (_day - 1)) % SPECIES.IDS.size()
		if _seen & (1 << i):
			_flight.append(butterfly(self, i))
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
	var t := 0.0 if Settings.less_motion else _time
	for i in _flight.size():
		var body := _flight[i]
		var angle := t * 0.89 + i * TAU / _flight.size()
		var radius := 0.84
		var height := 1.03 + 0.31 * (i % 3)
		body.position = Vector3(radius * cos(angle), height + 0.14 * sin(angle * 2.5 + i * 0.73), radius * sin(angle))
		body.rotation.y = PI - angle
		body.rotation.x = -0.26
		var beat := 0.38 if Settings.less_motion else 0.44 + 0.56 * sin(t * 13.0 + i)
		body.get_child(0).rotation.z = -beat
		body.get_child(1).rotation.z = beat
