class_name GnomeModel
extends Node3D
## Modular character with shared painted meshes. Faces -Z, feet at the origin.

const HAND := preload("res://assets/models/gnome_hand.glb")
const FACE := preload("res://assets/models/gnome_face.glb")
const BEARD := preload("res://assets/models/gnome_beard.glb")
const LASHES := preload("res://assets/models/clothes/lashes.glb")
const ARM := preload("res://assets/models/clothes/arm.glb")
const GLOVE_CUFF := preload("res://assets/models/clothes/glove_cuff.glb")
const LEG := preload("res://assets/models/clothes/leg.glb")
const FOOT := preload("res://assets/models/clothes/foot.glb")
const WAVE_SECONDS := 1.8
const STROKE_SECONDS := 2.6
const STRIDE := 5.2
# A skirt hangs from the waist, and is this share of its length when its owner sits.
const WAIST := 0.46
const LAP := 0.52
const CROWN_FOOT := 0.15
const CROWN_STRETCH := 1.42
const SWING_SECONDS := ToolModel.SWING_SECONDS

## From the hand to the middle of a lantern in it.
const LANTERN_DROP := Vector3(0.0, -0.2, 0.0)
# Let the cuffs clear the belt when the arms hang at rest.
const REST_SPREAD := 0.49
const SHOULDER := Vector3(0.213, 0.65, 0.0)

## Tops with bones for their sleeves.
static var _tops: Dictionary[PackedScene, ArrayMesh] = {}
## A light to carry in the left hand. It hangs upright and lifts the arm while it is visible.
var lantern: Node3D
var _legs: Array[Node3D] = []
var _skirts: Array[Node3D] = []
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
var _stroke_height := 0.86
var _aside := 0.0
var _wanted := -1
var _tool := -1
var _held: ToolModel
var _swing_left := 0.0
var _stroke := ToolModel.Stroke.new()
var _strike_grip := Vector3.ZERO
var _strike_angles := Vector3.ZERO


## Turns only the head, for a look at somebody in passing.
func look_aside(yaw: float) -> void:
	if _head:
		_aside = lerpf(_aside, yaw, 0.12)
		_head.rotation.y += _aside


## Sorts and wipes with one hand at the height of a counter.
func potter() -> void:
	stroke()
	_stroke_height = 0.56


func is_busy() -> bool:
	return _stroke_left > 0.0


## Takes a profile from GnomeProfile, or as much of one as is known. Neighbors bring colors of
## their own for the hat, coat and hair.
func dress(profile: Dictionary) -> void:
	var held := _tool
	var is_shown := _held != null and _held.visible
	for child in get_children():
		child.free()
	_legs.clear()
	_skirts.clear()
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
	var hat: Dictionary = Garment.hats[int(profile["hat"])]
	var is_bare := Garment.is_bare(int(profile["hat"]))
	var brim := Color.BLACK if is_bare else Color.WHITE
	GardenKit.part(_head, FACE, GardenKit.Finish.SKIN, Color.WHITE).material_override = GardenKit.painted(GardenKit.Finish.SKIN, GnomeProfile.skin_tint(profile), brim)
	if profile.get("gender") == "woman":
		GardenKit.part(_head, LASHES, GardenKit.Finish.HAIR, Color.WHITE)
	var hair: Dictionary = GnomeProfile.hairs[profile.get("hair", "short")]
	for part: Dictionary in hair["parts"]:
		_add_hair(part, profile, brim)
	if profile.get("beard", true):
		GardenKit.part(_head, BEARD, GardenKit.Finish.HAIR, GnomeProfile.hair_color(profile))

	if hat.get("open", false):
		var has_own := is_bare and hair.has("bare_crown")
		for part: Dictionary in hair["bare_crown" if has_own else "crown"]:
			var crown := _add_hair(part, profile, brim)
			if is_bare and not has_own:
				crown.scale.y = CROWN_STRETCH
				crown.position.y = CROWN_FOOT * (1.0 - CROWN_STRETCH)
	for part: Dictionary in hat["parts"]:
		_hang(Garment.model_of(part), Garment.paint(part, Garment.hat_color(profile)), "head").position.y = part.get("lift", 0.0)
	Paint.shelter(self)
	# Whatever was in hand stays there.
	if held >= 0:
		hold_tool(held)
		_held.visible = is_shown


