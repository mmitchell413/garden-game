class_name ToolBelt
extends Node3D
## The tools of the player at this computer: what is in hand, what it points at and what
## happens on a click. Sits on the camera, and shows a gloved hand holding the tool.

signal picked_tool
signal talked(neighbor: String)
signal used_box(neighbor: String)
signal reached_mailbox
signal found_unnamed(variety: String)
signal reached_tunnel
signal room_changed
## At the hyacinth on the windowsill.
signal smelled

var _at_bed := false
var _at_exit := false
var _was_inside := false

const PET := "{interact}   Pet %s"
const SAY_HELLO := "{interact}   Say hello to the %s"
const STRANGERS := {"zen": "tuxedo cat", "junior": "golden dog", "pebble": "little turtle", "hazel": "red squirrel", "puddle": "brown duck"}
const RUB_BELLY := "{interact}   Rub %s’s belly"
const WRIST := Vector3(0.046, -0.033, -0.024)
const REPEAT_SECONDS := 0.28
const HOLD_SECONDS := 0.9
const ASIDE := 0.62
const SWING_SECONDS := ToolModel.SWING_SECONDS
## How near a seat has to be to sit down on it.
const SEAT_DISTANCE := 1.4
## In squares: the circle around a hole, and how far off the room of others is shown.
const HOLE_RING := 0.13
const SHOWN_AROUND := 1.8

var tool := Garden.Tool.SHOVEL
## The seeds in hand, as Market.seeds names them.
var packet := Species.all()[0].id
## Holes to dig at once with a better shovel.
var dig_count := 1
## From GardenView.look_at_soil: "spot" and "plant", or empty.
var target := {}
## The resource node looked at, or 0. Only when no soil is in view.
var node_target := 0
var offer := {}
## Whether this press of the button is filling in holes.
var _is_filling := false
## 0 to 1 while a hold action is under way.
var hold_progress := 0.0
## Varieties that nobody wanted to name just now.
var put_off: Dictionary[String, bool] = {}
var is_at_mailbox := false
var is_at_door := false
var doorstep := ""
var visiting := ""
var _note_open := false
## The hearth in front of you with something to do at it, or 0, and what: see WinterEvening.step.
var _hearth := 0
var _hearth_step := ""
## The pot on the windowsill, or -1, and what it needs: see WinterEvening.chore.
var _pot := -1
var _chore := ""
var is_at_tunnel := false
var at_fish_point := false
## A free seat close by, as Session keeps them, or no seat.
var seat_target := Vector2i.ZERO
## The companion within arm's reach, or "".
var pet_target := ""
## The neighbor close enough to talk to, or "".
var neighbor := ""
## A stall close by whose keeper is away, or "".
var closed_stall := ""
## The plant in view whose flowers a brush would help now, or 0.
var brush_target := 0
## How many plants one round with the brush would help.
var brush_count := 0
## The plant whose pollen is on the brush, for crossing it with another, or 0.
var pollen_from := 0
## How brushing would cross that one with the plant in view, or null.
var cross_target: Cross
## A plant in view with a flower of our own that has no name yet, or 0.
var unnamed_target := 0
## A plant that the one in view could be crossed with, or 0.
var cross_partner := 0
## True while the calendar, journal or a stall covers the view, so nothing is worked unseen.
var is_reading := false
## True while the plans are out, when the same keys choose what to build.
var is_building := false

var _beds: GardenView
var _gnome: Gnome
var _rig := Node3D.new()
var _hand := Node3D.new()
var _glove: MeshInstance3D
var _sleeve: MeshInstance3D
var _support := Node3D.new()
var _left_sleeve: MeshInstance3D
var _left_wrist := Vector3.ZERO
var _held: ToolModel
var _wait := 0.0
var _swing_left := 0.0
var _swap_dip := 0.0
var _brush_left := 0.0
var _stroke := ToolModel.Stroke.new()
var _work_distance := 0.0
## The plant or square last worked, so holding the button never repeats on the same spot.
var _last_worked := ""
var _hold_spot := ""
## Keys rest while the morning fades in, so a second press cannot skip another day.
var _waking_left := 0.0


## The toolbar may use a belt without ever equipping it on a gnome.
func _init() -> void:
	add_child(_rig)
	_rig.add_child(_hand)
	_hand.add_child(_support)


func setup(gnome: Gnome, beds: GardenView, look: Dictionary) -> void:
	_gnome = gnome
	_beds = beds
	_glove = GardenKit.part(_hand, GardenKit.GRIP, GardenKit.Finish.LEATHER, Color.WHITE)
	var left := GardenKit.part(_support, GardenKit.GRIP, GardenKit.Finish.LEATHER, Color.WHITE)
	left.basis = Basis.from_scale(Vector3(-1, 1, 1)) * ToolModel.grip_basis(-1.25)
	_left_wrist = left.basis * WRIST
	wear(look)
	_show_tool()
	# A plant may vanish between frames, so never keep pointing at one that is gone.
	Session.garden_changed.connect(func(_patch: Dictionary) -> void: _look())
	Session.garden_replaced.connect(_look)
	Session.day_started.connect(_on_day_started)


## Sleeves to match the clothes, or bare arms.
func wear(look: Dictionary) -> void:
	if _sleeve:
		_sleeve.free()
		_left_sleeve.free()
	_sleeve = GardenKit.forearm(_hand, look)
	_left_sleeve = GardenKit.forearm(_support, look)
	_left_sleeve.position = _left_wrist
	_shelter_hands()


func seed_species() -> Species:
	return Species.packet(packet)


