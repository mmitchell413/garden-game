class_name GnomeModel
extends Node3D
## A placeholder gnome made of simple shapes. Faces -Z, feet at the origin.

const SKIN := Color("e8b393")
const BEARD := Palette.CREAM
const BOOTS := Palette.WET_SOIL
const TROUSERS := Color("7b4f40")
const GLOVE := Color("cba56f")
const WAVE_SECONDS := 1.8
const STRIDE := 5.2
const SWING_SECONDS := 0.4

var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _torso := Node3D.new()
var _head := Node3D.new()
var _stride := 0.0
var _swing := 0.0
var _wave_left := 0.0
var _tool := -1
var _held: Node3D
var _swing_left := 0.0


## Players choose a hat and coat by number. Neighbors also bring colors of their own, and
## "hair", which is beard, braids or bun.
func dress(profile: Dictionary) -> void:
	for child in get_children():
		child.free()
	_legs.clear()
	_arms.clear()
	_tool = -1
	_held = null
	_torso = Node3D.new()
	_head = Node3D.new()
	add_child(_torso)
	_torso.add_child(_head)
	var hat_shape := int(profile["hat"])
	var hat := Color(profile["hat_color"]) if profile.has("hat_color") else GnomeProfile.HAT_COLORS[hat_shape]
	var coat := Color(profile["coat_color"]) if profile.has("coat_color") else GnomeProfile.COAT_COLORS[profile["coat"]]
	var hair_color := Color(profile["hair_color"]) if profile.has("hair_color") else BEARD
	var hair: String = profile.get("hair", "beard")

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
	Paint.part(_torso, Paint.box(Vector3(0.11, 0.09, 0.03)), Palette.BUTTER, Vector3(0.0, 0.4, -0.29))

	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(0.21 * side, 0.65, 0.0)
		arm.rotation.z = 0.35 * side
		_torso.add_child(arm)
		Paint.part(arm, Paint.tube(0.065, 0.075, 0.3, 12), coat, Vector3(0.0, -0.13, 0.0))
		Paint.part(arm, Paint.ball(0.075), GLOVE, Vector3(0.0, -0.31, 0.0))
		_arms.append(arm)

	_head.position.y = 0.78
	Paint.part(_head, Paint.ball(0.19), SKIN, Vector3(0.0, 0.08, 0.0))
	Paint.part(_head, Paint.ball(0.07), SKIN.darkened(0.08), Vector3(0.0, 0.07, -0.2))
	for side: float in [-1.0, 1.0]:
		Paint.part(_head, Paint.ball(0.024), Palette.BARK_INK, Vector3(0.075 * side, 0.12, -0.175))
		Paint.part(_head, Paint.ball(0.05), SKIN, Vector3(0.19 * side, 0.07, 0.0))
		if hair == "beard":
			# Moustache.
			Paint.part(_head, Paint.ball(0.065), hair_color, Vector3(0.06 * side, 0.01, -0.19), Vector3(0.0, 0.0, 18.0 * side), Vector3(1.3, 0.6, 0.7))
	if hair == "beard":
		_add_beard(hair_color)
	else:
		_add_hair(hair == "braids", hair_color)
	_add_hat(hat_shape, hat)
	Paint.shelter(self)


func _add_beard(color: Color) -> void:
	var beard := Paint.part(_head, Paint.lathe([
		Vector2(0.0, -0.42), Vector2(0.06, -0.33), Vector2(0.14, -0.16), Vector2(0.175, 0.0), Vector2(0.13, 0.06), Vector2(0.0, 0.07),
	], 20), color, Vector3(0.0, 0.0, -0.09))
	beard.scale = Vector3(1.0, 1.0, 0.75)
	beard.rotation.x = -0.16


## Hair under the hat, with two braids over the shoulders or a bun behind, and rosy cheeks.
func _add_hair(has_braids: bool, color: Color) -> void:
	Paint.part(_head, Paint.ball(0.2), color, Vector3(0.0, 0.1, 0.035), Vector3.ZERO, Vector3(1.04, 0.95, 1.0))
	Paint.part(_head, Paint.ball(0.02), SKIN.darkened(0.35), Vector3(0.0, -0.01, -0.182), Vector3.ZERO, Vector3(2.0, 0.6, 0.6))
	for side: float in [-1.0, 1.0]:
		Paint.part(_head, Paint.ball(0.035), Palette.BLOSSOM, Vector3(0.105 * side, 0.045, -0.15))
		if has_braids:
			for i in 5:
				Paint.part(_head, Paint.ball(0.062 - i * 0.004), color, Vector3((0.19 + 0.012 * i) * side, -0.03 - i * 0.075, -0.09 - i * 0.018))
			Paint.part(_head, Paint.ball(0.034), Palette.BUTTER, Vector3(0.245 * side, -0.375, -0.17))
	if not has_braids:
		Paint.part(_head, Paint.ball(0.11), color, Vector3(0.0, 0.06, 0.24))


