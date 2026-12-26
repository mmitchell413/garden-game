class_name GnomeModel
extends Node3D
## Modular character with shared painted meshes. Faces -Z, feet at the origin.

const HAND := preload("res://assets/models/gnome_hand.glb")
const FACE := preload("res://assets/models/gnome_face.glb")
const HAIR := preload("res://assets/models/gnome_hair.glb")
const BRAIDS := preload("res://assets/models/gnome_braids.glb")
const BUN := preload("res://assets/models/gnome_bun.glb")
const RIBBONS := preload("res://assets/models/gnome_ribbons.glb")
const TASSEL := preload("res://assets/models/gnome_tassel.glb")
const BEARD := preload("res://assets/models/gnome_beard.glb")
const LASHES := preload("res://assets/models/clothes/lashes.glb")
const ARM := preload("res://assets/models/clothes/arm.glb")
const GLOVE_CUFF := preload("res://assets/models/clothes/glove_cuff.glb")
const LEG := preload("res://assets/models/clothes/leg.glb")
const FOOT := preload("res://assets/models/clothes/foot.glb")
# Order matches GnomeProfile.HAT_COLORS.
const HATS: Array[PackedScene] = [
	preload("res://assets/models/gnome_hat_0.glb"),
	preload("res://assets/models/gnome_hat_1.glb"),
	preload("res://assets/models/gnome_hat_2.glb"),
	preload("res://assets/models/gnome_hat_3.glb"),
]
const WAVE_SECONDS := 1.8
const STROKE_SECONDS := 2.6
const STRIDE := 5.2
const SWING_SECONDS := 0.4

# Let the cuffs clear the belt when the arms hang at rest.
const REST_SPREAD := 0.49
const SHOULDER := Vector3(0.213, 0.65, 0.0)

## Tops with bones for their sleeves.
static var _tops: Dictionary[PackedScene, ArrayMesh] = {}
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _gloves: Array[MeshInstance3D] = []
var _rig: Skeleton3D
var _skin: Skin
var _torso: Node3D
var _head: Node3D
var _stride := 0.0
var _swing := 0.0
var _wave_left := 0.0
var _brush_left := 0.0
var _stroke_left := 0.0
var _wanted := -1
var _tool := -1
var _held: ToolModel
var _swing_left := 0.0


## Takes a profile from GnomeProfile, or as much of one as is known. Neighbors bring colors of
## their own for the hat, coat and hair.
func dress(profile: Dictionary) -> void:
	var held := _tool
	var is_shown := _held != null and _held.visible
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

	for side: float in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.11 * side, 0.3, 0.0)
		add_child(leg)
		_legs.append(leg)
		var arm := Node3D.new()
		arm.position = Vector3(SHOULDER.x * side, SHOULDER.y, 0.0)
		arm.rotation.z = REST_SPREAD * side
		_torso.add_child(arm)
		var glove := GardenKit.part(arm, HAND, GardenKit.Finish.LEATHER, Color.WHITE,
			Vector3(-0.010 * side, -0.321, -0.004), Vector3.ZERO, Vector3(1.3 * side, 1.3, 1.3))
		_gloves.append(glove)
		_arms.append(arm)
	_make_rig()
	_put_on_clothes(profile)
	_pose_coat()

	_head.position.y = 0.82
	GardenKit.part(_head, FACE, GardenKit.Finish.SKIN, Color.WHITE)
	if profile.get("gender") == "woman":
		GardenKit.part(_head, LASHES, GardenKit.Finish.HAIR, Color.WHITE)
	var hair_color := Color(profile["hair_color"]) if profile.has("hair_color") else Palette.CREAM
	var hair: String = profile.get("hair", "short")
	GardenKit.part(_head, HAIR, GardenKit.Finish.HAIR, hair_color)
	if profile.get("beard", true):
		GardenKit.part(_head, BEARD, GardenKit.Finish.HAIR, hair_color)
	if hair == "braids":
		GardenKit.part(_head, BRAIDS, GardenKit.Finish.HAIR, hair_color)
		GardenKit.part(_head, RIBBONS, GardenKit.Finish.FELT, Palette.BUTTER)
	elif hair == "bun":
		GardenKit.part(_head, BUN, GardenKit.Finish.HAIR, hair_color)

	var hat_shape := int(profile["hat"])
	var hat := Color(profile["hat_color"]) if profile.has("hat_color") else GnomeProfile.HAT_COLORS[hat_shape]
	GardenKit.part(_head, HATS[hat_shape], GardenKit.Finish.FELT, hat)
	if hat_shape == 1:
		GardenKit.part(_head, TASSEL, GardenKit.Finish.WOOL, Palette.CREAM)
	elif hat_shape == 2:
		Paint.part(_head, Paint.tube(0.24, 0.226, 0.047, 24), Palette.LINEN, Vector3(0, 0.268, 0))
	Paint.shelter(self)
	# Whatever was in hand stays there.
	if held >= 0:
		hold_tool(held)
		_held.visible = is_shown


