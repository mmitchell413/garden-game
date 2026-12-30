class_name Gnome
extends CharacterBody3D
## A gnome in the world. Your own is steered from here, and friends' gnomes glide towards
## the last position the host passed on.

const WALK_SPEED := 3.6
const SKIP_SPEED := 6.2
const JUMP_SPEED := 4.4
const GRAVITY := 12.0
const ACCELERATION := 12.0
const EYE_HEIGHT := 1.0
const MOUSE_SCALE := 0.0022
## Radians a second with the stick pushed all the way.
const STICK_TURN := 2.7
const MAX_PITCH := 1.45
const POSES_PER_SECOND := 15.0
## Resend a still pose this often, so late joiners and lost packets catch up.
const IDLE_POSE_SECONDS := 1.0
const TELEPORT_DISTANCE := 6.0
const WORLD_LAYER := 1
## From the seat down to where the feet would be if it stood.
const SEAT_DROP := 0.3
const SETTLE_SPEED := 9.0
## How far the camera sees: the sea and the mountains are a long way off.
const SIGHT := 520.0
## Anything in this group sends a gnome who lands on it back into the air.
const BOUNCY := &"bouncy"
const SLIDES := &"bark_slides"
const BOUNCE_SPEED := 6.4
## Coming down faster than this can be heard.
const LANDING_SPEED := 2.5
## How far a gnome goes between footfalls.
const STRIDE := 1.15
const DEEP_SNOW := 0.15
const BEACH_WIDTH := 9.0
## Sand reaches this far above the sea, and grass begins higher up.
const SANDY := 1.4
const PATH_HALF := 1.0
## Where the third-person camera sits from the eyes: right, up and back. High enough to see
## the gaps between plants.
const VIEW_ARM := Vector3(1.5, 1.55, 2.68)
## Rooms are too low and too full for the raised view.
const ROOM_ARM := Vector3(1.03, 0.49, 2.46)
## The steepest the raised camera looks down on the eyes, so it never swings over the top.
const MAX_ARM_ANGLE := 1.22
## With less room than this behind the eyes, the view goes to first person.
const CLOSEST_VIEW := 0.7

var peer_id := 1
var is_own := false
var pitch := 0.0
## Only your own gnome has one.
var belt: ToolBelt
var builder: Builder
## Whether this gnome is on a seat, and where its feet were before that.
var is_sitting := false
## How far the view is raised while building.
var lift := 0.0

var _model := GnomeModel.new()
# Tools and proximity checks stay at eye level even when the camera pulls back.
var _eyes: Node3D
var _camera: Camera3D
var _clearance: PhysicsShapeQueryParameters3D
var _outside := false
var _arm_fraction := 1.0
var taking_photo := false
var _name_tag: Label3D
var _target_position := Vector3.ZERO
var _target_yaw := 0.0
var _pose_wait := 0.0
var _since_pose := 0.0
var _last_pose := {}
var _bob := 0.0
var _own_hand: Node3D
var _profile := {}
var _wave_left := 0.0
var _stroke_left := 0.0
var _since_step := 0.0
var _skips_on := false
var _stood_at := Vector3.ZERO
## What it sits on, and where that stood when it sat down.
var _seat_piece := 0
var _seat_pose := Transform3D.IDENTITY


func setup(id: int, profile: Dictionary, own: bool, at: Vector3) -> void:
	peer_id = id
	is_own = own
	name = "Gnome%d" % id
	add_to_group(&"gnomes")
	position = at
	_target_position = at
	# Gnomes walk through each other, so nobody can block a doorway.
	collision_layer = 0
	collision_mask = WORLD_LAYER
	floor_snap_length = 0.3
	add_child(_model)
	_profile = profile
	_model.dress(profile)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.15
	shape.shape = capsule
	shape.position.y = capsule.height / 2.0
	add_child(shape)
	if own:
		_model.set_shadow_only(true)
		_eyes = Node3D.new()
		_eyes.position.y = EYE_HEIGHT
		add_child(_eyes)
		var sphere := SphereShape3D.new()
		sphere.radius = 0.18
		_clearance = PhysicsShapeQueryParameters3D.new()
		_clearance.shape = sphere
		_clearance.collision_mask = WORLD_LAYER
		_camera = Camera3D.new()
		_camera.near = 0.05
		_camera.far = SIGHT
		_camera.fov = Settings.field_of_view
		_eyes.add_child(_camera)
		_camera.make_current()
		_add_own_hand(profile)
		Settings.changed.connect(func() -> void: _camera.fov = Settings.field_of_view)
	else:
		_name_tag = Label3D.new()
		_name_tag.text = profile["name"]
		_name_tag.font = CozyTheme.FONT
		_name_tag.position.y = 1.55 if Garment.is_bare(profile["hat"]) else 1.85
		_name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_name_tag.font_size = 48
		_name_tag.pixel_size = 0.004
		_name_tag.outline_size = 14
		_name_tag.outline_modulate = Color(0.2, 0.15, 0.12, 0.8)
		add_child(_name_tag)


