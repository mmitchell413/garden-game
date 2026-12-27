extends Node3D
## Clover faces +Z. The journal reuses the resting model without a flight target.

var _head: Node3D
var _wings: Array[Node3D] = []
var _time := 0.0
var _wing_time := 0.0
var _start := Vector3.ZERO
var _landing := Vector3.INF
var _progress := 1.0
var _duration := 1.0
var _look := 0.0


func _ready() -> void:
	GardenKit.part(self, preload("res://assets/models/wildlife/clover.glb"), GardenKit.Finish.WILDLIFE, Color.WHITE)
	_head = GardenKit.part(self, preload("res://assets/models/wildlife/clover_head.glb"),
		GardenKit.Finish.WILDLIFE, Color.WHITE, Vector3(0, 0.45, 0.06))
	for side in [-1, 1]:
		var shoulder := Node3D.new()
		add_child(shoulder)
		shoulder.position = Vector3(side * 0.156, 0.292, -0.012)
		var wing := GardenKit.part(shoulder, preload("res://assets/models/wildlife/clover_wing.glb"),
			GardenKit.Finish.WILDLIFE, Color.WHITE)
		wing.scale.x = side
		_wings.append(shoulder)
	Paint.shelter(self)


func rest() -> void:
	hide()
	_landing = Vector3.INF


func greet() -> void:
	_look = 1.4


## A bird in flight finishes landing before she stays.
func landing() -> Vector3:
	return _landing


## Probe for a perch to the left of the tools. Keep the bird out of the center of the view.
func _perch(gnome: Gnome, map: MapData, bond: int) -> Vector3:
	var space := get_world_3d().direct_space_state
	var reach := 2.16 - 0.14 * bond
	for side in [-1, 1]:
		var point := gnome.position + gnome.basis * Vector3(side * reach * 0.57, 0, -reach)
		var floor_y := map.height_at(point.x, point.z)
		if floor_y < map.sea or absf(floor_y - gnome.position.y) > 1.6:
			continue
		point.y = floor_y
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			point + Vector3.UP * 3.0, point - Vector3.UP * 0.3, Gnome.WORLD_LAYER))
		if not hit.is_empty():
			if hit.normal.y < 0.75 or hit.position.y > gnome.position.y + 1.2:
				continue
			point.y = hit.position.y
		return point
	return gnome.position + gnome.basis.z * 0.9


func follow(gnome: Gnome, map: MapData, bond: int, delta: float, perch := Vector3.INF, staying := false) -> void:
	_time += delta
	_look = maxf(0.0, _look - delta)
	var distance := position.distance_to(gnome.position)
	var guiding := perch.is_finite()
	var far := position.distance_to(perch) > 12.0 if guiding else distance > 12.0
	if not _landing.is_finite() or far or (staying and _landing != perch):
		_landing = perch if guiding else _perch(gnome, map, bond)
		position = _landing
		_progress = 1.0
		rotation.y = atan2(gnome.position.x - position.x, gnome.position.z - position.z)
		show()
	elif not staying and _progress >= 1.0 and (guiding or distance > 3.15 or distance < 0.72 or _look > 1.3):
		var next := perch if guiding else _perch(gnome, map, bond)
		if next.distance_to(position) > 0.28:
			_start = position
			_landing = next
			_duration = clampf(position.distance_to(next) / 6.8, 0.38, 1.15)
			if guiding and Settings.less_motion:
				_duration *= 1.35
			_progress = 0.0
	var toward := gnome.position - position
	var flap := 0.0
	if _progress < 1.0:
		_progress = minf(_progress + delta / _duration, 1.0)
		var arc := sin(PI * _progress)
		position = _start.lerp(_landing, smoothstep(0.0, 1.0, _progress))
		position.y += arc * (0.22 if Settings.less_motion else minf(1.5, 0.35 + _duration))
		if _progress < 0.72:
			toward = _landing - _start
		_wing_time += delta * (17.0 if Settings.less_motion else 36.0)
		flap = (1.25 + 0.76 * sin(_wing_time)) * minf(1.0, arc * 3.0)
	rotation.y = lerp_angle(rotation.y, atan2(toward.x, toward.z), 1.0 - exp(-9.0 * delta))
	_wings[0].rotation.z = -flap
	_wings[1].rotation.z = flap
	if not Settings.less_motion:
		_head.rotation.y = 0.24 * sin(_time * 2.1)
		_head.rotation.z = 0.13 * sin(_time * 3.0) + 0.25 * minf(_look, 1.0)
		_head.rotation.x = 0.32 * pow(maxf(sin(_time * 2.3), 0.0), 10.0)
