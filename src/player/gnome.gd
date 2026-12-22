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
## Anything in this group sends a gnome who lands on it back into the air.
## How far the camera sees: the sea and the mountains are a long way off.
const SIGHT := 520.0
const BOUNCY := &"bouncy"
const BOUNCE_SPEED := 6.4
## How far a gnome goes between footfalls.
const STRIDE := 1.15
const DEEP_SNOW := 0.15
const BEACH_WIDTH := 9.0
const PATH_HALF := 1.0

var peer_id := 1
var is_own := false
var pitch := 0.0
## Only your own gnome has one.
var belt: ToolBelt
var builder: Builder
## How far the view is raised while building.
var lift := 0.0

var _model := GnomeModel.new()
var _camera: Camera3D
var _name_tag: Label3D
var _target_position := Vector3.ZERO
var _target_yaw := 0.0
var _pose_wait := 0.0
var _since_pose := 0.0
var _last_pose := {}
var _bob := 0.0
var _own_hand: Node3D
var _wave_left := 0.0
var _since_step := 0.0
var _skips_on := false


func setup(id: int, profile: Dictionary, own: bool, at: Vector3) -> void:
	peer_id = id
	is_own = own
	name = "Gnome%d" % id
	position = at
	_target_position = at
	# Gnomes walk through each other, so nobody can block a doorway.
	collision_layer = 0
	collision_mask = WORLD_LAYER
	floor_snap_length = 0.3
	add_child(_model)
	_model.dress(profile)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.15
	shape.shape = capsule
	shape.position.y = capsule.height / 2.0
	add_child(shape)
	if own:
		_model.show_shadow_only()
		_camera = Camera3D.new()
		_camera.position.y = EYE_HEIGHT
		_camera.near = 0.05
		_camera.far = SIGHT
		_camera.fov = Settings.field_of_view
		add_child(_camera)
		_camera.make_current()
		_add_own_hand(profile)
		Settings.changed.connect(func() -> void: _camera.fov = Settings.field_of_view)
	else:
		_name_tag = Label3D.new()
		_name_tag.text = profile["name"]
		_name_tag.font = CozyTheme.FONT
		_name_tag.position.y = 1.85
		_name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_name_tag.font_size = 48
		_name_tag.pixel_size = 0.004
		_name_tag.outline_size = 14
		_name_tag.outline_modulate = Color(0.2, 0.15, 0.12, 0.8)
		add_child(_name_tag)


func take_tools(beds: GardenView, built: BuildView, profile: Dictionary) -> void:
	belt = ToolBelt.new()
	_camera.add_child(belt)
	belt.setup(self, beds, GnomeProfile.COAT_COLORS[profile["coat"]])
	builder = Builder.new()
	_camera.add_child(builder)
	builder.setup(self, belt, built)


func swing_tool() -> void:
	_model.swing_tool()


## Goes there at once, as after a journey.
func stand_at(at: Vector3) -> void:
	position = at
	velocity = Vector3.ZERO
	pitch = 0.0
	_target_position = at


func face(yaw: float) -> void:
	rotation.y = yaw
	_target_yaw = yaw


func wave() -> void:
	_model.wave()
	_wave_left = GnomeModel.WAVE_SECONDS


## Where a friend's gnome should be, as passed on by the host.
func follow_pose(pose: Dictionary) -> void:
	_target_position = pose["position"]
	_target_yaw = pose["yaw"]
	pitch = pose["pitch"]
	_model.hold_tool(pose["tool"])
	if position.distance_to(_target_position) > TELEPORT_DISTANCE:
		position = _target_position


func _unhandled_input(event: InputEvent) -> void:
	if not is_own or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		_turn(event.screen_relative * MOUSE_SCALE * Settings.mouse_sensitivity)


func _turn(by: Vector2) -> void:
	rotation.y -= by.x
	pitch = clampf(pitch - by.y * (-1.0 if Settings.invert_look else 1.0), -MAX_PITCH, MAX_PITCH)


func _process(delta: float) -> void:
	if not is_own or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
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
	if is_own:
		_steer(delta)
		_share_pose(delta)
	else:
		_glide(delta)