func choose(new_tool: Garden.Tool) -> void:
	if new_tool == tool:
		return
	tool = new_tool
	if is_brushing():
		_brush_left = 0.0
		_wait = 0.0
	_show_tool()
	_look()
	picked_tool.emit()


func show_first_person_hands(shown: bool) -> void:
	_rig.visible = shown


func _show_tool() -> void:
	if _held:
		_held.queue_free()
	_swing_left = 0.0
	_stroke = ToolModel.Stroke.new()
	_work_distance = 0.0
	_held = ToolModel.create(ToolModel.BRUSH if _brush_left > 0.0 else tool)
	_hand.add_child(_held)
	if tool in ToolModel.LONG and _brush_left <= 0.0:
		_held.position = -ToolModel.CROSSBAR if tool == Garden.Tool.SHOVEL else -ToolModel.HOE_END
		_support.position = _held.position + ToolModel.SUPPORT
	_swap_dip = 1.0
	_shelter_hands()


## Own hands feel no wind and cast no shadow in first person.
func _shelter_hands() -> void:
	Paint.shelter(_hand)
	for part: GeometryInstance3D in _hand.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _unhandled_input(event: InputEvent) -> void:
	if Controls.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if _waking_left > 0.0 or is_reading or is_building:
		return
	if _gnome.is_sitting:
		if event.is_action_pressed("interact"):
			if Session.aiming.x:
				Session.play_game(Session.aiming.x, Session.aiming.y, _gnome.position)
			elif neighbor != "":
				talked.emit(neighbor)
			else:
				Session.stand_up()
		return
	if indoors() and not Session.is_in_bed(_gnome.peer_id):
		_room_input(event)
		return
	if event.is_action_pressed("interact"):
		if Session.is_in_bed(_gnome.peer_id):
			Session.set_in_bed(false)
		elif is_at_mailbox:
			reached_mailbox.emit()
		elif is_at_door or doorstep != "":
			get_tree().call_group("village_rooms", "visit_home", doorstep)
			_gnome.stand_at(MapData.room_origin(doorstep) + Vector3(0, 0.05, 1.94))
			_gnome.face(0)
			Sounds.play("door")
			_look()
		elif neighbor != "":
			talked.emit(neighbor)
		elif closed_stall != "":
			used_box.emit(closed_stall)
		elif is_at_tunnel:
			reached_tunnel.emit()
		elif Session.aiming.x:
			Session.play_game(Session.aiming.x, Session.aiming.y, _gnome.position)
		elif unnamed_target:
			found_unnamed.emit(Session.garden.plants[unnamed_target]["variety"])
		elif brush_target:
			_brush()
		elif is_brushing():
			# A second press is meant for the flowers too, not for the bench behind them.
			pass
		elif seat_target != Session.NO_SEAT:
			Session.sit(seat_target.x, seat_target.y)
		elif pet_target != "":
			Session.stroke_pet(pet_target)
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
		if at_fish_point and Session.has_fish_point():
			choose(Garden.Tool.ROD)
		elif offer.get("tool", -1) >= 0:
			choose(offer["tool"])
		elif picks_dig_count():
			dig_count = next_dig_count()
			_look()
			picked_tool.emit()
	elif event.is_action_pressed("next_seed"):
		if tool in [Garden.Tool.TROWEL, Garden.Tool.SHOVEL]:
			_next_packet()
			_look()
			picked_tool.emit()
		else:
			choose(Garden.Tool.TROWEL)


## Puts a packet in hand with the trowel.
func take_packet(packet_id: String) -> void:
	packet = packet_id
	if tool == Garden.Tool.TROWEL:
		_look()
		picked_tool.emit()
	else:
		choose(Garden.Tool.TROWEL)


## How many holes the group's shovel can dig at once.
func dig_choices() -> Array[int]:
	return Garden.HOLES_AT_ONCE.filter(func(count: int) -> bool: return count <= Session.garden.most_holes())


## Whether the shovel is over open soil and can dig more than one hole at once. Clay patches
## are dug with it too, but have no soil to look at.
func picks_dig_count() -> bool:
	return (tool == Garden.Tool.SHOVEL and not target.is_empty() and not target["plant"]
		and offer.get("tool", -1) < 0 and dig_choices().size() > 1)


func next_dig_count() -> int:
	var choices := dig_choices()
	return choices[(choices.find(dig_count) + 1) % choices.size()]


## Skips the packets that are empty, unless they all are.
func _next_packet() -> void:
	var packets := Session.garden.market.seeds
	var all: Array[String] = []
	var own := Variety.own_in(Session.garden.market)
	for species in Species.all():
		all.append(species.id)
		for variety in Variety.of(species):
			all.append(variety.packet)
		for cross in Cross.all():
			if cross.species == species:
				all.append(cross.packet)
		for variety in own:
			if variety.species == species:
				all.append(variety.packet)
		for id: String in packets:
			var cross := Cross.in_packet(id)
			if cross and cross.is_own and cross.species == species:
				all.append(id)
	var start := all.find(packet)
	for step in range(1, all.size() + 1):
		var next := all[(start + step) % all.size()]
		if packets.get(next, 0) > 0:
			packet = next
			return


## Turns to talk, with the neighbor to the left of the view and room for words on the right.
func face_neighbor(id: String) -> void:
	var where := NeighborDay.now(id)
	if where["at"] == NeighborDay.At.TEA:
		if not _gnome.is_sitting:
			_face_beside(where["spot"], ASIDE + 0.32)
		return
	if where["at"] == NeighborDay.At.HOME:
		var home := NeighborDay.home_pose(id).origin
		_face_beside(Vector2(MapData.ROOM.x + home.x, MapData.ROOM.z + home.z))
	else:
		_face_beside(where["spot"])


