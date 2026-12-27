extends Node3D
## The rod points along local +Z, out over the water.
const TIP := Vector3(0, 1.375, 2.48)
## Casts a second.
const CAST_SPEED := 2.5
var _cork: MeshInstance3D
var _line: MeshInstance3D
var _surface := 0.0
var _cast := 0.0
var _fish: MeshInstance3D
var _jump := 0.0
var _ring: MeshInstance3D
var _ripples: Array[MeshInstance3D] = []
var _leap_delay := 0.0
var _visitor := 2
var _drops: Array[MeshInstance3D] = []
var _heard := Session.FloatState.IDLE
## Seconds until the cork meets the water.
var _until_plop := 0.0


## Let the fin follow the body's bend a fraction of a beat later.
static func tail_beat(fish: MeshInstance3D, phase: float, strength: float) -> void:
	var bend := Vector2(0.19 * sin(phase), 0.34 * sin(phase - 1.17))
	fish.set_instance_shader_parameter("fish_tail", Vector2.ZERO if Settings.less_motion else bend * strength)


func build(map: MapData) -> void:
	position = map.on_ground(map.rod)
	var out := map.pond - map.rod
	rotation.y = atan2(out.x, out.y) + 0.39
	_surface = MapData.WATER_LEVEL - position.y
	GardenKit.part(self, preload("res://assets/models/structures/pond_rod.glb"), GardenKit.Finish.TOOL, Color.WHITE)
	_cork = GardenKit.part(self, preload("res://assets/models/structures/pond_cork.glb"), GardenKit.Finish.JOINERY, Color.WHITE)
	_line = Paint.part(self, Paint.tube(0.007, 0.007, 1.0, 6), Color("f5e2ad"))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.46
	ring.outer_radius = 0.5
	ring.rings = 32
	ring.ring_segments = 6
	_ring = Paint.part(self, ring, Color("badfd9"))
	_ring.position = Vector3(0, _surface + 0.04, 3.58)
	for i in 3:
		var ripple := Paint.part(self, ring, Color("dafcfa"), Vector3(1.7 - i * 0.8, _surface + 0.055, 4.6 - i * 0.6))
		_ripples.append(ripple)
	var drop := Paint.ball(0.041)
	for i in 6:
		var bead := Paint.part(self, drop, Color("d5ffff"))
		bead.hide()
		_drops.append(bead)
	_fish = MeshInstance3D.new()
	add_child(_fish)
	_fish.material_override = GardenKit.painted(GardenKit.Finish.WILDLIFE, Color.WHITE)
	_fish.hide()
	Session.garden_changed.connect(_on_catch)
	Session.garden_replaced.connect(func() -> void: _leap_delay = 0.0)
	_heard = Session.cork
	_process(0.0)


func _on_catch(patch: Dictionary) -> void:
	if patch.get("find") == "splash" or patch.has("leap"):
		_visitor = patch.get("leap", 2)
		_leap_delay = 0.75
	if patch.has("fish"):
		_leap_delay = 0.0
		_fish.mesh = GardenKit.mesh(Market.FISH.MODELS[patch.fish.index])
		_fish.show()
		_jump = 0.0
		Sounds.play_at("splash", _cork.global_position)
	if patch.has("fish_escaped"):
		Sounds.play_at("plop", _cork.global_position, -2.0)


## The swish of the rod, the cork on the water, and a nibble.
func _hear_cork(delta: float) -> void:
	if _until_plop > 0.0:
		_until_plop -= delta
		if _until_plop <= 0.0:
			Sounds.play_at("plop", _cork.global_position)
	if _heard == Session.cork:
		return
	_heard = Session.cork
	match _heard:
		Session.FloatState.WAITING:
			Sounds.play_at("cast", global_position + Vector3.UP)
			_until_plop = 1.0 / CAST_SPEED
		Session.FloatState.BITE:
			Sounds.play_at("bite", _cork.global_position, 2.0)


func _process(delta: float) -> void:
	_hear_cork(delta)
	var still := Settings.less_motion
	var bite := Session.cork == Session.FloatState.BITE
	var idle := Session.cork == Session.FloatState.IDLE
	_cast = 0.0 if idle else minf(1.0, _cast + delta * CAST_SPEED)
	var t := 0.0 if still else Time.get_ticks_msec() * 0.001
	var opening := Place.here.id == Place.HOME and Session.clock.day == 4 and Session.garden.first_days.enabled
	for i in _ripples.size():
		var ring := _ripples[i]
		ring.visible = (opening and not Session.garden.first_days.splash) or Session.garden.outing.active("rings") or _leap_delay > 0.0
		if ring.visible:
			ring.scale = Vector3.ONE * (0.65 if still else 0.1 + fposmod(t - i * 0.45, 1.6) * 0.65)
	# The approach path faces along the bank. Wait for the player to turn
	# toward the ripples before the one-off leap.
	if _leap_delay > 0.0 and _watching():
		_leap_delay -= delta
		if _leap_delay <= 0.0:
			_fish.mesh = GardenKit.mesh(Market.FISH.MODELS[_visitor])
			_fish.show()
			_jump = 0.0
			Sounds.play_at("cue_discover", global_position, -5.0)
			Sounds.play_at("splash", _cork.global_position)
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
		# Kick hardest on the way out, coast across the apex, then flick
		# the tail as the nose turns down to meet the water.
		tail_beat(_fish, u * TAU * 3.3, 1.0 - 0.61 * sin(PI * u))
		_fish.rotation.x = 0.0 if still else 0.36 * sin(TAU * u)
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


func _watching() -> bool:
	var eye := get_viewport().get_camera_3d()
	if not eye or eye.global_position.distance_to(global_position) > 5.0:
		return false
	var toward := eye.global_position.direction_to(_ring.global_position + Vector3.UP * 0.6)
	return -eye.global_basis.z.dot(toward) > 0.88