func take_tools(beds: GardenView, built: BuildView, profile: Dictionary) -> void:
	belt = ToolBelt.new()
	_eyes.add_child(belt)
	belt.setup(self, beds, profile)
	builder = Builder.new()
	_eyes.add_child(builder)
	builder.setup(self, belt, built)


## Changes clothes on the spot, if this look is a new one.
func wear(profile: Dictionary) -> void:
	if profile == _profile:
		return
	_profile = profile
	_model.dress(profile)
	if not is_own:
		return
	_model.set_shadow_only(not _outside)
	_own_hand.free()
	_add_own_hand(profile)
	if belt:
		belt.wear(profile)


func watering_can() -> ToolModel:
	return belt.watering_can() if is_own and belt and not _outside else _model.watering_can()


func fishing_rod() -> ToolModel:
	return belt.fishing_rod() if is_own and belt and not _outside else _model.fishing_rod()


func use_rod() -> void:
	# A quick cast can follow a tool swap before the next regular pose update.
	_pose_wait = 0.0
	_share_pose(0.0)
	Session.fish()


func cast_line() -> void:
	if is_own and belt:
		belt.cast_line()
	swing_tool(Garden.Tool.ROD, Vector3.ZERO)


func brush() -> void:
	_model.brush()


func swing_tool(tool: int, at: Vector3) -> void:
	_model.show_tool(tool, not is_sitting and (not is_own or _outside))
	_model.swing_tool(to_local(at))


## Goes there at once, as after a journey.
func stand_at(at: Vector3) -> void:
	if is_sitting:
		# Up first, or the seat keeps hold.
		Session.stand_up()
		is_sitting = false
		_model.transform = Transform3D.IDENTITY
	position = at
	velocity = Vector3.ZERO
	pitch = 0.0
	_target_position = at
	_stood_at = at


func face(yaw: float) -> void:
	rotation.y = yaw
	_target_yaw = yaw


## Reaches out to stroke a companion.
func stroke() -> void:
	_model.stroke()
	_stroke_left = GnomeModel.STROKE_SECONDS


func is_waving() -> bool:
	return _wave_left > 0.0


func wave() -> void:
	_model.wave()
	_wave_left = GnomeModel.WAVE_SECONDS


## Where a friend's gnome should be, as passed on by the host.
func follow_pose(pose: Dictionary) -> void:
	_target_position = pose["position"]
	_target_yaw = pose["yaw"]
	pitch = pose["pitch"]
	_model.show_tool(pose["tool"], not is_sitting)
	if position.distance_to(_target_position) > TELEPORT_DISTANCE:
		position = _target_position


func _unhandled_input(event: InputEvent) -> void:
	if not is_own or Controls.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed("toggle_view") and belt and not belt.is_building and not belt.is_reading:
		if Session.trip.is_empty() and not Session.is_in_bed(peer_id):
			Settings.third_person = not Settings.third_person
			Settings.save()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		_turn(event.screen_relative * MOUSE_SCALE * Settings.mouse_sensitivity)


func _turn(by: Vector2) -> void:
	rotation.y -= by.x
	pitch = clampf(pitch - by.y * (-1.0 if Settings.invert_look else 1.0), -MAX_PITCH, MAX_PITCH)


func _process(delta: float) -> void:
	if not is_own or Controls.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var push := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if push != Vector2.ZERO:
		# Gentle near the middle, for aiming at one plant.
		_turn(push * push.length() * STICK_TURN * Settings.stick_speed * delta)