func face_stall(id: String) -> void:
	_face_beside(NeighborDay.way(Place.here, id, "home")[0])


func _face_beside(spot: Vector2, aside := ASIDE) -> void:
	var toward := spot - Vector2(_gnome.position.x, _gnome.position.z)
	_gnome.face(atan2(-toward.x, -toward.y) - aside)
	_gnome.pitch = 0.02


func _on_day_started(_day: int, _notes: Array[String]) -> void:
	_waking_left = Hud.MORNING_SECONDS
	pollen_from = 0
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


func indoors() -> bool:
	return _gnome.position.y < -20.0


## In the cottage, which everyone in the garden can decorate, and not at a neighbor's.
func in_own_home() -> bool:
	return indoors() and MapData.resident_at(_gnome.position.y) == ""


func _room_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		if _at_exit:
			var map := Place.here.map()
			var outside := map.porch(visiting) if visiting != "" else map.door + map.cottage.direction_to(map.door) * 0.95
			var toward := map.home_facing(visiting) if visiting != "" else map.cottage.direction_to(map.door)
			_gnome.stand_at(map.on_ground(outside) + Vector3.UP * 0.05)
			_gnome.face(atan2(-toward.x, -toward.y))
			Sounds.play("door")
			_look()
		elif visiting != "":
			if _near_desk():
				_note_open = not _note_open
			elif neighbor != "":
				talked.emit(neighbor)
			elif seat_target != Session.NO_SEAT:
				Session.sit(seat_target.x, seat_target.y)
			elif pet_target != "":
				Session.stroke_pet(pet_target)
		elif _at_bed:
			Session.set_in_bed(true)
		elif Session.aiming.x:
			Session.play_game(Session.aiming.x, Session.aiming.y, _gnome.position)
		elif neighbor != "":
			talked.emit(neighbor)
		elif _hearth and _hearth_step != "wait":
			Session.homely(_hearth_step, str(_hearth))
		elif _chore == "smell":
			smelled.emit()
		elif _chore != "":
			Session.homely(_chore, str(_pot))
		elif seat_target != Session.NO_SEAT:
			Session.sit(seat_target.x, seat_target.y)
		elif pet_target != "":
			Session.stroke_pet(pet_target)
		return


const HOUSE_NOTES := {
	"bramble": "Leave a bowl for the last grower back.\nSoup tastes better with company.",
	"pip": "Six seeds in the little pot.\nSave the brightest bloom to paint on the packet!",
	"burdock": "Measure for two hats, side by side.\nThen put the kettle on.",
	"wren": "The swallows flew low this morning.\nI’ll take my tea under the eaves.",
}


func _near_desk() -> bool:
	var letter := MapData.room_origin(visiting) + MapData.letter_position(visiting)
	return global_position.distance_to(letter) < 1.8 and _is_facing(Vector2(letter.x, letter.z))


func _look_around_room() -> void:
	var at := _gnome.position - MapData.room_origin(visiting)
	at.y = 0
	var ahead := -global_basis.z
	ahead.y = 0
	ahead = ahead.normalized()
	_at_exit = at.distance_to(MapData.EXIT) < 1.85 and ahead.z > 0.5
	_at_bed = visiting == "" and at.distance_to(MapData.BED) < 2.12 and ahead.dot(at.direction_to(MapData.BED)) > 0.5
	if _note_open and (visiting == "" or not _near_desk()):
		_note_open = false
	_look_at_hearth(at, ahead)
	_look_at_sill()


## The hearth you face, unless the neighbor who is in for tea stands more in view.
func _look_at_hearth(at: Vector3, ahead: Vector3) -> void:
	_hearth = 0
	_hearth_step = ""
	if visiting != "" or is_reading or is_building or _gnome.is_sitting:
		return
	var aim := 0.62
	if neighbor != "":
		var spot: Vector2 = NeighborDay.now(neighbor)["spot"]
		aim = maxf(aim, ahead.dot((Vector3(spot.x, 0, spot.y) - Vector3(_gnome.position.x, 0, _gnome.position.z)).normalized()))
	for id in Session.garden.layout.pieces:
		var piece := Session.garden.layout.pieces[id]
		if piece["kind"] != WinterEvening.HEARTH or not piece["inside"]:
			continue
		var way: Vector3 = piece["stand"] - at
		way.y = 0.0
		if way.length() > WinterEvening.REACH or ahead.dot(way.normalized()) < aim:
			continue
		var step := WinterEvening.step(Session.garden, Place.here.id, id, Session.clock.day, Session.clock.hour, _gnome.peer_id)
		if step != "":
			_hearth = id
			_hearth_step = step
			aim = ahead.dot(way.normalized())
	if _hearth and _hearth_step != "wait":
		neighbor = ""


## The pot on the windowsill that the eye is closest to.
func _look_at_sill() -> void:
	_pot = -1
	_chore = ""
	var folk := Session.garden.market.folk
	if visiting != "" or is_reading or is_building or _gnome.is_sitting or neighbor != "" or not WinterEvening.sill_is_out(folk, Session.clock.day):
		return
	var best := 0.9
	for i in WinterEvening.POTS.size():
		var spot := MapData.ROOM + WinterEvening.SILL + Vector3(0, 0.12, WinterEvening.POTS[i])
		var aim := (-global_basis.z).dot(global_position.direction_to(spot))
		if Vector2(spot.x - _gnome.position.x, spot.z - _gnome.position.z).length() < WinterEvening.SILL_REACH and aim > best:
			best = aim
			_pot = i
	if _pot >= 0:
		_chore = WinterEvening.chore(folk, _pot, Session.clock.day)


