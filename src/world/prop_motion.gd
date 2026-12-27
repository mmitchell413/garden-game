class_name PropMotion
extends RefCounted
## All travel is measured from the shared cue. No physics bodies are sent over the wire.

var _id: int
var _idle: Minigame
var _parts: Array[MeshInstance3D] = []
var _apples: Array[MeshInstance3D] = []
var _wheel: Array[MeshInstance3D] = []
var _last_turn := -1
var _moving := false


func _init(parent: MovingDecor, id: int, kind: String) -> void:
	_id = id
	_idle = Minigame.new(kind)
	match kind:
		"snail_theatre":
			_parts.append(parent._add("snail_puppet", Vector3(-0.37, 0.98, 0)))
			_parts.append(parent._add("bee_puppet", Vector3(0.37, 1.18, 0)))
			for i in 2:
				_parts.append(parent._add("stage_curtain", Vector3(0, 0, 0.183)))
		"play_stall":
			for tray in PlayProp.PRODUCE:
				_parts.append(parent._add("stall_" + tray, Vector3(-0.58, 0.792, 0)))
		"wooden_scales":
			_parts.append(parent._add("scale_beam", Vector3(0, 0.584, 0.02)))
			for i in 2:
				_parts.append(parent._add("scale_pan", Vector3.ZERO))
			for fruit in PlayProp.FRUIT:
				_parts.append(parent._add("scale_" + fruit, Vector3.ZERO, _parts[2]))
			for i in 3:
				_apples.append(parent._add("scale_apple", Vector3.ZERO, _parts[1]))
			if not id:
				_idle.prop.step = 6
		"mouse_gate":
			_parts.append(parent._add("mouse_gate_leaf", Vector3(-0.24, 0, 0)))
		"matchbox_cart":
			_parts.append(parent._add("match_cart", Vector3(0, 0.14, 0)))
			for x in [-0.14, 0.14]:
				for z in [-0.151, 0.151]:
					var wheel := parent._add("match_wheel", Vector3(x, 0, z), _parts[0])
					if z < 0:
						wheel.rotation.y = PI
					_wheel.append(wheel)


func update() -> void:
	var game: Minigame = Session.games.get(_id, _idle)
	if not _moving and game.serial == _last_turn:
		return
	_last_turn = game.serial
	_moving = game.busy() and not Settings.less_motion
	var t := clampf(game.seconds() / game.prop.duration(game.last), 0, 1) if _moving else 1.0
	var progress := smoothstep(0, 1, t)
	var to_right := progress if game.prop.step else 1.0 - progress
	match game.kind:
		"snail_theatre":
			var closed := to_right if game.last == 1 else float(game.prop.step)
			var width := lerpf(0.204, 0.885, closed)
			for i in 2:
				_parts[i + 2].position.x = -0.881 if i == 0 else 0.881 - width
				_parts[i + 2].scale.x = width / 0.8832
			var bow := sin(PI * t) if game.last == 0 else 0.0
			var fly := sin(PI * t) if game.last == 2 else 0.0
			_parts[0].position = Vector3(-0.37 + 0.06 * bow, 0.98 + 0.068 * bow, 0)
			_parts[0].rotation.z = -0.53 * bow
			_parts[1].position = Vector3(0.37 - 0.2 * fly, 1.18 + 0.12 * fly, 0)
			_parts[1].rotation.z = 0.26 * sin(6.0 * PI * t) * fly
		"play_stall":
			for i in _parts.size():
				_parts[i].visible = i == game.prop.step
				_parts[i].position.y = 0.792 + sin(PI * t) * 0.066
		"wooden_scales":
			_weigh(game.prop, progress, t)
		"mouse_gate":
			_parts[0].rotation.y = -1.5 * to_right
		"matchbox_cart":
			var x := (to_right - 0.5) * 0.71 if _id else 0.0
			_parts[0].position.x = x
			for wheel in _wheel:
				wheel.rotation.z = -x / 0.077 * signf(wheel.position.z)


func _weigh(prop: PlayProp, progress: float, t: float) -> void:
	var count := prop.apples()
	var angle := (count - prop.fruit() - 1) * 0.086
	var before := angle - 0.086 if count else 0.0
	_parts[0].rotation.z = lerpf(before, angle, progress) + sin(TAU * t) * (1.0 - t) * 0.048
	# The chains hang vertically however the beam tilts.
	for i in 2:
		_parts[1 + i].position = _parts[0].transform * Vector3((i * 2 - 1) * 0.372, 0, 0) + Vector3.DOWN * 0.358
	for i in 3:
		_parts[3 + i].visible = i == prop.fruit()
		_apples[i].visible = i < count
		_apples[i].position = Vector3((i - 0.5) * 0.132 if count > 1 and i < 2 else 0, 0.216 if i == 2 else 0.098, 0)
