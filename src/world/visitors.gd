extends Node3D
## Decorative visitors. Keep them out of the planting grid, and use the same
## paths on each visit without consuming the gameplay random stream.

const BEE := preload("res://assets/models/wildlife/bee.glb")
const BEE_WING := preload("res://assets/models/wildlife/bee_wing.glb")
const BUTTERFLY := preload("res://assets/models/wildlife/butterfly.glb")
const BUTTERFLY_WING := preload("res://assets/models/wildlife/butterfly_wing.glb")
const SNAIL := preload("res://assets/models/wildlife/snail.glb")

var _fliers: Array[Node3D] = []
var _centers: Array[Vector3] = []
var _snail: MeshInstance3D
var _time := 0.0
var _stone: Vector3


func build(map: MapData, stone: Vector3) -> void:
	var door := (map.door - map.cottage).normalized()
	var anchors: Array[Vector2] = [map.door + door * 1.28 + door.orthogonal() * 1.21,
		map.door + door * 1.37 - door.orthogonal() * 1.57,
		map.pond + Vector2.RIGHT * (map.pond_radius + 0.63), MapData.point_of(map.land["sign"]) + Vector2(0.94, 0.64)]
	for i in anchors.size():
		var bee := i % 2 == 0
		var body := GardenKit.part(self, BEE if bee else BUTTERFLY, GardenKit.Finish.WOOL, Color.WHITE)
		for side: float in [-1.0, 1.0]:
			var wing := GardenKit.part(body, BEE_WING if bee else BUTTERFLY_WING, GardenKit.Finish.WOOL, Color.WHITE)
			wing.position.y = 0.028 if bee else 0.006
			wing.scale.x = side
		_centers.append(map.on_ground(anchors[i]) + Vector3.UP * (0.96 if i < 2 else 0.74))
		_fliers.append(body)
	_snail = GardenKit.part(self, SNAIL, GardenKit.Finish.FELT, Color.WHITE)
	_stone = stone
	_snail.position = stone
	_snail.rotation.y = map.cottage_turn + 1.04
	Paint.shelter(self)
	set_weather(1.0, 0.0, 0.0)


func set_weather(night: float, high: float, falling: float) -> void:
	var flying := night < 0.22 and high > 55.0 and falling < 0.08
	_snail.visible = high > 44.0 and (falling > 0.1 or night > 0.44)
	for body in _fliers:
		body.visible = flying
	set_process(flying or _snail.visible)


func _process(delta: float) -> void:
	if not Settings.less_motion:
		_time += delta
	if _snail.visible:
		var angle := _time * 0.37
		_snail.position = _stone + Vector3(cos(angle), 0.0, sin(angle)) * 0.137
		_snail.rotation.y = PI - angle
		_snail.scale.z = 1.0 + 0.065 * sin(_time * 1.9)
		_snail.rotation.x = 0.035 * sin(_time * 1.9 + 0.6)
		return
	for i in _fliers.size():
		var bee := i % 2 == 0
		var body := _fliers[i]
		var t := _time * (1.2 if bee else 0.78) + 2.2 * i
		# Slow down at each end of the path, hovering over a blossom.
		var arc := t + 0.41 * sin(2.0 * t)
		var flap := sin(t * (16.0 if bee else 9.0))
		var lift := 0.14 * cos(arc * 2.0) + 0.046 * sin(t * 4.0)
		body.position = _centers[i] + Vector3(0.54 * sin(arc), lift, 0.44 * sin(2.0 * arc))
		body.rotation.y = atan2(-0.54 * cos(arc), -0.88 * cos(2.0 * arc))
		body.rotation.z = 0.15 * sin(arc)
		for j in 2:
			var wing := body.get_child(j) as Node3D
			wing.rotation.z = (-1.0 if j == 0 else 1.0) * (0.54 + 0.69 * flap)