const HEARTH_WORDS := {"light": "{interact}   Light the fire", "kettle": "{interact}   Hang the kettle over the fire", "wait": "The kettle is thinking about it…", "pour": "{interact}   Pour a mug of tea"}
const POT_NAMES := {"lettuce": "tray of lettuce", "parsley": "pot of parsley", "chives": "pot of chives", "hyacinth": "hyacinth"}


func _sill_prompt() -> String:
	var folk := Session.garden.market.folk
	var pot: Dictionary = folk.sill[_pot] if _pot >= 0 else {}
	var name: String = POT_NAMES[pot["what"]] if not pot.is_empty() else ""
	match _chore:
		"sow":
			var next := WinterEvening.plant_for(folk, _pot)
			return "{interact}   " + ("Set a hyacinth bulb in the glass" if next == "hyacinth" else "Sow a " + POT_NAMES[next])
		"water": return "{interact}   " + ("Top up the hyacinth glass" if pot["what"] == "hyacinth" else "Water the " + name)
		"pick": return "{interact}   Snip the " + pot["what"]
		"smell": return "{interact}   Smell the hyacinth"
		"clear": return "{interact}   Put the tired bulb on the compost"
	if pot.is_empty():
		return ""
	var left: int = WinterEvening.NIGHTS[pot["what"]] - pot["grown"]
	return "The %s has had its drink   ·   %s to go" % [name, "1 night" if left == 1 else "%d nights" % left]


func room_prompt() -> String:
	if _at_exit:
		return "{interact}   Step outside"
	if visiting != "":
		if _note_open:
			return HOUSE_NOTES[visiting] + "\n{interact}   Put the note back"
		var owner := Neighbor.find(visiting)
		if _near_desk():
			return "{interact}   Read %s’s note" % owner.title
		if neighbor != "":
			return "{interact}   Talk to %s" % owner.title
		return "{interact}   Sit down" if seat_target != Session.NO_SEAT else pet_prompt()
	if _at_bed:
		return "{interact}   Sleep until morning"
	if Session.aiming.x:
		return game_prompt()
	if neighbor != "":
		return "{interact}   Talk to %s" % Neighbor.find(neighbor).title
	if _hearth and _hearth_step != "wait":
		return HEARTH_WORDS[_hearth_step]
	var on_sill := _sill_prompt()
	if _chore != "":
		return on_sill
	var words := HEARTH_WORDS["wait"] if _hearth else on_sill
	if words != "":
		return (words + "\n" + (pet_prompt() if seat_target == Session.NO_SEAT else "{interact}   Sit down")).strip_edges()
	var sit := "{interact}   Sit down\n" if seat_target != Session.NO_SEAT else pet_prompt() + "\n" if pet_target != "" else ""
	return (sit + ("{build}   Decorate the cottage" if Session.may_build(_gnome.peer_id) else "")).strip_edges()


## Look along a lane or down at a square. The same eye ray works at every table height.
func _find_game() -> void:
	var nearest := INF
	for id in Session.garden.layout.pieces:
		var piece := Session.garden.layout.pieces[id]
		if _gnome.is_sitting and piece.kind not in Minigame.SEATED:
			continue
		if piece.kind in Minigame.KINDS:
			if piece.kind in SetToys.SEATED and Session.seated.get(_gnome.peer_id, Session.NO_SEAT).x != id:
				continue
			var pose := BuildView.pose_of(piece).affine_inverse()
			if piece.kind in SetToys.KINDS:
				# These can stand close together, so the closest one in view counts.
				var at := SetToys.aimed(piece.kind, pose * global_position, pose.basis * -global_basis.z)
				if at.x >= 0.0 and at.x < nearest and Minigame.in_reach(piece.kind, pose * _gnome.position):
					nearest = at.x
					Session.aiming = Vector2i(id, int(at.y))
				continue
			var index := Minigame.target(piece.kind, pose * global_position, pose.basis * -global_basis.z, pose * _gnome.position)
			if index != Minigame.NO_TARGET:
				Session.aiming = Vector2i(id, index)
				return
		if piece.kind != "pinecone_skittles":
			continue
		var local := BuildView.pose_of(piece).affine_inverse()
		var groove := Skittles.target(local * _gnome.position, local.basis * -global_basis.z)
		if groove != Skittles.NONE:
			Session.aiming = Vector2i(id, groove)
			return


func game_prompt() -> String:
	var id := Session.aiming.x
	if not Session.garden.layout.pieces.has(id):
		return ""
	var kind := Session.garden.layout.kind_of(id).id
	if kind in Minigame.KINDS:
		var round_now := Session.games[id] if Session.games.has(id) else Minigame.new(kind)
		if kind in SetToys.KINDS:
			return "" if round_now.busy() else SetToys.prompt(Session.garden, id, SetToys.step_of(id, Session.garden.layout.pieces[id]), Session.aiming.y, SetDecor.has_photos())
		return round_now.prompt(Session.aiming.y)
	var game: Skittles = Session.lanes.get(Session.aiming.x)
	if Session.aiming.y == Skittles.RESET and (not game or game.can_play(Skittles.RESET)):
		return "{interact}   Stand the cones up"
	if game and game.busy():
		return "Standing the cones up…" if game.aim == Skittles.RESET else "Here comes the ball…"
	if game and not game.pins:
		return "All six down! Look at the red handle to play again."
	var aim: String = ["Far left", "Left", "Middle", "Right", "Far right"][Session.aiming.y + 2]
	return "{interact}   Roll   ·   %s\nLook left or right to aim" % aim


