extends Node3D
## The water surface at the fishing spot is the origin. The rod travels with its owner.
const FLIGHT := 0.4
var _rod_in_hand: Callable
var _rod: ToolModel
var _cork: MeshInstance3D
var _line: MeshInstance3D
var _fish: MeshInstance3D
var _jump := 0.0
var _ring: MeshInstance3D
var _bubbles: Array[MeshInstance3D] = []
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


func build(map: MapData, rod_in_hand: Callable) -> void:
	_rod_in_hand = rod_in_hand
	position = Vector3(map.fish_point.x, MapData.WATER_LEVEL, map.fish_point.y)
	var out := map.pond - map.fish_point
	rotation.y = atan2(out.x, out.y)
	# Follow the player's hands after the first-person pose is set.
	process_priority = 1
	_cork = GardenKit.part(self, preload("res://assets/models/structures/pond_cork.glb"), GardenKit.Finish.JOINERY, Color.WHITE)
	_line = Paint.part(self, Paint.tube(0.005, 0.005, 1.0, 6), Color("fff3c7"))
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring := TorusMesh.new()
	ring.inner_radius = 0.46
	ring.outer_radius = 0.5
	ring.rings = 32
	ring.ring_segments = 6
	_ring = Paint.part(self, ring, Color("d0fff7"), Vector3.UP * 0.024)
	_ring.material_override = Paint.toon(Color("d0fff7"), Color("7de9db"), 0.42)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/fishing_bubble.gdshader")
	var bubble := Paint.ball(0.086)
	for i in 7:
		var bead := Paint.part(self, bubble, Color.WHITE)
		bead.material_override = glass
		bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bubbles.append(bead)
	# The three travelling ripples belong to the story leap, even on a quiet day.
	for i in 3:
		var ripple := Paint.part(self, ring, Color("dafcfa"), Vector3(1.7 - i * 0.8, 0.035, 1.25 - i * 0.24))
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
	Session.garden_replaced.connect(_reset)
	_heard = Session.cork
	_process(0.0)


func _reset() -> void:
	_leap_delay = 0.0
	_until_plop = 0.0
	_fish.hide()
	for bead in _drops:
		bead.hide()


func _on_catch(patch: Dictionary) -> void:
	if patch.get("find") == "splash" or patch.has("leap"):
		_visitor = patch.get("leap", 2)
		_leap_delay = 0.75
	if patch.has("fish"):
		if is_instance_valid(_rod):
			_rod.reel_in()
		_leap_delay = 0.0
		_fish.mesh = GardenKit.mesh(Market.FISH.MODELS[patch.fish.index])
		_fish.show()
		_jump = 0.0
		Sounds.play_at("splash", global_position)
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
			_until_plop = ToolModel.HIT_SECONDS + FLIGHT
		Session.FloatState.BITE:
			Sounds.play_at("bite", _cork.global_position, 2.0)
		Session.FloatState.IDLE:
			_until_plop = 0.0


func _show_point(t: float, bite: bool) -> void:
	_ring.visible = not Session.is_active() or Session.has_fish_point()
	var size := 0.96 + 0.23 * sin(t * 8.0) if bite else 1.28 + 0.15 * sin(t * 3.1)
	_ring.scale = Vector3(size, 0.45, size)
	for i in _bubbles.size():
		var bead := _bubbles[i]
		bead.visible = _ring.visible
		if not bead.visible:
			continue
		# Stagger their rise and pop. A clear centre leaves room for the cork.
		var age := fposmod(t * (0.7 + 0.12 * (i % 3)) + i * 0.43, 1.0)
		var offset := Vector2.from_angle(i * 2.4 + 0.15 * sin(age * TAU)) * (0.19 + 0.07 * (i % 4))
		bead.position = Vector3(offset.x, -0.055 + 0.29 * age, offset.y)
		var swell := smoothstep(0.0, 0.28, age) * (1.0 - smoothstep(0.82, 1.0, age))
		bead.scale = Vector3.ONE * (0.65 + 0.24 * (i % 3)) * maxf(0.01, swell)


func _show_line(t: float, still: bool, bite: bool) -> void:
	_rod = _rod_in_hand.call() if Session.cork != Session.FloatState.IDLE else null
	_cork.visible = _rod != null and _rod.is_visible_in_tree()
	_line.visible = _cork.visible
	if not _cork.visible:
		return
	var tip := to_local(_rod.to_global(ToolModel.ROD_TIP))
	var bob := -0.11 + 0.065 * sin(t * 14) if bite else 0.032 * sin(t * 3)
	var cast := 1.0 if still else clampf(1.0 - _until_plop / FLIGHT, 0.0, 1.0)
	_cork.position = (tip + Vector3.DOWN * 0.48).lerp(Vector3.UP * bob, cast)
	_cork.position.y += 2.45 * cast * (1.0 - cast)
	_cork.rotation.z = 0.72 if bite else 0.0
	var end := _cork.position + _cork.basis.y * 0.28
	_line.position = (tip + end) * 0.5
	var direction := tip - end
	_line.basis = Basis(Quaternion(Vector3.UP, direction.normalized())).scaled_local(Vector3(1, direction.length(), 1))


func _process(delta: float) -> void:
	_hear_cork(delta)
	var still := Settings.less_motion
	var bite := Session.cork == Session.FloatState.BITE
	var t := 0.0 if still else Time.get_ticks_msec() * 0.001
	_show_point(t, bite)
	_show_line(t, still, bite)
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
			Sounds.play_at("splash", global_position)
	if _fish.visible:
		_jump = minf(_jump + delta / 1.15, 1.0)
		var u := 0.5 if still else _jump
		_fish.position = Vector3(1.05 - 2.1 * u, -0.31 + 5.6 * u * (1.0 - u), 0.0)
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
				bead.position = Vector3((0.94 if u < 0.5 else -0.94) + offset.x, height, offset.y)


func _watching() -> bool:
	var eye := get_viewport().get_camera_3d()
	if not eye or eye.global_position.distance_to(global_position) > 10.0:
		return false
	var toward := eye.global_position.direction_to(_ring.global_position + Vector3.UP * 0.6)
	return -eye.global_basis.z.dot(toward) > 0.88
