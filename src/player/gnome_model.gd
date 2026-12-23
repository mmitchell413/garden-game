class_name GnomeModel
extends Node3D
## Modular character with shared painted meshes. Faces -Z, feet at the origin.

const FACE := preload("res://assets/models/gnome_face.glb")
const HAIR := preload("res://assets/models/gnome_hair.glb")
const BRAIDS := preload("res://assets/models/gnome_braids.glb")
const BEARD := preload("res://assets/models/gnome_beard.glb")
const COAT := preload("res://assets/models/gnome_coat.glb")
const BELT := preload("res://assets/models/gnome_belt.glb")
const LEG := preload("res://assets/models/gnome_leg.glb")
# Order matches GnomeProfile.HAT_COLORS.
const HATS: Array[PackedScene] = [
	preload("res://assets/models/gnome_hat_0.glb"),
	preload("res://assets/models/gnome_hat_1.glb"),
	preload("res://assets/models/gnome_hat_2.glb"),
	preload("res://assets/models/gnome_hat_3.glb"),
]
const WAVE_SECONDS := 1.8
const STRIDE := 5.2
const SWING_SECONDS := 0.4

var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _gloves: Array[MeshInstance3D] = []
var _torso: Node3D
var _head: Node3D
var _stride := 0.0
var _swing := 0.0
var _wave_left := 0.0
var _tool := -1
var _held: ToolModel
var _swing_left := 0.0