## Holding the key skips along. On a controller, or by choice, one press does until you stop.
func _is_skipping(wish: Vector2) -> bool:
	if not Settings.skip_toggle and not Controls.is_pad:
		_skips_on = false
		return Input.is_action_pressed("skip_along")
	if wish == Vector2.ZERO:
		_skips_on = false
	elif Input.is_action_just_pressed("skip_along"):
		_skips_on = not _skips_on
	return _skips_on


func _physics_process(delta: float) -> void:
	_match_seat()
	if is_sitting:
		_sit_still(delta)
	elif is_own:
		_steer(delta)
		_share_pose(delta)
	else:
		_glide(delta)


## Session decides who sits where, for everybody at once.
func _match_seat() -> void:
	var place: Vector2i = Session.seated.get(peer_id, Session.NO_SEAT)
	var sits := place != Session.NO_SEAT and (NeighborDay.has_seat(place) or Session.garden.layout.pieces.has(place.x))
	if sits == is_sitting:
		return
	is_sitting = sits
	# Upright again, after a rocking chair too.
	_model.transform = Transform3D.IDENTITY
	if is_sitting:
		_stood_at = position
		_seat_piece = 0
		if not NeighborDay.has_seat(place):
			_seat_piece = place.x
			_seat_pose = BuildView.pose_of(Session.garden.layout.pieces[place.x])
		velocity = Vector3.ZERO
		if is_own:
			rotation.y = _seat().basis.get_euler().y
			pitch = clampf(pitch, -0.35, 0.2)
			Sounds.play("step_wood", -8.0)
	elif is_own:
		position = _stood_at
		if Session.garden.layout.pieces.has(_seat_piece):
			# A friend may have moved the building around it.
			var now := BuildView.pose_of(Session.garden.layout.pieces[_seat_piece])
			if not now.is_equal_approx(_seat_pose):
				position = now * _seat_pose.affine_inverse() * _stood_at


## The seat in the world, without any rocking.
func _seat() -> Transform3D:
	var place: Vector2i = Session.seated[peer_id]
	if NeighborDay.has_seat(place):
		return NeighborDay.seat_pose(place)
	var piece := Session.garden.layout.pieces[place.x]
	return BuildView.pose_of(piece) * DecorSpots.seat_of(PieceKind.find(piece["kind"]), place.y)


## Stays on the seat. The head and the view can turn, while the rest faces the way the seat does.
func _sit_still(delta: float) -> void:
	var seat := _seat()
	var follow := 1.0 - exp(-SETTLE_SPEED * delta)
	position = position.lerp(seat.origin + Vector3.DOWN * SEAT_DROP, follow)
	_target_position = position
	if not is_own:
		rotation.y = lerp_angle(rotation.y, _target_yaw, follow)
	var facing := seat.basis.get_euler().y
	var turned := angle_difference(facing, rotation.y)
	_model.sit(delta, pitch, turned)
	_model.transform = Transform3D(Basis(Vector3.UP, -turned), Vector3.ZERO)
	var sway := MovingDecor.sway_of(Session.seated[peer_id].x)
	if sway != Transform3D.IDENTITY:
		var pose := BuildView.pose_of(Session.garden.layout.pieces[Session.seated[peer_id].x])
		_model.transform = transform.affine_inverse() * pose * sway * pose.affine_inverse() * transform * _model.transform
	if not is_own:
		return
	_eyes.position.y = EYE_HEIGHT
	_eyes.rotation.x = pitch
	_place_camera(delta)
	_move_own_hand(delta)
	_share_pose(delta)
	if Controls.mouse_mode != Input.MOUSE_MODE_CAPTURED or (belt and belt.is_reading):
		return
	if Input.is_action_just_pressed("jump") or Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.5:
		Session.stand_up()


func _steer(delta: float) -> void:
	var wish := Vector2.ZERO
	var is_playing := Controls.mouse_mode == Input.MOUSE_MODE_CAPTURED and not Session.is_in_bed(peer_id)
	if is_playing:
		wish = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	walk(wish, is_playing and _is_skipping(wish), delta)
	if is_playing and is_on_floor() and Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_SPEED
		Sounds.play_at("hop", position, -4.0)