## The free seat that is closest to where the gnome looks.
func _find_seat() -> Vector2i:
	if is_reading or is_building or _gnome.is_sitting or Controls.mouse_mode != Input.MOUSE_MODE_CAPTURED or Session.is_in_bed(_gnome.peer_id):
		return Session.NO_SEAT
	var best := Session.NO_SEAT
	var nearest := SEAT_DISTANCE
	var ahead := -global_basis.z
	var pieces := Session.garden.layout.pieces
	if visiting != "":
		for i: int in NeighborDay.SEATS[visiting].size():
			var place := NeighborDay.seat_place(visiting, i)
			var at := NeighborDay.seat_pose(place).origin
			var offset := Vector2(at.x - _gnome.position.x, at.z - _gnome.position.z)
			var is_kept: bool = NeighborDay.rests(visiting) and i == NeighborDay.SEATS[visiting].size() - 1 and NeighborDay.now(visiting)["at"] == NeighborDay.At.HOME
			if not is_kept and offset.length() < nearest and Vector2(ahead.x, ahead.z).normalized().dot(offset.normalized()) > 0.6 and not Session.seated.values().has(place):
				nearest = offset.length()
				best = place
		return best
	for id in pieces:
		if not DecorSpots.is_free(pieces[id]) or DecorSpots.place_of(pieces[id]).distance_to(_gnome.position) > SEAT_DISTANCE + 1.0:
			continue
		var kind := PieceKind.find(pieces[id]["kind"])
		for i in kind.seats.size():
			var place := Vector2i(id, i)
			var at := (BuildView.pose_of(pieces[id]) * DecorSpots.seat_of(kind, i)).origin
			var offset := Vector2(at.x - _gnome.position.x, at.z - _gnome.position.z)
			# Standing on it counts too, whichever way the gnome looks.
			var faces := offset.length() < 0.4 or Vector2(ahead.x, ahead.z).normalized().dot(offset.normalized()) > 0.6
			if faces and Building.is_one(kind):
				var space := BuildView.pose_of(pieces[id]).affine_inverse()
				faces = not Building.is_walled_off(kind.base, space * global_position, space * (at + Vector3.UP * 0.2))
			if faces and not Session.is_guest_seat(place) and offset.length() < nearest and absf(at.y - _gnome.position.y) < 1.0 and not Session.seated.values().has(place):
				nearest = offset.length()
				best = place
	return best


func pet_prompt() -> String:
	if pet_target == "":
		return ""
	if not Session.garden.market.has_companion(pet_target):
		return SAY_HELLO % STRANGERS.get(pet_target, "stranger")
	return (RUB_BELLY if (_gnome.get_parent() as World).wants_belly_rub(pet_target) else PET) % Market.COMPANIONS[pet_target]


func _pet_in_reach() -> String:
	var world := _gnome.get_parent() as World
	if not world or is_reading or is_building or _gnome.is_sitting or Session.is_in_bed(_gnome.peer_id):
		return ""
	return world.pet_in_reach() if Controls.mouse_mode == Input.MOUSE_MODE_CAPTURED else ""


func _look() -> void:
	Session.aiming = Vector2i.ZERO
	at_fish_point = false
	pet_target = _pet_in_reach()
	seat_target = Session.NO_SEAT
	visiting = MapData.resident_at(_gnome.position.y) if indoors() else ""
	doorstep = ""
	if indoors() != _was_inside:
		_was_inside = indoors()
		room_changed.emit()
	var free_to_look := not is_reading and not is_building and Controls.mouse_mode == Input.MOUSE_MODE_CAPTURED and not Session.is_in_bed(_gnome.peer_id)
	var is_playing := free_to_look and not _gnome.is_sitting
	if free_to_look and visiting == "":
		_find_game()
	if indoors():
		is_at_door = false
		is_at_mailbox = false
		is_at_tunnel = false
		neighbor = NeighborDay.near(_gnome.position) if free_to_look else ""
		closed_stall = ""
		target = {}
		brush_target = 0
		cross_target = null
		cross_partner = 0
		unnamed_target = 0
		node_target = 0
		offer = {}
		_look_around_room()
		seat_target = _find_seat()
		return
	_note_open = false
	var feet := Vector2(_gnome.position.x, _gnome.position.z)
	var mailbox := Place.here.map().mailbox
	is_at_mailbox = is_playing and feet.distance_to(mailbox) < MapData.MAIL_REACH and _is_facing(mailbox)
	is_at_door = feet.distance_to(Place.here.map().door) < 1.9
	if is_playing:
		var id := Place.here.map().home_near(feet)
		if id != "" and _is_facing(Place.here.map().homes[id]):
			doorstep = id
	neighbor = NeighborDay.near(_gnome.position) if is_playing else ""
	closed_stall = Place.here.map().neighbor_near(feet) if is_playing and neighbor == "" else ""
	is_at_tunnel = is_playing and Place.here.map().is_at_tunnel(feet) and _is_facing(Place.here.map().tunnel)
	target = _beds.look_at_soil(global_position, -global_basis.z, tool) if is_playing else {}
	var brushed: Array[int] = []
	if not is_brushing():
		brushed = Session.garden.brush_round(target.get("plant", 0), Session.clock.hour)
	_find_cross(target.get("plant", 0))
	var is_new_pollen: bool = cross_partner != 0 and pollen_from != target.get("plant", 0)
	brush_target = brushed[0] if brushed else target["plant"] if cross_target or is_new_pollen else 0
	brush_count = brushed.size()
	unnamed_target = target.get("plant", 0) if _is_unnamed(target.get("plant", 0)) and not cross_target else 0
	offer = Session.garden.offer(tool, target["spot"], packet, Session.today(), dig_count) if not target.is_empty() else {}
	if target.get("plant", 0) and tool == Garden.Tool.SHOVEL and not Session.may_dig_up(_gnome.peer_id, target["plant"]):
		offer["can"] = false
		offer["hold"] = false
		if offer["tool"] < 0:
			offer["text"] = "Only the host can dig this one up"
		else:
			offer["text"] = offer["advice"]
	var ahead := Vector2(-global_basis.z.x, -global_basis.z.z).normalized()
	at_fish_point = is_playing and Place.here.map().facing_fish_point(feet, ahead)
	seat_target = _find_seat()
	node_target = Session.garden.wilds.looked_at(feet, ahead) if is_playing and target.is_empty() else 0
	if node_target:
		offer = Session.garden.offer_node(node_target, tool)
	_beds.mark(_circles(), offer.get("can", false))