## "brim" is for bare skin, as in the shader.
func _add_hair(part: Dictionary, profile: Dictionary, brim: Color) -> MeshInstance3D:
	var finish: GardenKit.Finish = GardenKit.Finish[String(part.get("finish", "hair")).to_upper()]
	var color := GnomeProfile.skin_tint(profile) if finish == GardenKit.Finish.SKIN else GnomeProfile.hair_color(profile)
	var piece := GardenKit.part(_head, Garment.model_of(part), finish, Color(part["color"]) if part.has("color") else color)
	if finish == GardenKit.Finish.SKIN:
		piece.material_override = GardenKit.painted(finish, color, brim)
	return piece


func _put_on_clothes(profile: Dictionary) -> void:
	var bare := []
	var stockings := Garment.worn(profile, "bottom").is_stocking
	var hidden := {}
	if stockings:
		hidden["sock"] = "bottom"
	if stockings or not "legs" in Garment.worn(profile, "bottom").bares:
		hidden["frill"] = "bottom"
	for slot: String in Garment.slots:
		for mark: String in Garment.worn(profile, slot).hides:
			hidden[mark] = slot
	for slot: String in Garment.slots:
		var piece := Garment.worn(profile, slot)
		bare.append_array(piece.bares)
		var color := Garment.color_of(profile, slot)
		if slot == "top" and profile.has("coat_color"):
			color = Color(profile["coat_color"])
		for part: Dictionary in piece.parts:
			if hidden.keys().any(func(mark: String) -> bool: return part.has(mark) and hidden[mark] != slot):
				continue
			var worn := _hang(Garment.model_of(part), Garment.paint(part, color), part["on"])
			if part.has("skirt"):
				_skirts.append(worn)
	var skin := GardenKit.painted(GardenKit.Finish.SKIN, GnomeProfile.skin_tint(profile))
	if "arms" in bare:
		_hang(ARM, skin, "arms")
		_hang(GLOVE_CUFF, GardenKit.painted(GardenKit.Finish.LEATHER, Color.WHITE), "arms")
	# Ankles show between trousers and sandals too.
	if "legs" in bare or "feet" in bare and not stockings:
		_hang(LEG, skin, "legs")
	if "feet" in bare:
		_hang(FOOT, skin, "legs")


func _hang(model: PackedScene, surface: ShaderMaterial, on: String) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.material_override = surface
	if on == "body":
		piece.mesh = _skinned(model)
		piece.skin = _skin
		piece.skeleton = NodePath("..")
		_rig.add_child(piece)
		piece.set_instance_shader_parameter("flutter", 1.0)
		return piece
	piece.mesh = GardenKit.mesh(model)
	if on in ["torso", "head"]:
		(_torso if on == "torso" else _head).add_child(piece)
		return piece
	var limbs := _arms if on == "arms" else _legs
	for i in 2:
		var worn := piece if i == 1 else piece.duplicate() as MeshInstance3D
		worn.scale.x = -1.0 if i == 0 else 1.0
		if on == "legs":
			worn.rotation_degrees.y = -6.0 * worn.scale.x
		limbs[i].add_child(worn)
	return piece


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
	_stroke = ToolModel.Stroke.new()
	if _held:
		_held.queue_free()
	_held = ToolModel.create(tool)
	_arms[1].add_child(_held)
	_pose_tool(0.0)
	_pose_coat()
	Paint.shelter(_held)


func swing_tool(at := Vector3(0, 0, -1.2)) -> void:
	if ToolModel.EDGES.has(_tool):
		_aim_edge(at)
	_stroke = ToolModel.Stroke.new(_stroke if _swing_left > 0.0 else null)
	_swing_left = SWING_SECONDS


## The brush comes out at once and goes away by itself.
func brush() -> void:
	_brush_left = ToolModel.BRUSH_SECONDS


## Strokes a companion with the free hand.
func stroke() -> void:
	_stroke_height = 0.86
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
	# A skirt gathers on the lap, above the legs.
	_fold_skirts(LAP)
	_head.rotation.y = clampf(look_yaw, -1.1, 1.1)
	if _wave_left <= 0.0:
		for side in 2:
			_arms[side].basis = Basis.from_euler(Vector3(0.72, 0.0, 0.2 * (-1.0 if side == 0 else 1.0)))
			_gloves[side].mesh = GardenKit.mesh(HAND)
		_pose_coat()


