class_name MovingDecor
extends Node3D
## The parts of a decoration that move: a gate that opens for gnomes, blades that turn in the
## wind, the shadow on a sundial, water that wells up, a chair that rocks, a cap that springs,
## bells and baskets that sway, smoke from a stove and leaves that come and go with the seasons.
##
## Everybody sees these for themselves, worked out from where the gnomes are and the weather.

const PART := "res://assets/models/structures/%s.glb"
const MOVES: Array[String] = ["garden_gate", "whirligig", "sundial", "bubble_stone", "rocking_chair", "toadstool_seat",
	"swing_seat", "hanging_basket", "wind_bells", "frog_spout", "clay_stove", "willow_tunnel", "wishing_well",
	"shell_chime", "bamboo_tipper", "peapod_seesaw", "pinecone_skittles", "twig_washline", "boot_scraper", "tall_clock", "shepherd_lantern",
	"log_gate", "iron_gate", "driftwood_gate", "bamboo_gate", "stone_gate"]
## The middle of the face of the tall clock, and where its pendulum hangs. It swings once a second
## each way.
const DIAL := Vector3(0.0, 1.36, 0.147)
const PENDULUM := Vector3(0.0, 1.12, 0.06)
const PENDULUM_ANGLE := 0.09
const AXLE_HEIGHT := Vector3(0, 0.42, 0)
## How close a gnome comes before the gate opens, and how far it swings.
const GATE_REACH := 1.5
const GATE_ANGLE := 1.62
const GATE_EASE := 5.0
const HINGE := Vector3(-0.62, 0.0, 0.0)
const HUB := Vector3(0.0, 1.25, 0.12)
## Turns a second for each unit of wind.
const SPIN := 0.55
const DIAL_HEIGHT := 0.745
## No shadow worth reading below this share of sunlight.
const SUNNY_DARKNESS := 0.35
## The rockers are part of a circle this big, and swing this far while somebody sits.
const ROCKER := 1.1
const ROCK_ANGLE := 0.075
const ROCK_SPEED := 2.3
## Seconds in which an empty chair comes to rest.
const ROCK_FADE := 4.5
## A seat that moves less than this share of its full swing makes no sound.
const CREAKS := 0.45
const RIPPLES := 3
const RIPPLE_SECONDS := 2.6
const WATER_TOP := 0.665
## The beam a swing hangs from, and how far it swings: a little in the wind, more with a gnome.
const BEAM := Vector3(0.0, 1.5, 0.0)
const BREEZE_ANGLE := 0.022
const SWING_ANGLE := 0.1
const SWING_SPEED := 1.9
const HOOK := Vector3(0.33, 1.42, 0.0)
const BELLS: Array[Vector3] = [Vector3(-0.24, 1.23, 0.0), Vector3(-0.075, 1.23, 0.0), Vector3(0.09, 1.23, 0.0), Vector3(0.24, 1.23, 0.0)]
## Seconds between clinks when the air is nearly still. Wind makes them come sooner.
const CLINK_SECONDS := 9.0
const CLINK_REACH := 9.0
const MOUTH := Vector3(0.0, 0.497, 0.025)
const SPLASH := Vector3(0.0, 0.124, 0.215)
const CHIMNEY := Vector3(0.0, 1.16, 0.0)
## Smoke rises once it is this dark, as fires are lit.
const SMOKY := 0.2
## Season -> the leaves of a willow tunnel. It is bare in winter.
const LEAVES: Dictionary[int, String] = {0: "spring", 1: "summer", 2: "autumn"}
const DRIP_SECONDS := 11.0
const DRIP_REACH := 3.6

const CROOK := Vector3(0.275, 1.24, 0.0)
const RATTLE_SECONDS := 7.0
## The axle of a bamboo tipper, the spout that fills it, its pool, and how it is tilted while it
## fills and while it pours.
const AXLE := Vector3(-0.02, 0.4, 0.0)
const SPOUT := Vector3(0.155, 0.735, 0.0)
const POOL := 0.086
const FILLING := 0.5
const POURING := -0.62
const TIPPER_SECONDS := 9.0
## Shares of that time at which it tips over, is empty, and is back on its stone.
const TIPS := 0.74
const EMPTIES := 0.9
const KNOCKS := 0.95
const KNOCK_REACH := 8.0