## Moves this gnome on foot. The input is relative to where it faces: x right, y back.
func walk(wish: Vector2, skipping: bool, delta: float) -> void:
	var direction := basis * Vector3(wish.x, 0.0, wish.y)
	var target := direction * (SKIP_SPEED if skipping else WALK_SPEED)
	if is_on_floor() and velocity.y <= 0.0:
		var downhill := _slide_direction()
		if downhill != Vector3.ZERO:
			target = downhill * SKIP_SPEED + direction * WALK_SPEED * 0.4
	var ease_in := 1.0 - exp(-ACCELERATION * delta)
	velocity.x = lerpf(velocity.x, target.x, ease_in)
	velocity.z = lerpf(velocity.z, target.z, ease_in)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	var falling := velocity.y
	move_and_slide()
	if falling < -1.0 and not _bounce() and falling < -LANDING_SPEED and is_on_floor():
		_since_step = 0.0
		Sounds.play_at("step_" + _underfoot(), position, -3.0)
	var speed := Vector2(velocity.x, velocity.z).length()
	_model.animate(delta, speed, pitch)
	if is_on_floor():
		_tread(speed * delta)
	if _camera:
		_bob = fposmod(_bob + speed * delta * 2.6, TAU)
		var bounce := sin(_bob * 2.0) * 0.022 * clampf(speed / WALK_SPEED, 0.0, 1.0) if Settings.head_bob and not Settings.less_motion else 0.0
		_eyes.position.y = EYE_HEIGHT + lift + (0.0 if Settings.third_person else bounce)
		_eyes.rotation.x = pitch
		_place_camera(delta)
		_move_own_hand(delta)


## Only the chute carries a gnome along. Leave both the steps and the landing clear.
func _slide_direction() -> Vector3:
	if get_floor_normal().y > 0.999 or not get_tree().has_group(SLIDES):
		return Vector3.ZERO
	# Snapping down a slope doesn't always leave a slide collision. Check underfoot.
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.18, global_position + Vector3.DOWN * 0.25, WORLD_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and hit.collider.is_in_group(SLIDES):
		var slide: StaticBody3D = hit.collider
		var local := slide.to_local(global_position)
		if local.z > -0.14 and local.z < 1.69 and absf(local.x) < 0.54:
			return slide.global_basis.z
	return Vector3.ZERO


func _place_camera(delta: float) -> void:
	var outside := Settings.third_person and not taking_photo and belt != null and not belt.is_building and lift < 0.05
	if outside:
		# Retract immediately at walls and ease back out once the path is clear.
		var arm := ROOM_ARM if belt.indoors() else VIEW_ARM
		arm = arm.rotated(Vector3.RIGHT, maxf(atan2(arm.y, arm.z) - pitch - MAX_ARM_ANGLE, 0.0))
		_clearance.transform = Transform3D(Basis.IDENTITY, _eyes.global_position)
		_clearance.motion = _eyes.global_basis * arm
		_clearance.exclude = _seat_bodies()
		var safe := get_world_3d().direct_space_state.cast_motion(_clearance)[0]
		_arm_fraction = minf(safe, _arm_fraction + delta * 3.0)
		outside = arm.length() * _arm_fraction > CLOSEST_VIEW
		if outside:
			_camera.position = arm * _arm_fraction
			# Converge on the eye ray at soil level so the selected bed stays centered.
			var focus := clampf(EYE_HEIGHT / maxf(-sin(pitch), 0.01), 1.0, 3.5)
			_camera.basis = Basis.looking_at(Vector3.FORWARD * focus - _camera.position)
	if not taking_photo:
		_camera.fov = Settings.field_of_view
	if not outside:
		_camera.transform = Transform3D.IDENTITY
	if outside != _outside:
		_outside = outside
		_model.set_shadow_only(not outside)
		belt.show_first_person_hands(not outside)
	if outside:
		_model.show_tool(belt.tool, belt.visible and not is_sitting)


## The seat this gnome sits on, which would otherwise keep the camera from backing away.
func _seat_bodies() -> Array[RID]:
	if Session.seated.has(peer_id) and Session.garden.layout.pieces.has(Session.seated[peer_id].x):
		if Session.garden.layout.kind_of(Session.seated[peer_id].x).base in Building.WALLED:
			# From behind a stone wall there would be nothing to see.
			return []
	var found: Array[RID] = []
	if is_sitting and Session.seated.has(peer_id):
		for seat in get_tree().get_nodes_in_group(&"seats"):
			if seat.get_meta(&"piece") == Session.seated[peer_id].x:
				for part in seat.get_children():
					if part is StaticBody3D:
						found.append((part as StaticBody3D).get_rid())
	return found