func _steer(delta: float) -> void:
	var wish := Vector2.ZERO
	var is_playing := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not Session.is_in_bed(peer_id)
	if is_playing:
		wish = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	walk(wish, is_playing and _is_skipping(wish), delta)
	if is_playing and is_on_floor() and Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_SPEED


## Moves this gnome on foot. The input is relative to where it faces: x right, y back.
func walk(wish: Vector2, skipping: bool, delta: float) -> void:
	var direction := basis * Vector3(wish.x, 0.0, wish.y)
	var target := direction * (SKIP_SPEED if skipping else WALK_SPEED)
	var ease_in := 1.0 - exp(-ACCELERATION * delta)
	velocity.x = lerpf(velocity.x, target.x, ease_in)
	velocity.z = lerpf(velocity.z, target.z, ease_in)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	var falling := velocity.y
	move_and_slide()
	if falling < -1.0:
		_bounce()
	var speed := Vector2(velocity.x, velocity.z).length()
	_model.animate(delta, speed, pitch)
	if is_on_floor():
		_tread(speed * delta)
	if _camera:
		_bob = fposmod(_bob + speed * delta * 2.6, TAU)
		var bounce := sin(_bob * 2.0) * 0.022 * clampf(speed / WALK_SPEED, 0.0, 1.0) if Settings.head_bob and not Settings.less_motion else 0.0
		_camera.position.y = EYE_HEIGHT + bounce + lift
		_camera.rotation.x = pitch
		_move_own_hand(delta)


func _bounce() -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_normal().y > 0.5 and (hit.get_collider() as Node).is_in_group(BOUNCY):
			velocity.y = BOUNCE_SPEED
			return


## A knitted cuff and a work glove, raised into view when you wave.
func _add_own_hand(profile: Dictionary) -> void:
	_own_hand = Node3D.new()
	_own_hand.visible = false
	_camera.add_child(_own_hand)
	var coat: Color = GnomeProfile.COAT_COLORS[profile["coat"]]
	Paint.part(_own_hand, Paint.tube(0.05, 0.043, 0.24, 14), coat, Vector3(0.0, -0.2, 0.0))
	Paint.part(_own_hand, Paint.tube(0.054, 0.054, 0.05, 14), coat.lightened(0.2), Vector3(0.0, -0.07, 0.0))
	Paint.part(_own_hand, Paint.rounded(Vector3(0.105, 0.11, 0.05), 0.6), GnomeModel.GLOVE)
	for i in 4:
		Paint.part(_own_hand, Paint.rounded(Vector3(0.026, 0.085, 0.032), 0.6), GnomeModel.GLOVE,
			Vector3(-0.039 + i * 0.026, 0.075, 0.0), Vector3(0.0, 0.0, 8.0 - i * 5.5))
	Paint.part(_own_hand, Paint.rounded(Vector3(0.03, 0.08, 0.034), 0.6), GnomeModel.GLOVE, Vector3(-0.066, 0.015, 0.0),
		Vector3(0.0, 0.0, 42.0))


func _move_own_hand(delta: float) -> void:
	_wave_left = maxf(_wave_left - delta, 0.0)
	_own_hand.visible = _wave_left > 0.0
	var raised := smoothstep(0.0, 0.3, _wave_left) * smoothstep(0.0, 0.3, GnomeModel.WAVE_SECONDS - _wave_left)
	_own_hand.position = Vector3(-0.2, lerpf(-0.5, -0.09, raised), -0.42)
	_own_hand.scale.x = -1.0
	_own_hand.rotation.z = 0.15 + sin(_wave_left * 12.0) * 0.28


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
	if Session.snow_depth() > DEEP_SNOW:
		return "snow"
	var map := Place.here.map()
	var layout := Session.garden.layout
	var piece := layout.piece_at(PieceKind.Layer.GROUND, MapData.square_at(position))
	if piece:
		return layout.kind_of(piece).tread
	var at := Vector2(position.x, position.z)
	if map.land.has("shore") and at.length() > float(map.land["shore"]) - BEACH_WIDTH:
		return "sand"
	return "stone" if map.path_distance(at) < PATH_HALF else "grass"