func _put_on_clothes(profile: Dictionary) -> void:
	var bare := []
	for slot: String in Garment.slots:
		var piece := Garment.worn(profile, slot)
		bare.append_array(piece.bares)
		var color := Garment.color_of(profile, slot)
		if slot == "top" and profile.has("coat_color"):
			color = Color(profile["coat_color"])
		for part: Dictionary in piece.parts:
			_hang(Garment.model_of(part), Garment.paint(part, color), part["on"])
	var skin := GardenKit.painted(GardenKit.Finish.SKIN, Color.WHITE)
	if "arms" in bare:
		_hang(ARM, skin, "arms")
		_hang(GLOVE_CUFF, GardenKit.painted(GardenKit.Finish.LEATHER, Color.WHITE), "arms")
	# Ankles show between trousers and sandals too.
	if "legs" in bare or "feet" in bare:
		_hang(LEG, skin, "legs")
	if "feet" in bare:
		_hang(FOOT, skin, "legs")


func _hang(model: PackedScene, surface: ShaderMaterial, on: String) -> void:
	if on in ["arms", "legs"]:
		var limbs := _arms if on == "arms" else _legs
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			var worn := MeshInstance3D.new()
			worn.mesh = GardenKit.mesh(model)
			worn.material_override = surface
			worn.scale.x = side
			if on == "legs":
				worn.rotation_degrees.y = -6.0 * side
			limbs[i].add_child(worn)
		return
	var piece := MeshInstance3D.new()
	piece.material_override = surface
	if on == "torso":
		piece.mesh = GardenKit.mesh(model)
		_torso.add_child(piece)
		return
	piece.mesh = _skinned(model)
	piece.skin = _skin
	piece.skeleton = NodePath("..")
	_rig.add_child(piece)
	piece.set_instance_shader_parameter("flutter", 1.0)


## A top and its sleeves share one surface. Each arm has a half-turn shoulder bone so
## lifting a hand overhead keeps the roundness of the sleeve at the seam.
static func _skinned(top: PackedScene) -> ArrayMesh:
	if _tops.has(top):
		return _tops[top]
	var arrays := GardenKit.mesh(top).surface_get_arrays(0)
	var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for tag in tags:
		var shoulder := 1 + 2 * roundi(tag.x)
		var bend := clampf(tag.y, 0.0, 1.0) * 2.0
		bones.append_array(PackedInt32Array([0, shoulder, shoulder + 1, 0]))
		weights.append_array(PackedFloat32Array([maxf(1.0 - bend, 0.0), 1.0 - absf(1.0 - bend), maxf(0.0, bend - 1.0), 0.0]))
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	_tops[top] = ArrayMesh.new()
	_tops[top].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _tops[top]