## Follow the same footfalls as the camera, with the arms lagging a little.
func step_offset() -> Vector3:
	var pace := clampf(Vector2(velocity.x, velocity.z).length() / WALK_SPEED, 0.0, 1.0)
	return Vector3(0.014 * sin(_bob), -0.009 * sin(2.0 * _bob - 0.5), 0.0) * pace


## True when there was something springy underfoot.
func _bounce() -> bool:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_normal().y > 0.5 and (hit.get_collider() as Node).is_in_group(BOUNCY):
			velocity.y = BOUNCE_SPEED
			for part in (hit.get_collider() as Node).get_parent().get_children():
				if part is MovingDecor:
					part.spring()
			Sounds.play_at("bounce", position, -3.0)
			return true
	return false


## A sleeve and a work glove, raised into view when you wave.
func _add_own_hand(profile: Dictionary) -> void:
	_own_hand = Node3D.new()
	_own_hand.visible = false
	_camera.add_child(_own_hand)
	GardenKit.dress_wave(_own_hand, profile)


func _move_own_hand(delta: float) -> void:
	_wave_left = maxf(_wave_left - delta, 0.0)
	_own_hand.visible = is_waving() and not _outside
	var raised := smoothstep(0.0, 0.3, _wave_left) * smoothstep(0.0, 0.3, GnomeModel.WAVE_SECONDS - _wave_left)
	_own_hand.position = Vector3(-0.2, lerpf(-0.5, -0.09, raised), -0.42)
	_own_hand.scale.x = -1.0
	_own_hand.rotation = Vector3(0.0, 0.0, 0.15 + sin(_wave_left * 12.0) * 0.28)
	_stroke_left = maxf(_stroke_left - delta, 0.0)
	if _stroke_left > 0.0 and not is_waving():
		# Palm down, forward and back over his head.
		var out := smoothstep(0.0, 0.35, _stroke_left) * smoothstep(0.0, 0.35, GnomeModel.STROKE_SECONDS - _stroke_left)
		_own_hand.visible = not _outside
		_own_hand.position = Vector3(-0.13, lerpf(-0.55, -0.2, out), -0.46 - 0.09 * sin(_stroke_left * 5.5))
		_own_hand.rotation = Vector3(-1.05, 0.0, -0.2)


func _share_pose(delta: float) -> void:
	_pose_wait -= delta
	_since_pose += delta
	if _pose_wait > 0.0:
		return
	var pose := {"position": position, "yaw": rotation.y, "pitch": pitch, "tool": belt.tool if belt else 0}
	if pose == _last_pose and _since_pose < IDLE_POSE_SECONDS:
		return
	_pose_wait = 1.0 / POSES_PER_SECOND
	_since_pose = 0.0
	_last_pose = pose
	Session.send_pose(pose)


func _glide(delta: float) -> void:
	var before := position
	var follow := 1.0 - exp(-12.0 * delta)
	position = position.lerp(_target_position, follow)
	rotation.y = lerp_angle(rotation.y, _target_yaw, follow)
	var moved := position - before
	_model.animate(delta, Vector2(moved.x, moved.z).length() / delta, pitch)
	_tread(Vector2(moved.x, moved.z).length())


## Soft footfalls, by how far the gnome has gone.
func _tread(distance: float) -> void:
	_since_step += distance
	if _since_step < STRIDE:
		return
	_since_step = 0.0
	if visible:
		Sounds.play_at("step_" + _underfoot(), position, -9.0 if is_own else -7.0)


func _underfoot() -> String:
	if position.y < -20.0:
		return "wood"
	if Session.snow_depth() > DEEP_SNOW:
		return "snow"
	var map := Place.here.map()
	var layout := Session.garden.layout
	var piece := layout.piece_at(PieceKind.Layer.GROUND, MapData.square_at(position))
	if piece:
		return layout.kind_of(piece).tread
	var at := Vector2(position.x, position.z)
	if map.is_on_boards(at):
		return "wood"
	if map.land.has("shore") and at.length() > float(map.land["shore"]) - BEACH_WIDTH and position.y < map.sea + SANDY:
		return "sand"
	return "stone" if map.path_distance(at) < PATH_HALF else "grass"