func _fold_skirts(share: float) -> void:
	for skirt in _skirts:
		skirt.scale.y = share
		skirt.position.y = WAIST * (1.0 - share)


func animate(delta: float, speed: float, look_pitch: float) -> void:
	if _legs.is_empty():
		return
	_fold_skirts(1.0)
	_stride += delta * speed * STRIDE
	_swing = lerpf(_swing, clampf(speed / 4.0, 0.0, 1.0), 1.0 - exp(-10.0 * delta))
	var step := sin(_stride) * _swing
	_legs[0].rotation.x = step * 0.8
	_legs[1].rotation.x = -step * 0.8
	_arms[0].basis = Basis.from_euler(Vector3(-step * 0.7, 0, -REST_SPREAD))
	if _swing_left > 0.0:
		_swing_left = maxf(_swing_left - delta, 0.0)
		_stroke.sample(_tool, 1.0 - _swing_left / SWING_SECONDS)
	_brush_left = maxf(_brush_left - delta, 0.0)
	# Coil at the waist, then carry the shoulder over the tool. Keep the
	# feet planted and counter-turn the head to watch the work.
	var pour := _stroke.pour if _tool == Garden.Tool.CAN else 0.0
	var chop := _tool == Garden.Tool.PICK or _tool == Garden.Tool.HATCHET
	var load := _stroke.windup if chop else 0.0
	var lean := _stroke.contact + 0.48 * _stroke.follow if ToolModel.EDGES.has(_tool) else 0.0
	var crouch := 0.065 * lean + 0.024 * pour
	var hip := Vector3.UP * 0.31
	var turn := -0.32 if _tool in ToolModel.LONG else 0.25
	_torso.rotation = Vector3(-0.173 * pour - 0.30 * lean + 0.14 * load, turn * lean - 0.2 * load,
		step * 0.05 + 0.064 * pour + 0.085 * load - 0.03 * lean)
	_torso.position = hip - _torso.basis * hip - Vector3.UP * crouch + Vector3.UP * absf(cos(_stride)) * 0.035 * _swing
	_head.rotation.y = -0.78 * _torso.rotation.y
	_head.rotation.z = 0.0
	for leg in _legs:
		leg.rotation.y = 0.0
	_head.rotation.x = clampf(look_pitch, -0.6, 0.6) * 0.7 + 0.15 * lean - 0.14 * load
	_wave_left = maxf(_wave_left - delta, 0.0)
	var raised := smoothstep(0.0, 0.25, _wave_left) * smoothstep(0.0, 0.25, WAVE_SECONDS - _wave_left)
	if _wave_left <= 0.0:
		raised = 0.0
	var wave_angle := lerpf(REST_SPREAD, 2.7 + sin(_wave_left * 14.0) * 0.3, raised)
	if _held:
		# Wave with the free hand, keeping the tool away from the face.
		_arms[0].basis = Basis.from_euler(Vector3(-step * 0.7, 0, -wave_angle))
		_pose_tool(step, raised)
	else:
		_arms[1].basis = Basis.from_euler(Vector3(step * 0.7, 0, wave_angle))
	_stroke_left = maxf(_stroke_left - delta, 0.0)
	if _stroke_left > 0.0 and raised <= 0.0:
		var out := smoothstep(0.0, 0.3, _stroke_left) * smoothstep(0.0, 0.3, STROKE_SECONDS - _stroke_left)
		_reach(_arms[0], Vector3(-0.1, _stroke_height + 0.03 * sin(_stroke_left * 11.0), -0.37 - 0.05 * sin(_stroke_left * 5.5)), out)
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
	if lantern and lantern.visible:
		_arms[0].basis = Basis.from_euler(Vector3(0.95 + 0.05 * step, 0, -0.42))
		lantern.position = _torso.transform * _arms[0].transform * Vector3(0.0, -0.36, 0.0) + LANTERN_DROP
		lantern.rotation = Vector3(0.12 * step, 0, 0.06 * step)
	_pose_coat()