func _make_rig() -> void:
	_rig = Skeleton3D.new()
	_torso.add_child(_rig)
	_skin = Skin.new()
	for i in 5:
		var pivot := Vector3.ZERO
		if i > 0:
			pivot = Vector3(-SHOULDER.x if i <= 2 else SHOULDER.x, SHOULDER.y, 0.0)
		_rig.add_bone(["torso", "left_shoulder", "left_arm", "right_shoulder", "right_arm"][i])
		var rest := Transform3D(Basis.IDENTITY, pivot)
		_rig.set_bone_rest(i, rest)
		_rig.set_bone_pose_position(i, pivot)
		_skin.add_bind(i, rest.affine_inverse())


func _pose_coat() -> void:
	for i in 2:
		var reach := -_arms[i].basis.y
		var swing := Quaternion(Vector3.LEFT if i == 0 else Vector3.RIGHT, reach.normalized())
		var bone := 1 + 2 * i
		_rig.set_bone_pose_rotation(bone, Quaternion.IDENTITY.slerp(swing, 0.5))
		_rig.set_bone_pose_rotation(bone + 1, swing)
		_rig.set_bone_pose_scale(bone + 1, Vector3(reach.length(), 1.0, 1.0))


## Only the shadow stays, for the player looking out from inside this gnome.
func set_shadow_only(only: bool) -> void:
	if only and _held:
		_held.hide()
	for part: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if only else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func show_tool(tool: int, shown: bool) -> void:
	if tool != _wanted:
		# Taking another tool puts the brush away.
		_wanted = tool
		_brush_left = 0.0
	hold_tool(ToolModel.BRUSH if _brush_left > 0.0 else tool)
	_held.visible = shown


func hold_tool(tool: int) -> void:
	if tool == _tool or _arms.is_empty():
		return
	_tool = tool
	# Only wrap the supporting hand around a shaft on two-handed tools.
	_gloves[1].mesh = GardenKit.mesh(GardenKit.GRIP)
	_gloves[0].mesh = GardenKit.mesh(GardenKit.GRIP if tool in ToolModel.LONG else HAND)
	_swing_left = 0.0
	if _held:
		_held.queue_free()
	_held = ToolModel.create(tool)
	_arms[1].add_child(_held)
	_pose_tool(0.0, 0.0)
	_pose_coat()
	Paint.shelter(_held)


func swing_tool() -> void:
	_swing_left = SWING_SECONDS


## The brush comes out at once and goes away by itself.
func brush() -> void:
	_brush_left = ToolModel.BRUSH_SECONDS


## Strokes the cat with the free hand.
func stroke() -> void:
	_stroke_left = STROKE_SECONDS


func wave() -> void:
	_wave_left = WAVE_SECONDS


## On a seat: legs out in front, hands in the lap, and only the head follows the view.
func sit(delta: float, look_pitch: float, look_yaw: float) -> void:
	if _legs.is_empty():
		return
	animate(delta, 0.0, look_pitch)
	for side in 2:
		_legs[side].rotation = Vector3(1.36, 0.0, 0.0)
	_head.rotation.y = clampf(look_yaw, -1.1, 1.1)
	if _wave_left <= 0.0:
		for side in 2:
			_arms[side].basis = Basis.from_euler(Vector3(0.72, 0.0, 0.2 * (-1.0 if side == 0 else 1.0)))
			_gloves[side].mesh = GardenKit.mesh(HAND)
		_pose_coat()


