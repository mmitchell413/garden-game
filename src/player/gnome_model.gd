class_name GnomeModel
extends Node3D
## A placeholder gnome made of simple shapes. Faces -Z, feet at the origin.

const SKIN := Color("e9b391")
const BEARD := Color("f3ede2")
const BOOTS := Color("6b4630")
const TROUSERS := Color("5b5148")
const WAVE_SECONDS := 1.8
const STRIDE := 5.2

var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _torso := Node3D.new()
var _head := Node3D.new()
var _stride := 0.0
var _swing := 0.0
var _wave_left := 0.0


func dress(profile: Dictionary) -> void:
	for child in get_children():
		child.free()
	_legs.clear()
	_arms.clear()
	_torso = Node3D.new()
	_head = Node3D.new()
	add_child(_torso)
	_torso.add_child(_head)
	var hat: Color = GnomeProfile.HAT_COLORS[profile["hat"]]
	var coat: Color = GnomeProfile.COAT_COLORS[profile["coat"]]

	for side: float in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.11 * side, 0.3, 0.0)
		add_child(leg)
		Paint.part(leg, Paint.tube(0.08, 0.09, 0.24, 12), TROUSERS, Vector3(0.0, -0.1, 0.0))
		Paint.part(leg, Paint.ball(0.1), BOOTS, Vector3(0.0, -0.22, -0.05), Vector3.ZERO, Vector3(0.95, 0.8, 1.5))
		_legs.append(leg)

	Paint.part(_torso, Paint.lathe([
		Vector2(0.0, 0.24), Vector2(0.26, 0.24), Vector2(0.29, 0.34), Vector2(0.27, 0.52), Vector2(0.19, 0.72), Vector2(0.0, 0.78),
	], 24), coat)
	Paint.part(_torso, Paint.tube(0.292, 0.29, 0.07, 24), BOOTS, Vector3(0.0, 0.4, 0.0))
	Paint.part(_torso, Paint.box(Vector3(0.11, 0.09, 0.03)), Color("e8b84a"), Vector3(0.0, 0.4, -0.29))

	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(0.21 * side, 0.65, 0.0)
		arm.rotation.z = 0.35 * side
		_torso.add_child(arm)
		Paint.part(arm, Paint.tube(0.065, 0.075, 0.3, 12), coat, Vector3(0.0, -0.13, 0.0))
		Paint.part(arm, Paint.ball(0.075), Color("d8c08a"), Vector3(0.0, -0.31, 0.0))
		_arms.append(arm)

	_head.position.y = 0.78
	Paint.part(_head, Paint.ball(0.19), SKIN, Vector3(0.0, 0.08, 0.0))
	Paint.part(_head, Paint.ball(0.07), SKIN.darkened(0.08), Vector3(0.0, 0.07, -0.2))
	for side: float in [-1.0, 1.0]:
		Paint.part(_head, Paint.ball(0.024), Color("33281f"), Vector3(0.075 * side, 0.12, -0.175))
		Paint.part(_head, Paint.ball(0.05), SKIN, Vector3(0.19 * side, 0.07, 0.0))
		# Moustache.
		Paint.part(_head, Paint.ball(0.065), BEARD, Vector3(0.06 * side, 0.01, -0.19), Vector3(0.0, 0.0, 18.0 * side), Vector3(1.3, 0.6, 0.7))
	var beard := Paint.part(_head, Paint.lathe([
		Vector2(0.0, -0.42), Vector2(0.06, -0.33), Vector2(0.14, -0.16), Vector2(0.175, 0.0), Vector2(0.13, 0.06), Vector2(0.0, 0.07),
	], 20), BEARD, Vector3(0.0, 0.0, -0.09))
	beard.scale = Vector3(1.0, 1.0, 0.75)
	beard.rotation.x = -0.16

	# A tall soft hat with a slouching tip.
	Paint.part(_head, Paint.lathe([
		Vector2(0.0, 0.15), Vector2(0.245, 0.14), Vector2(0.25, 0.2), Vector2(0.19, 0.3), Vector2(0.125, 0.48), Vector2(0.07, 0.64), Vector2(0.0, 0.68),
	], 24), hat)
	Paint.part(_head, Paint.tube(0.09, 0.0, 0.24, 14), hat, Vector3(0.05, 0.7, 0.03), Vector3(12.0, 0.0, -28.0))


## Only the shadow stays, for the player looking out from inside this gnome.
func show_shadow_only() -> void:
	for part: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func wave() -> void:
	_wave_left = WAVE_SECONDS


func animate(delta: float, speed: float, look_pitch: float) -> void:
	if _legs.is_empty():
		return
	_stride += delta * speed * STRIDE
	_swing = lerpf(_swing, clampf(speed / 4.0, 0.0, 1.0), 1.0 - exp(-10.0 * delta))
	var step := sin(_stride) * _swing
	_legs[0].rotation.x = step * 0.8
	_legs[1].rotation.x = -step * 0.8
	_arms[0].rotation.x = -step * 0.7
	_arms[1].rotation.x = step * 0.7
	_torso.position.y = absf(cos(_stride)) * 0.035 * _swing
	_torso.rotation.z = sin(_stride) * 0.05 * _swing
	_head.rotation.x = clampf(look_pitch, -0.6, 0.6) * 0.7
	_wave_left = maxf(_wave_left - delta, 0.0)
	var raised := smoothstep(0.0, 0.25, _wave_left) * smoothstep(0.0, 0.25, WAVE_SECONDS - _wave_left)
	if _wave_left <= 0.0:
		raised = 0.0
	_arms[1].rotation.z = lerpf(0.35, 2.7 + sin(_wave_left * 14.0) * 0.3, raised)
