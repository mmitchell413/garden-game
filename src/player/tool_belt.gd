class_name ToolBelt
extends Node3D
## The tools of the player at this computer: what is in hand, what it points at and what
## happens on a click. Sits on the camera, and shows a gloved hand holding the tool.

signal picked_tool
signal talked(neighbor: String)
signal reached_mailbox
signal reached_tunnel

const REPEAT_SECONDS := 0.28
const HOLD_SECONDS := 0.9
const ASIDE := 0.62
const SWING_SECONDS := 0.34
const HAND_REST := Vector3(0.27, -0.25, -0.5)

var tool := Garden.Tool.SHOVEL
var seed_index := 0
var saved_packet := false
## From GardenView.look_at_soil: "slot" and "plant", or empty.
var target := {}
var offer := {}
## 0 to 1 while a hold action is under way.
var hold_progress := 0.0
var is_at_mailbox := false
var is_at_door := false
var is_at_tunnel := false
## The neighbor close enough to talk to, or "".
var neighbor := ""
## True while the calendar, journal or a stall covers the view, so nothing is worked unseen.
var is_reading := false
## True while the plans are out, when the same keys choose what to build.
var is_building := false

var _beds: GardenView
var _gnome: Gnome
var _hand := Node3D.new()
var _sleeve: MeshInstance3D
var _held: ToolModel
var _wait := 0.0
var _swing_left := 0.0
var _swap_dip := 0.0
## The plant or square last worked, so holding the button never repeats on the same spot.
var _last_worked := ""
var _hold_spot := ""
## Keys rest while the morning fades in, so a second press cannot skip another day.
var _waking_left := 0.0


func setup(gnome: Gnome, beds: GardenView, coat: Color) -> void:
	_gnome = gnome
	_beds = beds
	add_child(_hand)
	_sleeve = GardenKit.dress_hand(_hand, coat)
	_show_tool()
	# A plant may vanish between frames, so never keep pointing at one that is gone.
	Session.garden_changed.connect(func(_patch: Dictionary) -> void: _look())
	Session.garden_replaced.connect(_look)
	Session.day_started.connect(_on_day_started)


func packet_id() -> String:
	return (Species.SAVED if saved_packet else "") + seed_species().id


func seed_species() -> Species:
	return Species.all()[seed_index]


func choose(new_tool: Garden.Tool) -> void:
	if new_tool == tool:
		return
	tool = new_tool
	_show_tool()
	_look()
	picked_tool.emit()


func _show_tool() -> void:
	if _held:
		_held.queue_free()
	_held = ToolModel.create(tool)
	_hand.add_child(_held)
	_swap_dip = 1.0
	Paint.shelter(_hand)
	for part: GeometryInstance3D in _hand.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _unhandled_input(event: InputEvent) -> void:
	if Controls.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if _waking_left > 0.0 or is_reading or is_building:
		return
	if event.is_action_pressed("interact"):
		if Session.is_in_bed(_gnome.peer_id):
			Session.set_in_bed(false)
		elif is_at_mailbox:
			reached_mailbox.emit()
		elif is_at_door:
			Session.set_in_bed(true)
		elif neighbor != "":
			talked.emit(neighbor)
		elif is_at_tunnel:
			reached_tunnel.emit()
		return
	if Session.is_in_bed(_gnome.peer_id):
		return
	for i in Garden.TOOL_NAMES.size():
		if event.is_action_pressed("tool_%d" % (i + 1)):
			choose(i as Garden.Tool)
	if event.is_action_pressed("tool_next"):
		choose((tool + 1) % Garden.TOOL_NAMES.size() as Garden.Tool)
	elif event.is_action_pressed("tool_previous"):
		choose((tool + Garden.TOOL_NAMES.size() - 1) % Garden.TOOL_NAMES.size() as Garden.Tool)
	elif event.is_action_pressed("right_tool"):
		if offer.get("tool", -1) >= 0:
			choose(offer["tool"])
	elif event.is_action_pressed("next_seed"):
		if tool == Garden.Tool.TROWEL:
			_next_packet()
			_look()
			picked_tool.emit()
		else:
			choose(Garden.Tool.TROWEL)