## Piece id -> how a seat has moved from where it rests, for the gnome on it.
static var _sways: Dictionary[int, Transform3D] = {}
static var _leaf_paint: ShaderMaterial

var _id := 0
var _kind: PieceKind
var _part: MeshInstance3D
var _open := 0.0
var _is_opening := false
var _turns := 0
var _swing := 0.0
var _time := 0.0
var _ripples: Array[MeshInstance3D] = []
var _bells: Array[MeshInstance3D] = []
var _until_sound := 3.0
var _pour: MeshInstance3D
var _has_knocked := true
var _leaves_of := -1
var _smoke: CPUParticles3D
var _drops: CPUParticles3D
var _pea: MeshInstance3D
var _pins: Array[MeshInstance3D] = []
var _handle: MeshInstance3D
var _hedgehog: MeshInstance3D
var _hands: Array[MeshInstance3D] = []
var _game: GamePieces
var _toy: PropMotion
static var _idle_lane := Skittles.new()


static func moves(kind: PieceKind) -> bool:
	return kind.id in MOVES or kind.id in Minigame.KINDS or kind.base in SetDecor.KINDS or kind.base in WaterDecor.FEATURES or kind.base in SeasonDecor.THINGS or kind.base in SignDecor.SIGNS


## Whichever of these looks after the moving parts of this kind.
static func create(kind: PieceKind) -> MovingDecor:
	if kind.base in WaterDecor.FEATURES:
		return WaterDecor.new()
	if kind.base in SeasonDecor.THINGS:
		return SeasonDecor.new()
	if kind.base in SignDecor.SIGNS:
		return SignDecor.new()
	return SetDecor.new() if kind.base in SetDecor.KINDS else MovingDecor.new()


static func sway_of(piece: int) -> Transform3D:
	return _sways.get(piece, Transform3D.IDENTITY)


## A chair that has rolled along the floor on its rockers.
static func rocked(angle: float) -> Transform3D:
	var middle := Vector3.UP * ROCKER
	return Transform3D(Basis(Vector3.RIGHT, angle), middle + Vector3.BACK * ROCKER * angle) * Transform3D(Basis.IDENTITY, -middle)


## A seat that swings from a beam above it.
static func swung(angle: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, BEAM) * Transform3D(Basis(Vector3.RIGHT, angle), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -BEAM)


## Previews have no id, and keep still.
func setup(id: int, piece: Dictionary) -> void:
	_id = id
	_kind = PieceKind.find(piece["kind"])
	_time = id * 1.7
	if _kind.id in PlayProp.KINDS:
		_toy = PropMotion.new(self, id, _kind.id)
	elif _kind.id in Minigame.KINDS:
		_game = GamePieces.new(self, id, _kind.id)
	match _kind.id:
		"twig_washline":
			_part = _add("line_washing", Vector3.UP * 0.416)
		"tall_clock":
			_part = _add("clock_pendulum", PENDULUM)
			_hands = [_add("clock_hour_hand", DIAL), _add("clock_minute_hand", DIAL)]
		"boot_scraper":
			_part = _add("boot_brush", Vector3.UP * 0.07)
		"peapod_seesaw":
			_part = _add("seesaw_plank", AXLE_HEIGHT)
			_pea = _add("seesaw_pea", Vector3.UP * 0.237, _part)
		"pinecone_skittles":
			_part = _add("skittles_ball", Skittles.ball_at(0, 0))
			_handle = _add("skittles_handle", Vector3(-0.686, 0.35, 1.32))
			_hedgehog = _add("cone_hedgehog", Vector3(0, 0.22, -1.28))
			_hedgehog.scale = Vector3.ONE * 0.78
			for i in Skittles.GROOVES.size():
				_pins.append(_add("skittles_pin", Skittles.pin_at(i)))
		"garden_gate", "log_gate", "iron_gate", "driftwood_gate", "bamboo_gate", "stone_gate":
			_part = _add(_kind.id + "_leaf", HINGE)
		"whirligig":
			_part = _add("whirligig_blades", HUB)
		"sundial":
			# The dial is laid out for the sun, so it keeps its bearing however the foot is turned.
			var dial := Node3D.new()
			dial.rotation.y = -float(piece["turn"])
			add_child(dial)
			_part = _add("sundial_plate", Vector3.UP * DIAL_HEIGHT, dial)
			_part = _add("sundial_shadow", Vector3.UP * (DIAL_HEIGHT + 0.012), dial)
			_part.material_override = Paint.toon(Color("5d5a5c"))
			_part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"bubble_stone":
			_make_water()
		"swing_seat":
			_part = _add("swing_seat_bench", BEAM)
		"hanging_basket":
			_part = _add("hanging_basket_pot", HOOK)
		"shepherd_lantern":
			_part = _add("shepherd_lantern_hung", PieceModel.CROOK)
		"wind_bells":
			for i in BELLS.size():
				_bells.append(_add("wind_bell_%d" % i, BELLS[i]))
		"shell_chime":
			_part = _add("shell_chime_strings", CROOK)
		"bamboo_tipper":
			_make_tipper()
		"frog_spout":
			_make_spout()
		"clay_stove":
			_make_smoke()
	set_process(id != 0)
	_process(0.0)