func animate(delta: float, speed: float, look_pitch: float) -> void:
	if _legs.is_empty():
		return
	_stride += delta * speed * STRIDE
	_swing = lerpf(_swing, clampf(speed / 4.0, 0.0, 1.0), 1.0 - exp(-10.0 * delta))
	var step := sin(_stride) * _swing
	_legs[0].rotation.x = step * 0.8
	_legs[1].rotation.x = -step * 0.8
	_arms[0].basis = Basis.from_euler(Vector3(-step * 0.7, 0, -REST_SPREAD))
	_swing_left = maxf(_swing_left - delta, 0.0)
	_brush_left = maxf(_brush_left - delta, 0.0)
	var swing := ToolModel.stroke(1.0 - _swing_left / SWING_SECONDS)
	# Shift weight from the hips as the watering can tips. Keep both feet
	# planted and move the arms, cloth and tool in the same frame.
	var pour := swing if _tool == Garden.Tool.CAN else 0.0
	var dig := swing if _tool in ToolModel.LONG else 0.0
	var crouch := 0.043 * dig + 0.024 * pour
	var hip := Vector3.UP * 0.31
	_torso.rotation = Vector3(-0.173 * pour - 0.164 * dig, -0.068 * dig, sin(_stride) * 0.05 * _swing + 0.064 * pour)
	_torso.position = hip - _torso.basis * hip - Vector3.UP * crouch + Vector3.UP * absf(cos(_stride)) * 0.035 * _swing
	_head.rotation.y = 0.0
	_head.rotation.z = 0.0
	for leg in _legs:
		leg.rotation.y = 0.0
	_head.rotation.x = clampf(look_pitch, -0.6, 0.6) * 0.7
	_wave_left = maxf(_wave_left - delta, 0.0)
	var raised := smoothstep(0.0, 0.25, _wave_left) * smoothstep(0.0, 0.25, WAVE_SECONDS - _wave_left)
	if _wave_left <= 0.0:
		raised = 0.0
	var wave_angle := lerpf(REST_SPREAD, 2.7 + sin(_wave_left * 14.0) * 0.3, raised)
	if _held:
		# Wave with the free hand, keeping the tool away from the face.
		_arms[0].basis = Basis.from_euler(Vector3(-step * 0.7, 0, -wave_angle))
		_pose_tool(step, swing, raised)
	else:
		_arms[1].basis = Basis.from_euler(Vector3(step * 0.7, 0, wave_angle))
	_stroke_left = maxf(_stroke_left - delta, 0.0)
	if _stroke_left > 0.0 and raised <= 0.0:
		var out := smoothstep(0.0, 0.3, _stroke_left) * smoothstep(0.0, 0.3, STROKE_SECONDS - _stroke_left)
		_reach(_arms[0], Vector3(-0.1, 0.86 + 0.03 * sin(_stroke_left * 11.0), -0.37 - 0.05 * sin(_stroke_left * 5.5)), out)
	# Turn an open palm out at the top of the wave. A two-handed tool
	# regains its support grip as the arm returns to the shaft.
	var hand := _gloves[0 if _held else 1]
	if raised > 0.53:
		hand.mesh = GardenKit.mesh(GardenKit.WAVE)
		hand.position = Vector3(0, -0.312, 0)
		hand.basis = Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(-1.18 if _held else 1.18, 1.18, 1.18))
	elif hand.mesh == GardenKit.mesh(GardenKit.WAVE):
		var support := _tool in ToolModel.LONG
		hand.mesh = GardenKit.mesh(GardenKit.GRIP if support else HAND)
		if not _held:
			hand.position = Vector3(-0.010, -0.321, -0.004)
			hand.basis = Basis.IDENTITY * 1.3
	_pose_coat()