func _pose_tool(step: float, raised := 0.0) -> void:
	var right := _arms[1]
	var left := _arms[0]
	var swing := _stroke.reach
	var reach := 0.78 + step * 0.2
	var pitch := -0.17
	var yaw := 0.12
	var spread := 0.42
	if not _tool in ToolModel.LONG:
		_gloves[0].position = Vector3(0.010, -0.321, -0.004)
		_gloves[0].basis = Basis.from_scale(Vector3(-1.3, 1.3, 1.3))
	if ToolModel.EDGES.has(_tool):
		_pose_blade(step, raised)
		return
	match _tool:
		Garden.Tool.ROD:
			reach += 0.38 + 0.4 * swing
			pitch = 0.36 + _held.reel_lift + 0.84 * _stroke.windup - 0.38 * _stroke.contact - 0.12 * _stroke.follow
			# Angle the shaft across the body to keep the cork in view over the shoulder.
			yaw = 0.24
			spread = 0.24
		Garden.Tool.SHEARS:
			reach += 0.72 * swing
			pitch = 0.04 - 0.18 * swing
			_held.snip(_stroke.snip)
		ToolModel.BRUSH:
			var t := 1.0 - _brush_left / ToolModel.BRUSH_SECONDS
			var dab := ToolModel.brush_dab(t)
			reach += 0.95 * ToolModel.brush_reach(t) + 0.07 * dab
			pitch = 0.1 + 0.34 * dab
			yaw += 0.24 * dab
		Garden.Tool.CAN, Garden.Tool.BASKET:
			spread = 0.72
			reach += 0.18 + 0.42 * swing
			pitch = 0.15 * _stroke.follow
			yaw = 0.0
	right.basis = Basis.from_euler(Vector3(reach, 0, spread))
	if _tool == Garden.Tool.SHEARS:
		_reach(right, Vector3(0.16, 0.62, -0.47), swing)
	elif _tool == Garden.Tool.BASKET:
		var gather := Vector3(0.2, 0.67 - 0.12 * _stroke.contact, -0.43 + 0.1 * _stroke.follow)
		_reach(right, gather, swing)
	elif _tool == Garden.Tool.CAN:
		pitch = -0.67 * _stroke.pour
		var grip := Vector3(0.115, 0.68, -0.448)
		_reach(right, grip, swing)
		_reach(_arms[0], grip + Basis(Vector3.RIGHT, pitch) * Vector3(-0.164, -0.17, -0.064), swing)
		_head.rotation.x = lerpf(_head.rotation.x, -0.163, swing)
		_head.rotation.z = 0.217 * swing
		_gloves[0].basis = Basis.from_scale(Vector3(-1.3, 1.3 / left.scale.y, 1.3))
	# Cancel the sleeve's rotation and stretch at the wrist.
	_held.position = Vector3(0, -0.32, 0)
	_held.basis = right.basis.inverse() * Basis.from_euler(Vector3(pitch, yaw, 0))
	_gloves[1].position = _held.position
	_gloves[1].basis = _held.basis * ToolModel.grip_basis(0.55) * 1.3


## The cutting edge swings on a sphere around the rear glove. Solve its
## height first, then turn towards the mark and reach as far as the arms allow.
func _aim_edge(at: Vector3) -> void:
	var grip := Vector3(0.275, 0.63, 0)
	var bite := 0.035
	match _tool:
		Garden.Tool.SHOVEL:
			grip = Vector3(0.31, 0.74, 0)
			bite = 0.19
		Garden.Tool.HATCHET:
			grip = Vector3(0.22, 0.55, 0)
		Garden.Tool.TROWEL:
			grip = Vector3(0.19, clampf(at.y + 0.24, 0.28, 0.54), 0)
			bite = 0.085
	var edge: Vector3 = ToolModel.EDGES[_tool]
	var drop := clampf(at.y - bite - grip.y, -0.91 * edge.length(), 0.16)
	var span := sqrt(edge.length_squared() - drop * drop)
	var across := clampf(grip.x - at.x, -0.56 * span, 0.56 * span)
	var depth := at.z + sqrt(span * span - across * across)
	grip.z = clampf(depth, -0.34, -0.29) if _tool in ToolModel.LONG else clampf(depth, -0.56, -0.3)
	var pitch := asin(drop / edge.length()) - atan2(edge.y, -edge.z)
	_strike_grip = grip
	_strike_angles = Vector3(pitch, asin(across / span), 0)


