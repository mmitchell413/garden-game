extends Node3D
## A flight over a wildflower patch or around a player-built refuge.
const SPECIES := preload("res://src/garden/butterflies.gd")
const WINGS := [
	preload("res://assets/models/wildlife/wing_blue.glb"),
	preload("res://assets/models/wildlife/wing_lemon.glb"),
	preload("res://assets/models/wildlife/wing_rose.glb"),
	preload("res://assets/models/wildlife/wing_peacock.glb"),
	preload("res://assets/models/wildlife/wing_copper.glb"),
	preload("res://assets/models/wildlife/wing_snow.glb"),
]
var path := -1
var _bird: Robin
var _flight: Array[MeshInstance3D] = []
var _day := -1
var _seen := -1
var _gathered := false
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
	if path >= 0:
		_flight.append(butterfly(self, SPECIES.species(path, _day)))
		# A release brings the other familiar visitors here until dusk.
		if _gathered:
			for other in 3:
				var guest := SPECIES.species(other, _day)
				if other != path and _seen & (1 << guest):
					_flight.append(butterfly(self, guest))
	else:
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
	var watching := path >= 0 and SPECIES.perching(Session.clock.hour)
	visible = (watching or SPECIES.flying(Session.clock.hour)) and (not camera or camera.global_position.distance_squared_to(global_position) < 625.0)
	if not visible:
		return
	if watching:
		var index := SPECIES.bird(path, Session.clock.day)
		if not _bird or _bird.species != index:
			if _bird:
				_bird.queue_free()
			for body in _flight:
				body.queue_free()
			_flight.clear()
			_day = -1
			_bird = Robin.new()
			_bird.species = index
			_bird.position.y = 0.82
			_bird.rotation.y = PI + path * 2.1
			add_child(_bird)
		_bird.perch(delta)
		return
	if _bird:
		_bird.queue_free()
		_bird = null
	var outing := Session.garden.outing
	var gathered := path >= 0 and Place.here.id == Place.HOME and outing.day == Session.clock.day \
		and outing.id == "wings" and outing.done and outing.variant == path
	if _day != Session.clock.day or _seen != Session.garden.market.butterflies or gathered != _gathered:
		_gathered = gathered
		_refresh()
	if not Settings.less_motion:
		_time += delta
	var t := 0.0 if Settings.less_motion else _time
	for i in _flight.size():
		var body := _flight[i]
		var angle := t * 0.89 + i * TAU / _flight.size() + path
		var radius := 0.84 if path < 0 else (0.54 if _flight.size() > 1 else 0.37)
		var height := 1.03 + 0.31 * (i % 3)
		body.position = Vector3(radius * cos(angle), height + 0.14 * sin(angle * 2.5 + i * 0.73), radius * sin(angle))
		body.rotation.y = PI - angle
		body.rotation.x = -0.26
		body.scale = Vector3.ONE * (1.38 if path >= 0 else 1.0)
		var beat := 0.38 if Settings.less_motion else 0.44 + 0.56 * sin(t * 13.0 + i)
		body.get_child(0).rotation.z = -beat
		body.get_child(1).rotation.z = beat
