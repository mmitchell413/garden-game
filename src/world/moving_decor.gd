class_name MovingDecor
extends Node3D
## The parts of a decoration that move: a gate that opens for gnomes, blades that turn in the
## wind, the shadow on a sundial, water that wells up, a chair that rocks and a cap that springs.
##
## Everybody sees these for themselves, worked out from where the gnomes are and the weather.

const PART := "res://assets/models/structures/%s.glb"
const MOVES: Array[String] = ["garden_gate", "whirligig", "sundial", "bubble_stone", "rocking_chair", "toadstool_seat"]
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
const RIPPLES := 3
const RIPPLE_SECONDS := 2.6
const WATER_TOP := 0.665

## Piece id -> how far a chair leans at the moment, for the gnome on it.
static var _sways: Dictionary[int, float] = {}

var _id := 0
var _kind: PieceKind
var _part: MeshInstance3D
var _open := 0.0
var _swing := 0.0
var _time := 0.0
var _ripples: Array[MeshInstance3D] = []
var _drops: CPUParticles3D


static func moves(kind: PieceKind) -> bool:
	return kind.id in MOVES


static func sway_of(piece: int) -> float:
	return _sways.get(piece, 0.0)


## A chair that has rolled along the floor on its rockers.
static func rocked(angle: float) -> Transform3D:
	var middle := Vector3.UP * ROCKER
	return Transform3D(Basis(Vector3.RIGHT, angle), middle + Vector3.BACK * ROCKER * angle) * Transform3D(Basis.IDENTITY, -middle)


## Previews have no id, and keep still.
func setup(id: int, piece: Dictionary) -> void:
	_id = id
	_kind = PieceKind.find(piece["kind"])
	_time = id * 1.7
	match _kind.id:
		"garden_gate":
			_part = _add("garden_gate_leaf", HINGE)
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
	_time += delta
	match _kind.id:
		"garden_gate":
			_open = lerpf(_open, _wanted_opening() if _id else 0.0, 1.0 - exp(-GATE_EASE * delta))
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
		_sways[_id] = angle
	(get_parent().get_child(0) as Node3D).transform = rocked(angle)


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
	_drops = CPUParticles3D.new()
	var drop := Paint.ball(0.016)
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = Paint.toon(Color("cfe9ec"))
	_drops.mesh = drop
	_drops.amount = 14
	_drops.lifetime = 0.7
	_drops.position.y = WATER_TOP + 0.06
	_drops.direction = Vector3.UP
	_drops.spread = 34.0
	_drops.initial_velocity_min = 0.5
	_drops.initial_velocity_max = 0.95
	_drops.gravity = Vector3.DOWN * 4.2
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drops)
	_drops.emitting = _id != 0


func _move_water() -> void:
	var is_still := Settings.less_motion or _id == 0
	_drops.emitting = not is_still
	for i in _ripples.size():
		# Rings run out from the hole and sink as they reach the edge.
		var share := fposmod(_time / RIPPLE_SECONDS + float(i) / RIPPLES, 1.0) if not is_still else (i + 0.5) / RIPPLES
		_ripples[i].scale = Vector3(lerpf(0.25, 1.0, share), 1.0 - 0.7 * share, lerpf(0.25, 1.0, share))
		_ripples[i].position.y = WATER_TOP - 0.05 * share * share