func _pose_blade(step: float, raised: float) -> void:
	var shovel := _tool == Garden.Tool.SHOVEL
	var long := _tool in ToolModel.LONG
	var rear := ToolModel.CROSSBAR if shovel else ToolModel.HOE_END if long else Vector3.ZERO
	var rest := Vector3(0.29, 0.54 + 0.035 * step, -0.26)
	var idle := Vector3(-0.12, 1.22, 0)
	if not long:
		rest = Vector3(0.31, 0.44 + 0.04 * step, -0.235)
		idle = Vector3(0.5 if _tool == Garden.Tool.HATCHET else -0.17, 0.12, 0)
	var grip := rest
	var shaft := Basis.from_euler(idle)
	if _swing_left > 0.0:
		var hit := _strike_grip
		var aim := _strike_angles
		var ready: Vector3
		var raised_tool: Vector3
		var finish: Vector3
		var lifted_tool: Vector3
		match _tool:
			Garden.Tool.PICK:
				ready = Vector3(0.26, 0.73, -0.28)
				raised_tool = Vector3(1.09, 0.89, -0.28)
				finish = Vector3(0.24, 0.55, -0.27)
				lifted_tool = aim + Vector3(0.29, 0.26, -0.18)
				aim.x += 0.15 * _stroke.rebound
			Garden.Tool.SHOVEL:
				ready = Vector3(0.33, 0.83, -0.25)
				raised_tool = aim + Vector3(0.21, 0.33, 0.14)
				finish = Vector3(0.24, 0.52, -0.26)
				lifted_tool = Vector3(0.13, 0.76, 0.97)
				hit.y -= 0.15 * _stroke.pry
				aim.x += 0.13 * _stroke.pry
			Garden.Tool.HOE:
				ready = Vector3(0.23, 0.71, -0.27)
				raised_tool = Vector3(0.46, 0.67, -0.11)
				finish = Vector3(0.28, 0.52, -0.13)
				lifted_tool = aim + Vector3(0.14, 0.29, 0)
			Garden.Tool.HATCHET:
				ready = Vector3(0.47, 0.93, -0.21)
				raised_tool = Vector3(1.17, 0.09, -0.46)
				finish = Vector3(0.16, 0.47, -0.39)
				lifted_tool = aim + Vector3(0.17, 0.26, 0.14)
				aim.x += 0.105 * _stroke.rebound
			Garden.Tool.TROWEL:
				ready = Vector3(0.33, 0.63, -0.31)
				raised_tool = Vector3(-0.23, 0.23, 0.3)
				finish = Vector3(0.25, 0.48, -0.4)
				lifted_tool = Vector3(0.12, 0.44, -0.46)
				aim.z -= 0.42 * _stroke.pry
		# The arms turn with the coat. Keep the stroke in the gnome's frame
		# so stooping doesn't drive the blade through the ground a second time.
		grip = _torso.transform.inverse() * _stroke.pose(_torso.transform * rest, ready, hit, finish)
		var angles := _stroke.pose((_torso.basis * shaft).get_euler(), raised_tool, aim, lifted_tool)
		shaft = _torso.basis.inverse() * Basis.from_euler(angles)
	var right := _arms[1]
	var left := _arms[0]
	_reach(right, grip, 1.0)
	_held.basis = right.basis.inverse() * shaft
	_held.position = Vector3(0, -0.32, 0) - _held.basis * rear
	var wrist := Basis(Vector3.UP, PI / 2) if shovel else Basis.IDENTITY
	_gloves[1].basis = _held.basis * wrist * ToolModel.grip_basis(0.55) * 1.3
	_gloves[1].position = Vector3(0, -0.32, 0)
	if not long:
		return
	_reach(left, grip + shaft * (ToolModel.SUPPORT - rear), 1.0 - raised)
	var mirror := Basis.from_scale(Vector3(-1, 1, 1))
	var palm := shaft * mirror * ToolModel.grip_basis(0.55) * mirror
	var turn := palm.slerp(left.basis.orthonormalized(), raised)
	_gloves[0].basis = left.basis.inverse() * turn * mirror * 1.3
	_gloves[0].position = Vector3(0, -0.32, 0)


func _reach(arm: Node3D, target: Vector3, weight: float) -> void:
	var offset := target - arm.position
	var aim := Quaternion(Vector3.DOWN, offset.normalized())
	var turn := arm.basis.get_rotation_quaternion().slerp(aim, weight)
	arm.basis = Basis(turn) * Basis.from_scale(Vector3(1, lerpf(1, offset.length() / 0.32, weight), 1))


func watering_can() -> ToolModel:
	return _held if _tool == Garden.Tool.CAN else null


func fishing_rod() -> ToolModel:
	return _held if _tool == Garden.Tool.ROD else null