## Players choose a hat and coat by number. Neighbors also bring colors of their own, and
## "hair", which is beard, braids or bun.
func dress(profile: Dictionary) -> void:
	for child in get_children():
		child.free()
	_legs.clear()
	_arms.clear()
	_gloves.clear()
	_tool = -1
	_held = null
	_torso = Node3D.new()
	_head = Node3D.new()
	add_child(_torso)
	_torso.add_child(_head)
	var hat_shape := int(profile["hat"])
	var hat := Color(profile["hat_color"]) if profile.has("hat_color") else GnomeProfile.HAT_COLORS[hat_shape]
	var coat := Color(profile["coat_color"]) if profile.has("coat_color") else GnomeProfile.COAT_COLORS[profile["coat"]]
	var hair_color := Color(profile["hair_color"]) if profile.has("hair_color") else Palette.CREAM
	var hair: String = profile.get("hair", "beard")

	for side: float in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.11 * side, 0.3, 0.0)
		add_child(leg)
		GardenKit.part(leg, LEG, GardenKit.Finish.LEATHER, Color.WHITE, Vector3.ZERO, Vector3(0, -6 * side, 0))
		_legs.append(leg)

	var jacket := GardenKit.part(_torso, COAT, GardenKit.Finish.WOOL, coat.lightened(0.045))
	jacket.set_instance_shader_parameter("flutter", 1.0)
	GardenKit.part(_torso, BELT, GardenKit.Finish.LEATHER, Color.WHITE)

	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(0.224 * side, 0.65, 0.0)
		arm.rotation.z = 0.35 * side
		_torso.add_child(arm)
		GardenKit.part(arm, GardenKit.SLEEVE, GardenKit.Finish.WOOL, coat.lightened(0.1),
			Vector3(0, -0.27, 0), Vector3(-90, 0, 0), Vector3(1.25, 1.25, 1.0))
		var glove := GardenKit.part(arm, GardenKit.GRIP, GardenKit.Finish.LEATHER, Color.WHITE,
			Vector3(-0.023 * side, -0.313, -0.01), Vector3.ZERO, Vector3(1.3 * side, 1.3, 1.3))
		_gloves.append(glove)
		_arms.append(arm)

	_head.position.y = 0.82
	GardenKit.part(_head, FACE, GardenKit.Finish.SKIN, Color.WHITE)
	GardenKit.part(_head, HAIR, GardenKit.Finish.HAIR, hair_color)
	if hair == "beard":
		GardenKit.part(_head, BEARD, GardenKit.Finish.HAIR, hair_color)
	elif hair == "braids":
		GardenKit.part(_head, BRAIDS, GardenKit.Finish.HAIR, hair_color)
		for side: float in [-1.0, 1.0]:
			Paint.part(_head, Paint.ball(0.032), Palette.BUTTER,
				Vector3(0.203 * side, -0.323, -0.205), Vector3.ZERO, Vector3(1, 0.48, 1))
	else:
		Paint.part(_head, Paint.ball(0.11), hair_color, Vector3(0.0, 0.044, 0.24))

	GardenKit.part(_head, HATS[hat_shape], GardenKit.Finish.FELT, hat)
	if hat_shape == 1:
		Paint.part(_head, Paint.ball(0.053), Palette.CREAM, Vector3(0.36, 0.154, 0.038))
	elif hat_shape == 2:
		Paint.part(_head, Paint.tube(0.24, 0.226, 0.047, 24), Palette.LINEN, Vector3(0, 0.268, 0))
	Paint.shelter(self)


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
	if tool in [Garden.Tool.CAN, Garden.Tool.BASKET]:
		_held.basis = _arms[1].basis.inverse()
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
	_arms[0].basis = Basis.from_euler(Vector3(-step * 0.7, 0, -0.35))
	_swing_left = maxf(_swing_left - delta, 0.0)
	# An arm with a tool in hand swings less and reaches forward to work.
	var swing := sin(PI * _swing_left / SWING_SECONDS)
	var reach := step * (0.7 if _held == null else 0.25) + (0.0 if _held == null else 0.35)
	reach += swing
	if _tool in [Garden.Tool.CAN, Garden.Tool.BASKET]:
		reach += 0.28 - 0.12 * swing
	_torso.position.y = absf(cos(_stride)) * 0.035 * _swing
	_torso.rotation.z = sin(_stride) * 0.05 * _swing
	_head.rotation.z = 0.0
	_head.rotation.x = clampf(look_pitch, -0.6, 0.6) * 0.7
	_wave_left = maxf(_wave_left - delta, 0.0)
	var raised := smoothstep(0.0, 0.25, _wave_left) * smoothstep(0.0, 0.25, WAVE_SECONDS - _wave_left)
	if _wave_left <= 0.0:
		raised = 0.0
	var wave_angle := lerpf(0.35, 2.7 + sin(_wave_left * 14.0) * 0.3, raised)
	_arms[1].basis = Basis.from_euler(Vector3(reach, 0, wave_angle))
	if _tool == Garden.Tool.CAN:
		_pour(swing * (1.0 - raised))
	elif _tool == Garden.Tool.BASKET:
		_held.basis = _arms[1].basis.inverse()
	elif _tool == Garden.Tool.SHEARS:
		_held.snip(swing)
	# The wool stretches with the reach. Keep the leather gloves the same size.
	for i in _arms.size():
		_gloves[i].scale.y = 1.3 / _arms[i].scale.y


## Keep the handle in the right glove and bring the left glove to the side
## of the tin. Solve in torso space so this also works in menu previews.
func _pour(amount: float) -> void:
	var lift := smoothstep(0.0, 1.0, amount)
	var right := _arms[1]
	var left := _arms[0]
	var grip := Vector3(0.115, 0.68, -0.448)
	_reach(right, grip, lift)
	_reach(left, grip + Basis(Vector3.RIGHT, -0.76) * Vector3(-0.164, -0.17, -0.064), lift)
	_held.position = Vector3(0, -0.33, -0.04).lerp(Vector3(0, -0.32, 0), lift)
	_held.basis = right.basis.inverse() * Basis(Vector3.RIGHT, -0.76 * amount)
	_head.rotation.x = lerpf(_head.rotation.x, -0.235, lift)
	_head.rotation.z = 0.11 * lift


func _reach(arm: Node3D, target: Vector3, weight: float) -> void:
	var offset := target - arm.position
	var aim := Quaternion(Vector3.DOWN, offset.normalized())
	var turn := arm.basis.get_rotation_quaternion().slerp(aim, weight)
	arm.basis = Basis(turn) * Basis.from_scale(Vector3(1, lerpf(1, offset.length() / 0.32, weight), 1))


func watering_can() -> ToolModel:
	return _held if _tool == Garden.Tool.CAN else null