func _pose_tool(step: float, swing: float, raised := 0.0) -> void:
	var right := _arms[1]
	var left := _arms[0]
	var reach := 0.78 + step * 0.2
	var pitch := -0.17
	var yaw := 0.12
	var spread := 0.42
	match _tool:
		Garden.Tool.SHOVEL, Garden.Tool.HOE, Garden.Tool.PICK:
			_pose_long_tool(step, swing, raised)
			return
		Garden.Tool.TROWEL:
			reach += 0.4 * swing
			pitch -= 0.79 * swing
		Garden.Tool.HATCHET:
			# Up beside the hat, then down.
			reach += 0.5 * swing
			pitch = 0.5 - 1.25 * swing
		Garden.Tool.SHEARS:
			reach += 0.72 * swing
			pitch = 0.04 - 0.18 * swing
			_held.snip(smoothstep(0.56, 1.0, swing))
		ToolModel.BRUSH:
			var t := 1.0 - _brush_left / ToolModel.BRUSH_SECONDS
			var dab := ToolModel.brush_dab(t)
			reach += 0.95 * ToolModel.brush_reach(t) + 0.07 * dab
			pitch = 0.1 + 0.34 * dab
			yaw += 0.24 * dab
		Garden.Tool.CAN, Garden.Tool.BASKET:
			spread = 0.72
			reach += 0.18 + 0.42 * swing
			pitch = 0.0
			yaw = 0.0
	right.basis = Basis.from_euler(Vector3(reach, 0, spread))
	if _tool == Garden.Tool.CAN:
		pitch = -0.67 * swing
		var grip := Vector3(0.115, 0.68, -0.448)
		_reach(right, grip, swing)
		_reach(_arms[0], grip + Basis(Vector3.RIGHT, pitch) * Vector3(-0.164, -0.17, -0.064), swing)
		_head.rotation.x = lerpf(_head.rotation.x, -0.163, swing)
		_head.rotation.z = 0.217 * swing
	_gloves[0].position = Vector3(0.010, -0.321, -0.004)
	_gloves[0].basis = Basis.from_scale(Vector3(-1.3, 1.3 / left.scale.y, 1.3))
	# Cancel the sleeve's rotation and stretch at the wrist.
	_held.position = Vector3(0, -0.32, 0)
	_held.basis = right.basis.inverse() * Basis.from_euler(Vector3(pitch, yaw, 0))
	_gloves[1].position = _held.position
	_gloves[1].basis = _held.basis * ToolModel.grip_basis(0.55) * 1.3


func _pose_long_tool(step: float, swing: float, raised: float) -> void:
	var shovel := _tool == Garden.Tool.SHOVEL
	var rear := ToolModel.CROSSBAR if shovel else ToolModel.HOE_END
	var grip := Vector3(0.29, 0.54 + 0.035 * step, -0.26)
	grip += Vector3(-0.09, 0.075 * sin(PI * swing), -0.085) * swing
	var pitch := -0.12 - (0.36 if shovel else 0.24) * swing
	var shaft := Basis.from_euler(Vector3(pitch, 1.22 - 0.33 * swing, 0))
	var right := _arms[1]
	var left := _arms[0]
	_reach(right, grip, 1.0)
	_reach(left, grip + shaft * (ToolModel.SUPPORT - rear), 1.0 - raised)
	_held.basis = right.basis.inverse() * shaft
	_held.position = Vector3(0, -0.32, 0) - _held.basis * rear
	var wrist := Basis(Vector3.UP, PI / 2) if shovel else Basis.IDENTITY
	_gloves[1].basis = _held.basis * wrist * ToolModel.grip_basis(0.55) * 1.3
	var mirror := Basis.from_scale(Vector3(-1, 1, 1))
	var palm := shaft * mirror * ToolModel.grip_basis(0.55) * mirror
	var turn := palm.slerp(left.basis.orthonormalized(), raised)
	_gloves[0].basis = left.basis.inverse() * turn * mirror * 1.3
	for glove in _gloves:
		glove.position = Vector3(0, -0.32, 0)


func _reach(arm: Node3D, target: Vector3, weight: float) -> void:
	var offset := target - arm.position
	var aim := Quaternion(Vector3.DOWN, offset.normalized())
	var turn := arm.basis.get_rotation_quaternion().slerp(aim, weight)
	arm.basis = Basis(turn) * Basis.from_scale(Vector3(1, lerpf(1, offset.length() / 0.32, weight), 1))


func watering_can() -> ToolModel:
	return _held if _tool == Garden.Tool.CAN else null