## Four silhouettes, so friends can be told apart from across the garden.
func _add_hat(shape: int, color: Color) -> void:
	match shape:
		0:  # Tall straight cone.
			_hat_part([Vector2(0.0, 0.14), Vector2(0.245, 0.14), Vector2(0.255, 0.19), Vector2(0.16, 0.46), Vector2(0.03, 0.82), Vector2(0.0, 0.83)], color)
		1:  # Long, flopped to one side.
			_hat_part([Vector2(0.0, 0.14), Vector2(0.245, 0.14), Vector2(0.255, 0.2), Vector2(0.2, 0.36), Vector2(0.13, 0.46), Vector2(0.0, 0.5)], color)
			_hat_bend([Vector3(0.03, 0.42, 0.0), Vector3(0.16, 0.5, 0.02), Vector3(0.29, 0.42, 0.04), Vector3(0.36, 0.26, 0.05), Vector3(0.38, 0.1, 0.05)], 0.13, 0.03, color)
			Paint.part(_head, Paint.ball(0.055), Palette.CREAM, Vector3(0.385, 0.06, 0.05))
		2:  # Short and wide-brimmed.
			_hat_part([Vector2(0.0, 0.13), Vector2(0.42, 0.11), Vector2(0.43, 0.14), Vector2(0.24, 0.19), Vector2(0.2, 0.34), Vector2(0.12, 0.42), Vector2(0.0, 0.44)], color)
			Paint.part(_head, Paint.tube(0.238, 0.222, 0.06, 24), Palette.LINEN, Vector3(0.0, 0.215, 0.0))
		_:  # Curled tip.
			_hat_part([Vector2(0.0, 0.14), Vector2(0.245, 0.14), Vector2(0.255, 0.19), Vector2(0.17, 0.4), Vector2(0.09, 0.58), Vector2(0.0, 0.62)], color)
			_hat_bend([Vector3(0.0, 0.55, 0.0), Vector3(0.0, 0.67, 0.04), Vector3(0.0, 0.73, 0.14), Vector3(0.0, 0.68, 0.23), Vector3(0.0, 0.59, 0.21), Vector3(0.0, 0.59, 0.15)], 0.085, 0.03, color)


func _hat_part(outline: PackedVector2Array, color: Color) -> void:
	Paint.part(_head, Paint.lathe(outline, 24), color)


## A row of shrinking balls along a line reads as one bent tube of felt.
func _hat_bend(line: PackedVector3Array, thick: float, thin: float, color: Color) -> void:
	const STEPS := 5
	var count := (line.size() - 1) * STEPS
	for i in count + 1:
		var segment := mini(i / STEPS, line.size() - 2)
		var at := line[segment].lerp(line[segment + 1], float(i) / STEPS - segment)
		Paint.part(_head, Paint.ball(lerpf(thick, thin, float(i) / count)), color, at)


## Only the shadow stays, for the player looking out from inside this gnome.
func show_shadow_only() -> void:
	for part: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func hold_tool(tool: int) -> void:
	if tool == _tool or _arms.is_empty():
		return
	_tool = tool
	if _held:
		_held.queue_free()
	_held = ToolModel.create(tool as Garden.Tool)
	_held.position = Vector3(0.0, -0.33, -0.04)
	_arms[1].add_child(_held)
	Paint.shelter(_held)


func swing_tool() -> void:
	_swing_left = SWING_SECONDS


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
	_swing_left = maxf(_swing_left - delta, 0.0)
	# An arm with a tool in hand swings less and reaches forward to work.
	_arms[1].rotation.x = step * (0.7 if _held == null else 0.25) + (0.0 if _held == null else 0.35)
	_arms[1].rotation.x += sin(PI * _swing_left / SWING_SECONDS) * 1.0
	_torso.position.y = absf(cos(_stride)) * 0.035 * _swing
	_torso.rotation.z = sin(_stride) * 0.05 * _swing
	_head.rotation.x = clampf(look_pitch, -0.6, 0.6) * 0.7
	_wave_left = maxf(_wave_left - delta, 0.0)
	var raised := smoothstep(0.0, 0.25, _wave_left) * smoothstep(0.0, 0.25, WAVE_SECONDS - _wave_left)
	if _wave_left <= 0.0:
		raised = 0.0
	_arms[1].rotation.z = lerpf(0.35, 2.7 + sin(_wave_left * 14.0) * 0.3, raised)