func _add(model: String, at: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var part := Paint.part(parent, GardenKit.mesh(load(PART % model)), Color.WHITE, at)
	part.material_override = PieceModel.painted_finish()
	part.set_instance_shader_parameter("thins_out", 1.0)
	return part


func _exit_tree() -> void:
	_sways.erase(_id)


func _process(delta: float) -> void:
	if _toy:
		_toy.update()
		return
	if _game:
		_game.update(delta)
		return
	_time += delta
	match _kind.id:
		"twig_washline":
			_part.rotation.x = 0.12 * _wind() * sin(_time * 2.1) if _id and not Settings.less_motion else 0.0
		"tall_clock":
			_tell_time()
		"boot_scraper":
			_scrub(delta)
		"peapod_seesaw":
			_seesaw(delta)
		"pinecone_skittles":
			_skittles()
		"garden_gate", "log_gate", "iron_gate", "driftwood_gate", "bamboo_gate", "stone_gate":
			var wanted := _wanted_opening() if _id else 0.0
			if wanted != 0.0 and not _is_opening and delta > 0.0:
				Sounds.play_at("gate", global_position + Vector3.UP * 0.6, -3.0)
			_is_opening = wanted != 0.0
			_open = lerpf(_open, wanted, 1.0 - exp(-GATE_EASE * delta))
			_part.rotation.y = _open * GATE_ANGLE
		"whirligig":
			if _id and is_inside_tree() and not global_position.y < -20.0:
				_part.rotation.z -= delta * TAU * SPIN * _wind()
		"sundial":
			_show_hour()
		"bubble_stone":
			_move_water()
		"rocking_chair":
			_rock(delta)
		"swing_seat":
			_swing_seat(delta)
		"hanging_basket":
			_part.rotation = _swayed(_time, 0.0) if _id else Vector3.ZERO
		"shepherd_lantern":
			var sway := _swayed(_time, 0.0) if _id else Vector3.ZERO
			# The eaves nearly touch the crook, so it swings to and fro and hardly sideways.
			_part.rotation = Vector3(sway.x, 0.4 * sway.y, clampf(0.4 * sway.z, -0.08, 0.08))
			for glass in get_parent().get_children():
				if glass.is_in_group(&"swaying_glass"):
					(glass as Node3D).rotation = _part.rotation
		"wind_bells":
			_ring_bells(delta)
		"shell_chime":
			_rattle(delta)
		"bamboo_tipper":
			_tip(delta)
		"frog_spout":
			_move_spout()
		"clay_stove":
			_smoke.emitting = _id != 0 and not Settings.less_motion and SkyRig.darkness(Session.clock.hour) > SMOKY
		"willow_tunnel":
			_dress_tunnel()
		"wishing_well":
			_drip(delta)


## The hands show the hour of the garden, and ten past ten in a picture.
func _tell_time() -> void:
	var hour := Session.clock.hour if _id else 10.15
	_hands[0].rotation.z = -TAU * fposmod(hour / 12.0, 1.0)
	_hands[1].rotation.z = -TAU * fposmod(hour, 1.0)
	_part.rotation.z = PENDULUM_ANGLE * sin(_time * PI) if _id and not Settings.less_motion else 0.0


## Both riders follow the same pivot. A little pea rolls over to the vacant seat.
func _seesaw(delta: float) -> void:
	if not _id:
		return
	var left := Session.seated.values().has(Vector2i(_id, 0))
	var right := Session.seated.values().has(Vector2i(_id, 1))
	var side := float(int(left) - int(right))
	_pea.position.x = move_toward(_pea.position.x, side, 2.0 * delta)
	_pea.position.y = 0.237 + 0.06 * smoothstep(0.42, 0.73, absf(_pea.position.x))
	_swing = move_toward(_swing, 1.0 if left or right else 0.0, delta * 1.6)
	var angle := 0.0 if Settings.less_motion else _swing * (0.184 * sin(_time * 2.25) + side * 0.025)
	_part.rotation.z = angle
	_sways[_id] = Transform3D(_part.basis, AXLE_HEIGHT - _part.basis * AXLE_HEIGHT)


func _skittles() -> void:
	var game: Skittles = Session.lanes.get(_id, _idle_lane)
	var t := game.seconds() if not Settings.less_motion else Skittles.RETURN
	var rolling := game.aim != Skittles.NONE and game.aim != Skittles.RESET and t < Skittles.RETURN
	var targeting := _id != 0 and Session.aiming.x == _id and game.can_play(Session.aiming.y)
	var groove := Session.aiming.y if targeting and Session.aiming.y != Skittles.RESET else 0
	_part.position = Skittles.ball_at(game.aim, t) if rolling else Skittles.ball_at(groove, 0)
	_part.rotation.x = (_part.position.z - Skittles.START) / 0.113
	_handle.rotation.x = 0.24 if targeting and Session.aiming.y == Skittles.RESET else 0.0
	if game.aim == Skittles.RESET and t < 0.48:
		_handle.rotation.x = 0.72 * sin(t * PI / 0.48)
	_hedgehog.visible = game.pins == 0 and t > 1.55
	if _hedgehog.visible:
		# The hedgehog hops over the back rail, gathering each row on its way.
		var along := smoothstep(1.55, Skittles.RETURN, t)
		_hedgehog.position.y = 0.22 + 0.28 * sin(PI * smoothstep(1.55, 2.1, t))
		_hedgehog.position.z = lerpf(-1.33, -0.28, along)
	for i in _pins.size():
		var fall := game.fall(i, t)
		if _id and is_inside_tree() and _pins[i].rotation.x > -0.1 and fall > 0.065 and game.before & (1 << i) and game.busy():
			Sounds.play_at("knock", _pins[i].global_position, -9.0, "Effects", 1.17)
		_pins[i].rotation.x = -PI * 0.5 * fall
		_pins[i].position.y = 0.22 + 0.078 * fall
		_pins[i].visible = not _hedgehog.visible or _pins[i].position.z > _hedgehog.position.z + 0.1


## Away from whoever comes, so it never swings in their face.
func _wanted_opening() -> float:
	var nearest := GATE_REACH
	var way := 0.0
	for gnome: Node3D in get_tree().get_nodes_in_group(&"gnomes"):
		var at := global_transform.affine_inverse() * gnome.global_position
		var distance := Vector2(at.x, at.z).length()
		if absf(at.y) < 1.5 and distance < nearest:
			nearest = distance
			# Once it is open, it stays on that side until everybody is through.
			way = signf(_open) if absf(_open) > 0.2 else signf(at.z)
	return way


func _scrub(delta: float) -> void:
	if not _id or not is_inside_tree():
		return
	var stepped := false
	for gnome: Node3D in get_tree().get_nodes_in_group(&"gnomes"):
		var at := to_local(gnome.global_position)
		if absf(at.x) < 0.33 and absf(at.z) < 0.26 and absf(at.y) < 0.31:
			stepped = true
			break
	_swing = move_toward(_swing, 1.0 if stepped else 0.0, 9.0 * delta)
	_part.scale.y = 1.0 - 0.52 * _swing
	_part.rotation.x = 0.0 if Settings.less_motion else sin(_time * 18) * _swing * 0.42


func _wind() -> float:
	return 0.4 + 1.6 * DayWeather.BREEZE[Session.today().kind] * (0.4 if Settings.less_motion else 1.0)


## The shadow of the pointer, where the real sun would throw it.
func _show_hour() -> void:
	var hour := Session.clock.hour
	var sun := SkyRig.sun_direction(hour)
	_part.visible = _id == 0 or (sun.y > 0.12 and SkyRig.darkness(hour) < SUNNY_DARKNESS and not Session.today().is_wet() and global_position.y > -20.0)
	_part.rotation.y = shadow_angle(sun)
	_part.scale.x = clampf(Vector2(sun.x, sun.z).length() / sun.y * 0.2 / 0.26, 0.55, 1.0) if sun.y > 0.12 else 1.0


## Which way a shadow points, as a turn from the X axis.
static func shadow_angle(sun: Vector3) -> float:
	return atan2(sun.z, -sun.x)


func _rock(delta: float) -> void:
	var is_taken := Session.is_sat_on(_id) if _id else false
	_swing = move_toward(_swing, 1.0, delta) if is_taken else move_toward(_swing, 0.0, delta / ROCK_FADE)
	var angle := 0.0 if Settings.less_motion else sin(_time * ROCK_SPEED) * ROCK_ANGLE * _swing * _swing
	if _id:
		_sways[_id] = rocked(angle)
	(get_parent().get_child(0) as Node3D).transform = rocked(angle)
	_creak("creak", ROCK_SPEED, delta)


## Barely moves in still air, and swings slowly back and forth under a gnome.
func _swing_seat(delta: float) -> void:
	if _id == 0:
		return
	var is_taken := Session.is_sat_on(_id)
	_swing = move_toward(_swing, 1.0, delta * 0.5) if is_taken else move_toward(_swing, 0.0, delta / ROCK_FADE)
	var angle := 0.0
	if not Settings.less_motion:
		angle = sin(_time * SWING_SPEED) * (BREEZE_ANGLE * _air() + SWING_ANGLE * _swing * _swing)
	_sways[_id] = swung(angle)
	_part.rotation.x = angle
	_creak("rope", SWING_SPEED, delta)


## Old wood and rope can be heard once each time a seat has gone forward and back.
func _creak(sound: String, speed: float, delta: float) -> void:
	var turns := floori(_time * speed / TAU)
	if turns != _turns and _id and delta > 0.0 and _swing > CREAKS and not Settings.less_motion and _is_heard(CLINK_REACH):
		Sounds.play_at(sound, global_position + Vector3.UP * 0.5, -5.0, "Nature")
	_turns = turns


## How much hanging things feel of the wind, which does not blow in the cottage.
func _air() -> float:
	return _wind() if is_inside_tree() and global_position.y > -20.0 else 0.15


## Two slow swings that never quite match.
func _swayed(time: float, offset: float) -> Vector3:
	if Settings.less_motion:
		return Vector3.ZERO
	var strength := 0.045 * _air()
	return Vector3(sin(time * 1.7 + offset), 0.35 * sin(time * 0.6 + offset), 0.8 * sin(time * 2.3 + offset * 1.6)) * strength


func _ring_bells(delta: float) -> void:
	if _id == 0:
		return
	for i in _bells.size():
		_bells[i].rotation = _swayed(_time * (1.2 + 0.1 * i), i * 1.9) * 1.5
	_until_sound -= delta * _air()
	if _until_sound <= 0.0:
		_until_sound = CLINK_SECONDS * randf_range(0.5, 1.5)
		if _is_heard(CLINK_REACH):
			Sounds.play_at("clink", global_position + Vector3.UP, -9.0, "Nature")


func _rattle(delta: float) -> void:
	if _id == 0:
		return
	_part.rotation = _swayed(_time * 1.1, 0.0) * 1.6
	_until_sound -= delta * _air()
	if _until_sound <= 0.0:
		_until_sound = RATTLE_SECONDS * randf_range(0.6, 1.5)
		if _is_heard(CLINK_REACH):
			Sounds.play_at("rattle", global_position + Vector3.UP, -8.0, "Nature")


func _make_tipper() -> void:
	_add("bamboo_tipper_pool", Vector3.ZERO)
	_part = _add("bamboo_tipper_arm", AXLE)
	for at: Vector3 in [SPOUT, AXLE]:
		var jet := _add("bamboo_tipper_jet", at)
		jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _pour:
			_ripples.append(_pour)
		_pour = jet
	_ripples.append(_add("bubble_ripple", Vector3(0.27, POOL, 0.0)))


## Fills slowly, tips over, and comes back down on its stone with a knock.
func _tip(delta: float) -> void:
	var share := fposmod(_time / TIPPER_SECONDS, 1.0) if _id and not Settings.less_motion else 0.3
	var over := smoothstep(TIPS, TIPS + 0.045, share) * (1.0 - smoothstep(EMPTIES, KNOCKS, share) ** 2)
	# It sinks a little as it fills, and bounces once on the stone.
	var bounce := 0.05 * sin(PI * clampf((share - KNOCKS) / 0.03, 0.0, 1.0))
	_part.rotation.z = lerpf(FILLING - 0.05 * smoothstep(0.4, TIPS, share), POURING, over) - bounce
	# The water from the spout lands in the open end while that is below it, or in the pool.
	_ripples[0].scale.y = SPOUT.y - (0.5 if over < 0.3 else POOL)
	var mouth := AXLE + Vector3(0.31, -0.03, 0.0).rotated(Vector3.BACK, _part.rotation.z)
	_pour.visible = over > 0.6 and share < EMPTIES
	_pour.position = mouth
	_pour.scale = Vector3(1.0, maxf(mouth.y - POOL, 0.05), 1.0)
	var spread := fposmod(_time * 1.6, 1.0)
	_ripples[1].visible = over > 0.3
	_ripples[1].scale = Vector3(lerpf(0.2, 0.8, spread), 0.8 * (1.0 - spread) + 0.05, lerpf(0.2, 0.8, spread))
	if share < TIPS:
		_has_knocked = false
	elif share >= KNOCKS and not _has_knocked:
		_has_knocked = true
		if delta > 0.0 and _is_heard(KNOCK_REACH):
			Sounds.play_at("tock", global_position + Vector3.UP * 0.2, -4.0, "Nature")


## Now and then a drop falls in the well, a long way down.
func _drip(delta: float) -> void:
	_until_sound -= delta
	if _id and _until_sound <= 0.0:
		_until_sound = DRIP_SECONDS * randf_range(0.6, 1.4)
		if _is_heard(DRIP_REACH):
			Sounds.play_at("drip", global_position + Vector3.UP * 0.4, -5.0, "Nature")


func _is_heard(reach: float) -> bool:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	return camera != null and camera.global_position.distance_to(global_position) < reach + 4.0


## The cap gives under whoever lands on it.
func spring() -> void:
	if _kind.id != "toadstool_seat" or Settings.less_motion:
		return
	var cap := get_parent().get_child(0) as Node3D
	var tween := cap.create_tween()
	tween.tween_property(cap, "scale", Vector3(1.09, 0.8, 1.09), 0.07)
	tween.tween_property(cap, "scale", Vector3.ONE, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _make_water() -> void:
	_part = _add("bubble_water", Vector3.ZERO)
	for i in RIPPLES:
		var ripple := _add("bubble_ripple", Vector3.UP * WATER_TOP)
		_ripples.append(ripple)
	_add_drops(Vector3.UP * (WATER_TOP + 0.06), 14, 0.016, 0.95)


## Little drops that hop up and fall back.
func _add_drops(at: Vector3, count: int, size: float, speed: float) -> void:
	_drops = CPUParticles3D.new()
	var drop := Paint.ball(size)
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = Paint.toon(Color("cfe9ec"))
	_drops.mesh = drop
	_drops.amount = count
	_drops.lifetime = 0.7 * speed / 0.95
	_drops.position = at
	_drops.direction = Vector3.UP
	_drops.spread = 34.0
	_drops.initial_velocity_min = speed * 0.53
	_drops.initial_velocity_max = speed
	_drops.gravity = Vector3.DOWN * 4.2
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drops)
	_drops.emitting = _id != 0


func _make_spout() -> void:
	_add("frog_spout_water", Vector3.ZERO)
	_part = _add("frog_spout_jet", MOUTH)
	for i in RIPPLES:
		_ripples.append(_add("bubble_ripple", SPLASH))
	_add_drops(SPLASH, 8, 0.011, 0.6)


func _move_spout() -> void:
	var is_still := Settings.less_motion or _id == 0
	_drops.emitting = not is_still
	# The jet pulses a little, as if the frog had to catch its breath.
	_part.scale = Vector3(1.0, 1.0, 1.0 if is_still else 1.0 + 0.035 * sin(_time * 5.1) + 0.02 * sin(_time * 8.3))
	for i in _ripples.size():
		var share := fposmod(_time / RIPPLE_SECONDS + float(i) / RIPPLES, 1.0) if not is_still else (i + 0.5) / RIPPLES
		_ripples[i].scale = Vector3(lerpf(0.2, 1.05, share), 0.8 * (1.0 - share) + 0.05, lerpf(0.2, 1.05, share))


## A thin plume, as over a chimney far away.
func _make_smoke() -> void:
	_smoke = CPUParticles3D.new()
	_smoke.position = CHIMNEY
	_smoke.amount = 14
	_smoke.lifetime = 3.4
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * 0.34
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/chimney.gdshader")
	puff.material = paint
	_smoke.mesh = puff
	# The age of each puff reaches the shader through its alpha.
	_smoke.color_ramp = Gradient.new()
	_smoke.color_ramp.colors = PackedColorArray([Color.WHITE, Color.TRANSPARENT])
	_smoke.direction = Vector3(0.2, 1.0, 0.1)
	_smoke.spread = 7.0
	_smoke.gravity = Vector3(0.05, 0.03, 0.0)
	_smoke.initial_velocity_min = 0.24
	_smoke.initial_velocity_max = 0.36
	var growth := Curve.new()
	growth.add_point(Vector2(0.0, 0.3))
	growth.add_point(Vector2(0.4, 0.9))
	growth.add_point(Vector2(1.0, 1.7))
	_smoke.scale_amount_curve = growth
	_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_smoke)


