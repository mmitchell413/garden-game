extends Node3D
## The rod points along local +Z, out over the water.
const TIP := Vector3(0, 1.375, 2.48)
var _cork: MeshInstance3D
var _line: MeshInstance3D
var _surface := 0.0
var _cast := 0.0
var _fish: MeshInstance3D
var _jump := 0.0
var _ring: MeshInstance3D
var _drops: Array[MeshInstance3D] = []


func build(map: MapData) -> void:
	position = map.on_ground(map.rod)
	var out := map.pond - map.rod
	rotation.y = atan2(out.x, out.y) + 0.39
	_surface = MapData.WATER_LEVEL - position.y
	Paint.part(self, GardenKit.mesh(preload("res://assets/models/structures/pond_rod.glb")), Color.WHITE)
	_cork = Paint.part(self, GardenKit.mesh(preload("res://assets/models/structures/pond_cork.glb")), Color.WHITE)
	_line = Paint.part(self, Paint.tube(0.007, 0.007, 1.0, 6), Color("f5e2ad"))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.46
	ring.outer_radius = 0.5
	ring.rings = 32
	ring.ring_segments = 6
	_ring = Paint.part(self, ring, Color("badfd9"))
	_ring.position = Vector3(0, _surface + 0.04, 3.58)
	var drop := Paint.ball(0.041)
	for i in 6:
		var bead := Paint.part(self, drop, Color("d5ffff"))
		bead.hide()
		_drops.append(bead)
	_fish = MeshInstance3D.new()
	add_child(_fish)
	_fish.material_override = Paint.toon(Color.WHITE)
	_fish.hide()
	Session.garden_changed.connect(_on_catch)
	_process(0.0)


func _on_catch(patch: Dictionary) -> void:
	if patch.has("fish"):
		_fish.mesh = GardenKit.mesh(Market.FISH.MODELS[patch.fish.index])
		_fish.show()
		_jump = 0.0


func _process(delta: float) -> void:
	var still := Settings.less_motion
	var bite := Session.cork == Session.FloatState.BITE
	var idle := Session.cork == Session.FloatState.IDLE
	_cast = 0.0 if idle else minf(1.0, _cast + delta * 2.5)
	var t := 0.0 if still else Time.get_ticks_msec() * 0.001
	_ring.visible = bite
	if bite:
		_ring.scale = Vector3.ONE * (0.86 + 0.24 * sin(t * 6.0))
	var bob := -0.11 + 0.065 * sin(t * 14) if bite else 0.032 * sin(t * 3)
	var rest := TIP + Vector3(0, -0.66, 0)
	var target := Vector3(0, _surface + bob, 3.58)
	_cork.position = rest.lerp(target, 1.0 if still and not idle else _cast)
	_cork.position.y += 1.6 * _cast * (1.0 - _cast) if not still else 0.0
	_cork.rotation.z = 0.72 if bite else 0.0
	var end := _cork.position + _cork.basis.y * 0.28
	_line.position = (TIP + end) * 0.5
	var direction := TIP - end
	_line.rotation.x = atan2(direction.z, direction.y)
	_line.scale.y = direction.length()
	if _fish.visible:
		_jump = minf(_jump + delta / 1.15, 1.0)
		var u := 0.5 if still else _jump
		_fish.position = Vector3(1.05 - 2.1 * u, _surface - 0.31 + 5.6 * u * (1.0 - u), 3.58)
		_fish.rotation.z = atan2(5.6 * (2.0 * u - 1.0), 2.1)
		_fish.visible = _jump < 1.0
		# A short burst at either end of the fish's arc.
		var splash := u / 0.29 if u < 0.5 else (u - 0.73) / 0.27
		for i in _drops.size():
			var bead := _drops[i]
			bead.visible = not still and splash >= 0.0 and splash < 1.0
			if bead.visible:
				var offset := Vector2.from_angle(i * TAU / _drops.size()) * (0.08 + splash * 0.55)
				var height := splash * (1.0 - splash) * (1.1 + 0.55 * (i % 3))
				bead.position = Vector3((0.94 if u < 0.5 else -0.94) + offset.x, _surface + height, 3.58 + offset.y)