## What to draw on the soil: where the tool works, and with the shovel or trowel how much
## room the seeds in hand and the plants around them like. Circles that only touch are fine.
func _circles() -> Array[Array]:
	var circles: Array[Array] = []
	if target.is_empty():
		return circles
	var garden := Session.garden
	var spot: Vector2 = target["spot"]
	var plant: int = target["plant"]
	if not tool in [Garden.Tool.SHOVEL, Garden.Tool.TROWEL]:
		var reach := garden.reach_of(tool)
		if plant:
			reach = maxf(reach if offer.get("can", false) else 0.0, clampf(garden.species_of(plant).spacing / 2.0, 0.2, 1.2))
		elif tool == Garden.Tool.HOE and garden.hole_at(spot):
			reach = maxf(0.2, reach if reach > Garden.SPREADS[0] else 0.0)
		if reach > 0.0:
			circles.append([spot, reach, GardenView.Ring.TOOL])
		return circles
	var species := seed_species()
	var places: Array[Vector2] = []
	var aimed := garden.hole_at(spot)
	if plant:
		circles.append([spot, 0.2, GardenView.Ring.TOOL])
	elif aimed and tool == Garden.Tool.SHOVEL:
		circles.append([garden.holes[aimed], HOLE_RING * 1.5, GardenView.Ring.TOOL])
	else:
		places = garden.dig_spots(spot, packet, dig_count) if tool == Garden.Tool.SHOVEL else garden.planting_spots(spot)
	for place in places:
		var is_close := garden.is_hole_cramped(place, species)
		circles.append([place, HOLE_RING, GardenView.Ring.TOOL])
		circles.append([place, species.spacing / 2.0, GardenView.Ring.CLOSE if is_close else GardenView.Ring.ROOM])
	for id in garden.plants_in(garden.bed_under(spot)):
		var other := garden.species_of(id)
		if garden.stage_of(id) != Garden.Stage.SPENT and spot.distance_to(garden.plants[id]["spot"]) < SHOWN_AROUND + other.spacing / 2.0:
			var is_crossed := places.any(func(place: Vector2) -> bool: return garden.closest_neighbor(place, species) == id)
			circles.append([garden.plants[id]["spot"], other.spacing / 2.0, GardenView.Ring.CLOSE if is_crossed else GardenView.Ring.NEIGHBOR])
	for hole: Vector2 in garden.holes.values():
		if not hole in places and garden.bed_under(hole) == garden.bed_under(spot) and spot.distance_to(hole) < SHOWN_AROUND + species.spacing / 2.0:
			circles.append([hole, species.spacing / 2.0, GardenView.Ring.NEIGHBOR])
			if hole != garden.holes.get(aimed):
				circles.append([hole, HOLE_RING, GardenView.Ring.NEIGHBOR])
	return circles


## Names what the tool would work on, so holding the button moves on only to something new.
func _spot() -> String:
	if node_target:
		# Every piece taken changes this, so holding the button keeps on working.
		return "node %d %d" % [node_target, Session.garden.wilds.standing[node_target]["left"]]
	if target.is_empty():
		return ""
	var garden := Session.garden
	var spot: Vector2 = target["spot"]
	if tool == Garden.Tool.CAN:
		return "%s %s" % [tool, garden.watered_squares(spot)]
	if target["plant"]:
		return "%s plant %s" % [tool, target["plant"]]
	if tool == Garden.Tool.SHOVEL:
		return "%s %s" % [tool, spot]
	if tool == Garden.Tool.TROWEL:
		return "%s %s" % [tool, garden.planting_spots(spot)]
	return "%s hole %s %s" % [tool, garden.hole_at(spot), garden.hungry_squares(spot)]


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
		_is_filling = false
		_hold_spot = ""
		hold_progress = 0.0
		return
	if tool == Garden.Tool.ROD and at_fish_point:
		# Holding through a bite must not reel automatically.
		if Input.is_action_just_pressed("use_tool") and Session.has_fish_point() and Session.cork != Session.FloatState.WAITING:
			_gnome.use_rod()
		return
	if not offer.get("can", false) and not offer.is_empty() and Input.is_action_just_pressed("use_tool"):
		Sounds.play("dull", -6.0)
	if not offer.get("can", false) or _wait > 0.0:
		hold_progress = 0.0
		return
	# A press that began by filling in holes does not go on to spend compost.
	if _is_filling and (tool != Garden.Tool.HOE or not Session.garden.hole_at(target.get("spot", Vector2.INF))):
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
	# The host checks every piece taken from a node, so asking again after a lost answer is safe.
	# Held down, the shovel moves on only to where the next seed has room.
	if node_target or (spot != _last_worked and not (_last_worked != "" and offer["close"])):
		_use(spot)