## The willow is alive, so its leaves change with the season.
func _dress_tunnel() -> void:
	var season := GardenCalendar.season_of(Session.clock.day)
	if season == _leaves_of:
		return
	_leaves_of = season
	if _part:
		_part.queue_free()
		_part = null
	if LEAVES.has(season):
		_part = _add("willow_tunnel_" + LEAVES[season], Vector3.ZERO)
		_part.material_override = _leaf_finish()


## The painted finish, but seen from both sides, because gnomes walk below these leaves.
static func _leaf_finish() -> ShaderMaterial:
	if not _leaf_paint:
		var shader := Shader.new()
		# Code without a file needs the full path of what it includes.
		var paint := PieceModel.PAINTED.code.replace("#include \"", "#include \"res://shaders/")
		shader.code = paint.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;")
		_leaf_paint = ShaderMaterial.new()
		_leaf_paint.shader = shader
	return _leaf_paint


func _move_water() -> void:
	var is_still := Settings.less_motion or _id == 0
	_drops.emitting = not is_still
	for i in _ripples.size():
		# Rings run out from the hole and sink as they reach the edge.
		var share := fposmod(_time / RIPPLE_SECONDS + float(i) / RIPPLES, 1.0) if not is_still else (i + 0.5) / RIPPLES
		_ripples[i].scale = Vector3(lerpf(0.25, 1.0, share), 1.0 - 0.7 * share, lerpf(0.25, 1.0, share))
		_ripples[i].position.y = WATER_TOP - 0.05 * share * share