## Puts a packet in hand with the trowel.
func take_packet(species: Species, saved := false) -> void:
	saved_packet = saved
	seed_index = Species.all().find(species)
	choose(Garden.Tool.TROWEL)
	picked_tool.emit()


## Skips the packets that are empty, unless they all are.
func _next_packet() -> void:
	var packets := Session.garden.market.seeds
	var kinds := Species.all()
	var start := seed_index * 2 + int(saved_packet)
	for step in range(1, kinds.size() * 2 + 1):
		var next := (start + step) % (kinds.size() * 2)
		var index := next >> 1
		var saved := next % 2 == 1
		var packet := (Species.SAVED if saved else "") + kinds[index].id
		if packets.get(packet, 0) > 0:
			seed_index = index
			saved_packet = saved
			return


## Turns to talk, with the neighbor to the left of the view and room for words on the right.
func face_neighbor(id: String) -> void:
	var stand := Place.here.map().stalls[id]
	var toward := stand + (stand - Place.here.map().market).normalized() * MapData.TO_NEIGHBOR - Vector2(_gnome.position.x, _gnome.position.z)
	_gnome.face(atan2(-toward.x, -toward.y) - ASIDE)
	_gnome.pitch = 0.02


func _on_day_started(_day: int, _notes: Array[String]) -> void:
	_waking_left = Hud.MORNING_SECONDS
	if is_at_door:
		# Step out facing the garden.
		var toward := -Vector2(_gnome.position.x, _gnome.position.z)
		_gnome.face(atan2(-toward.x, -toward.y))
		_gnome.pitch = 0.0


func _process(delta: float) -> void:
	_waking_left = maxf(_waking_left - delta, 0.0)
	_look()
	_work(delta)
	_move_hand(delta)


## Whether the gnome looks roughly towards a place, so words about it stay out of other views.
func _is_facing(point: Vector2) -> bool:
	var ahead := Vector2(-global_basis.z.x, -global_basis.z.z).normalized()
	return ahead.dot((point - Vector2(_gnome.position.x, _gnome.position.z)).normalized()) > 0.3


func _look() -> void:
	var is_playing := not is_reading and not is_building and Controls.mouse_mode == Input.MOUSE_MODE_CAPTURED and not Session.is_in_bed(_gnome.peer_id)
	var feet := Vector2(_gnome.position.x, _gnome.position.z)
	var mailbox := Place.here.map().mailbox
	is_at_mailbox = is_playing and feet.distance_to(mailbox) < MapData.MAIL_REACH and _is_facing(mailbox)
	is_at_door = feet.distance_to(Place.here.map().door) < 1.9
	neighbor = Place.here.map().neighbor_near(feet) if is_playing else ""
	is_at_tunnel = is_playing and Place.here.map().is_at_tunnel(feet) and _is_facing(Place.here.map().tunnel)
	target = _beds.look_at_soil(global_position, -global_basis.z) if is_playing else {}
	offer = Session.garden.offer(tool, target["slot"], packet_id(), Session.today()) if not target.is_empty() else {}
	if target.get("plant", 0) and tool == Garden.Tool.SHOVEL and not Session.may_dig_up(_gnome.peer_id, target["plant"]):
		offer["can"] = false
		offer["hold"] = false
		if offer["tool"] < 0:
			offer["text"] = "Only the host can dig this one up"
		else:
			offer["text"] = offer["advice"]
	_beds.mark(_touched_slots(), offer.get("can", false))


## The slots the tool would work on.
func _touched_slots() -> Rect2i:
	if target.is_empty():
		return Rect2i()
	return Session.garden.touched_slots(tool, target["slot"], packet_id())