func _hold_on(spot: String, delta: float) -> void:
	hold_progress += delta / HOLD_SECONDS
	if hold_progress >= 1.0:
		hold_progress = 0.0
		_hold_spot = ""
		_use(spot)


func _use(spot: String) -> void:
	_is_filling = tool == Garden.Tool.HOE and not node_target and not target["plant"] and Session.garden.hole_at(target["spot"]) != 0
	_last_worked = spot
	_wait = REPEAT_SECONDS
	_stroke = ToolModel.Stroke.new(_stroke if _swing_left > 0.0 else null)
	_swing_left = SWING_SECONDS
	var at := NodesView.work_point(Place.here.map(), Session.garden.wilds.standing[node_target]) \
		if node_target else GardenView.work_point(target["spot"])
	_work_distance = global_position.distance_to(at)
	# The pick meets the near face of the pile, short of its centre.
	if tool == Garden.Tool.PICK:
		_work_distance = maxf(0.5, _work_distance - 0.3)
	_gnome.swing_tool(tool, at)
	if node_target:
		Session.gather(node_target, tool, Vector2(_gnome.position.x, _gnome.position.z))
	else:
		Session.use_tool(tool, target["spot"], packet, dig_count)


## Whether to ask for a name. Once put off, the question waits in the journal and leaves the
## button to the brush.
func _is_unnamed(plant: int) -> bool:
	if not plant or is_brushing():
		return false
	var variety := Variety.find(Session.garden.plants[plant]["variety"])
	return variety != null and variety.is_own and not variety.is_known(Session.garden.market) and not put_off.has(variety.id)


func _find_cross(plant: int) -> void:
	cross_target = null
	cross_partner = 0
	if not plant or is_brushing():
		return
	var cross := Cross.possible(Session.garden, pollen_from, plant)
	if cross and not cross.by_wind:
		cross_target = cross
		cross_partner = pollen_from
		return
	var near := Cross.partners(Session.garden, plant)
	if near:
		cross_partner = near[0]


func is_brushing() -> bool:
	return _brush_left > 0.0


## The gnome swaps the tool in hand for a soft brush for a moment.
func _brush() -> void:
	Session.brush(brush_target, pollen_from)
	pollen_from = 0 if cross_target else brush_target if cross_partner else 0
	cross_target = null
	cross_partner = 0
	_brush_left = ToolModel.BRUSH_SECONDS
	_wait = ToolModel.BRUSH_SECONDS
	brush_target = 0
	_gnome.brush()
	_show_tool()
	_swap_dip = 0.6


func _move_hand(delta: float) -> void:
	if _brush_left > 0.0:
		_brush_left = maxf(_brush_left - delta, 0.0)
		if _brush_left <= 0.0:
			_show_tool()
	if _swing_left > 0.0:
		_swing_left = maxf(_swing_left - delta, 0.0)
		_stroke.sample(tool, 1.0 - _swing_left / SWING_SECONDS)
	_swap_dip = maxf(_swap_dip - delta * 4.0, 0.0)
	_hand.visible = not is_building and not is_reading and not _gnome.is_sitting and not Session.is_in_bed(_gnome.peer_id)
	_support.visible = tool in ToolModel.LONG and _brush_left <= 0.0 and not _gnome.is_waving()
	# Choreograph the view model in eye space, independently of the aim ray.
	var reach := _stroke.reach
	var roll := -1.35
	var active := ToolModel.BRUSH if _brush_left > 0.0 else int(tool)
	match active:
		ToolModel.BRUSH:
			var t := 1.0 - _brush_left / ToolModel.BRUSH_SECONDS
			reach = ToolModel.brush_reach(t)
			var dab := ToolModel.brush_dab(t)
			_hand.position = Vector3(0.29, -0.22, -0.49) + Vector3(-0.17, 0.19, -0.17) * reach + Vector3(0.03, 0.016, 0.0) * dab
			_hand.rotation = Vector3(0.2 + 0.16 * reach + 0.13 * dab, 0.5 + 0.2 * dab, 0.2)
			roll = -0.9
		Garden.Tool.SHOVEL:
			# Drive the blade in, lever the crossbar down and turn the scoop out.
			_hand.position = _stroke.pose(Vector3(0.405, -0.394, -0.48), Vector3(0.41, -0.14, -0.4),
				Vector3(0.41, -0.13, -0.75), Vector3(0.27, -0.29, -0.56))
			_hand.rotation = _stroke.pose(Vector3(0.06, 0.86, 0.46), Vector3(0.36, 0.44, 0.14),
				Vector3(-0.032, 0.34, 0.03), Vector3(0.45, 0.68, 1.04))
			_hand.position += Vector3(0.02, -0.125, -0.04) * _stroke.pry
			_hand.rotation.x += 0.095 * _stroke.pry
		Garden.Tool.HOE:
			# Set the edge beyond the mark and rake back towards the feet.
			_hand.position = _stroke.pose(Vector3(0.395, -0.401, -0.47), Vector3(0.39, -0.2, -0.6),
				Vector3(0.28, -0.16, -0.85), Vector3(0.36, -0.36, -0.4))
			_hand.rotation = _stroke.pose(Vector3(0.1, 0.89, -0.12), Vector3(0.74, 0.51, -0.23),
				Vector3(0.44, 0.31, -0.05), Vector3(0.27, 0.46, -0.14))
		Garden.Tool.PICK:
			_hand.position = _stroke.pose(Vector3(0.395, -0.401, -0.47), Vector3(0.475, -0.205, -0.47),
				Vector3(0.36, -0.115, -0.73), Vector3(0.33, -0.26, -0.57))
			_hand.rotation = _stroke.pose(Vector3(0.1, 0.89, -0.12), Vector3(1.01, 0.17, -0.48),
				Vector3(0.46, 0.4, -0.04), Vector3(0.51, 0.56, -0.12))
			_hand.rotation.x += 0.13 * _stroke.rebound
		Garden.Tool.HATCHET:
			_hand.position = _stroke.pose(Vector3(0.33, -0.235, -0.5), Vector3(0.44, -0.08, -0.41),
				Vector3(0.185, -0.1, -0.72), Vector3(0.17, -0.22, -0.57))
			_hand.rotation = _stroke.pose(Vector3(0.3, 0.5, 0.3), Vector3(1.34, 0.04, -0.63),
				Vector3(0.66, 0.43, -0.12), Vector3(0.47, 0.75, 0.15))
			_hand.rotation.x += 0.095 * _stroke.rebound
		Garden.Tool.ROD:
			_hand.position = Vector3(0.32, -0.235, -0.51) + Vector3(-0.08, 0.09, -0.17) * reach
			_hand.rotation = Vector3(0.38 + _held.reel_lift + 0.58 * _stroke.windup - 0.33 * _stroke.contact - 0.1 * _stroke.follow, -0.05, 0.14)
		Garden.Tool.TROWEL:
			_hand.position = _stroke.pose(Vector3(0.285, -0.228, -0.49), Vector3(0.245, -0.096, -0.54),
				Vector3(0.15, -0.125, -0.8), Vector3(0.21, -0.18, -0.57))
			_hand.rotation = _stroke.pose(Vector3(0.34, 0.66, 0.42), Vector3(0.51, 0.45, 0.28),
				Vector3(0.09, 0.37, 0.07), Vector3(0.57, 0.77, -0.52))
			_hand.rotation.z -= 0.46 * _stroke.pry
		Garden.Tool.CAN:
			_hand.position = Vector3(0.485, -0.14, -0.705) + Vector3(-0.12, 0.074, -0.09) * reach
			_hand.rotation = Vector3(-0.78 * _stroke.pour, 0.75 - 0.24 * reach, -0.06 * reach)
			roll = -0.24 + 0.3 * _stroke.pour
		Garden.Tool.BASKET:
			_hand.position = Vector3(0.45, -0.14, -0.68) + Vector3(-0.24, 0.11, -0.22) * reach
			_hand.position += Vector3(0.025, -0.09, 0.04) * _stroke.contact
			_hand.rotation = Vector3(0.18 * _stroke.follow, 0.68 - 0.27 * reach, -0.19 * _stroke.contact)
			roll = -0.55
		Garden.Tool.SHEARS:
			_hand.position = Vector3(0.32, -0.23, -0.45) + Vector3(-0.16, 0.135, -0.21) * reach
			_hand.rotation = Vector3(0.26 + 0.04 * reach, 0.61 - 0.12 * reach, 0.48 - 0.28 * reach)
			_held.snip(_stroke.snip)

	var dip := smoothstep(0.0, 1.0, _swap_dip) * (1.0 - reach)
	_hand.position.y -= 0.56 * dip
	_hand.rotation.x -= 0.55 * dip
	if Settings.head_bob and not Settings.less_motion:
		_hand.position += _gnome.step_offset() * (1.0 - reach)
	# Move along the view ray without changing the projected size. At full
	# extension the cutting edge can pass through the soil, even at a distance.
	var depth := 0.46
	if _stroke.contact > 0.0 and _work_distance > 0.0 and ToolModel.EDGES.has(active):
		var edge: Vector3 = _hand.transform * ToolModel.EDGES[active]
		var bite := 0.18 if active == Garden.Tool.SHOVEL else 0.035
		depth = lerpf(depth, (_work_distance + bite) / -edge.z, _stroke.contact)
	var lens := tan(deg_to_rad(Settings.field_of_view * 0.5)) / tan(deg_to_rad(37.5))
	_rig.scale = Vector3(lens, lens, 1.0) * depth
	_glove.basis = ToolModel.grip_basis(roll)
	if tool == Garden.Tool.SHOVEL and _brush_left <= 0.0:
		_glove.basis = Basis(Vector3.UP, PI / 2) * ToolModel.grip_basis(-2.65)
	_sleeve.position = _glove.basis * WRIST
	var elbow := Vector3(0.62, -0.56, -0.16)
	if _brush_left > 0.0:
		pass
	elif tool == Garden.Tool.CAN:
		elbow = Vector3(1.04, -0.4 + 0.11 * reach, -0.39)
	elif tool == Garden.Tool.BASKET:
		elbow = Vector3(0.85, -0.47, -0.28)
	_aim_sleeve(_sleeve, elbow)
	if _support.visible:
		_aim_sleeve(_left_sleeve, Vector3(-0.52, -0.56, -0.23), _support.position)


func _aim_sleeve(sleeve: Node3D, elbow: Vector3, grip := Vector3.ZERO) -> void:
	var cuff := _hand.transform * (grip + sleeve.position)
	var forearm := elbow - cuff
	# Keep the cuff a consistent length as the arm reaches out.
	var length := 2.6 if sleeve == _left_sleeve else 1.85
	sleeve.basis = _hand.basis.inverse() * Basis.looking_at(-forearm) * Basis.from_scale(Vector3(1.12, 1.12, length))


func watering_can() -> ToolModel:
	return _held if tool == Garden.Tool.CAN else null


func fishing_rod() -> ToolModel:
	return _held if tool == Garden.Tool.ROD and not is_brushing() else null


func cast_line() -> void:
	_stroke = ToolModel.Stroke.new()
	_swing_left = SWING_SECONDS