func _spot() -> String:
	return "%s %s" % [tool, _touched_slots()]


func _work(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	var is_playing := Controls.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if Settings.tap_to_hold and _hold_spot != "" and _hold_spot == _spot() and offer.get("hold", false):
		# One press was enough, for as long as the plant stays in view.
		_hold_on(_spot(), delta)
		return
	var is_pressed := is_playing and Input.is_action_pressed("use_tool")
	if not is_pressed:
		_last_worked = ""
		_hold_spot = ""
		hold_progress = 0.0
		return
	if not offer.get("can", false) and not target.is_empty() and Input.is_action_just_pressed("use_tool"):
		Sounds.play("dull", -6.0)
	if not offer.get("can", false) or _wait > 0.0:
		hold_progress = 0.0
		return
	var spot := _spot()
	if offer["hold"]:
		# A steady press that began on this plant, so nothing is dug up by sweeping past.
		if Input.is_action_just_pressed("use_tool"):
			_hold_spot = spot
		if _hold_spot != spot:
			hold_progress = 0.0
			return
		_hold_on(spot, delta)
		return
	if spot != _last_worked:
		_use(spot)


func _hold_on(spot: String, delta: float) -> void:
	hold_progress += delta / HOLD_SECONDS
	if hold_progress >= 1.0:
		hold_progress = 0.0
		_hold_spot = ""
		_use(spot)


func _use(spot: String) -> void:
	_last_worked = spot
	_wait = REPEAT_SECONDS
	_swing_left = SWING_SECONDS
	Session.use_tool(tool, target["slot"], packet_id())


func _move_hand(delta: float) -> void:
	_swing_left = maxf(_swing_left - delta, 0.0)
	_swap_dip = maxf(_swap_dip - delta * 4.0, 0.0)
	_hand.visible = not is_building and not is_reading and not Session.is_in_bed(_gnome.peer_id)
	var push := sin(PI * _swing_left / SWING_SECONDS)
	_hand.position = HAND_REST + Vector3(0.0, -0.35 * _swap_dip, 0.0)
	_hand.rotation = Vector3(-0.1, 0.12, 0.0)
	match tool:
		Garden.Tool.SHOVEL:
			_hand.position += Vector3(0.15, 0.025, -0.04) + Vector3(-0.05, -0.06, -0.22) * push
			_hand.rotation = Vector3(0.015 - 0.56 * push, -0.135 + 0.23 * push, 0.78 - 0.65 * push)
		Garden.Tool.HOE:
			_hand.position += Vector3(0.15, 0.025, -0.04) + Vector3(-0.05, -0.02, 0.16) * push
			_hand.rotation = Vector3(0.16 - 0.52 * push, 0.02, 0.24)
		Garden.Tool.CAN:
			_hand.position += Vector3(0.375, 0.038, -0.288) + Vector3(-0.215, 0.135, -0.08) * push
			_hand.rotation.y = 0.58
			_hand.rotation.x = -0.74 * push
		Garden.Tool.BASKET:
			_hand.position += Vector3(0.415, 0.048, -0.36) + Vector3(-0.17, -0.04, -0.2) * push
			_hand.rotation = Vector3(-0.06, 0.82, 0)
		Garden.Tool.TROWEL, Garden.Tool.SHEARS:
			_hand.position += Vector3(0.09, 0.05, -0.02) + Vector3(-0.1, -0.05, -0.22) * push
			_hand.rotation = Vector3(0.19 - 0.48 * push, 0.25, 0.65)
			if tool == Garden.Tool.SHEARS:
				_hand.rotation.x += 0.33 * push
				_held.snip(push)
	# Keep the forearm reaching down out of frame as the wrist turns.
	_sleeve.basis = _hand.basis.inverse() * Basis.from_euler(Vector3(0.50, 0.22, 0)) * Basis.from_scale(Vector3(1, 1, 1.85))


func watering_can() -> ToolModel:
	return _held if tool == Garden.Tool.CAN else null
