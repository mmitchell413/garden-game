class_name Builder
extends Node3D
## Planning the garden: choosing pieces, placing them, moving them and taking them back.
## Sits on the camera beside the tool belt, and raises the view so the lawn lies below like a
## plan. Session makes the changes, so this only asks.
##
## Beds, paths, water, supports and covers follow the squares of the lawn. Decorations and
## wildlife homes stand free: anywhere in the garden and in the cottage, turned any way.

signal toggled
signal chose

const LIFT := 5.5
## Looking higher than this on opening the plans shows no lawn, so the view tips down.
const LEAST_PITCH := -0.42
const LIFT_EASE := 5.0
const REACH := 22.0
## Farther than this from the lawn there is nothing to build on in view.
const FARTHEST := 14.0
const HOLD_SECONDS := 0.7
## Away from the lawn the view rises only a little, to stay below the trees.
const LOW_LIFT := 1.3
const LOW_LIFT_FROM := 4.0
const ROOM_REACH := 9.0
## How far beside a table top the view can be and still mean the top, and how far from its edge
## things stand. Tops less than this below the eyes are pointed at from the front.
const EDGE_REACH := 0.16
const EDGE_ROOM := 0.06
const EYE_ROOM := 0.15
## Anything flatter than this can be stood on. Beside a wall or a trunk, a piece goes at its foot.
const FLAT_ENOUGH := 0.6
## The view has to rise this steeply to meet the ceiling.
const LOOKING_UP := 0.12
const FROM_WALL := 0.4
## The same for what has its back to it, such as a mouse door.
const FROM_TRUNK := 0.11
## The gap behind furniture with its back to a wall.
const BEHIND := 0.1
## Holding the key turns a piece again and again after a moment.
const TURN_WAIT := 0.35
const TURN_REPEAT := 0.08
## The last two groups are not made of pieces: paint, and wallpaper for the walls of the cottage.
const WALLS := "walls"
const PAINT := PieceKind.PAINT
const NO_WALL := -1
const UNSEEN := Vector3.INF
const NOWHERE := Vector2i(-1, -1)

static var groups: Array[String] = PieceKind.GROUPS + ([PAINT, WALLS] as Array[String])

var is_open := false
var group := 0
## The wallpaper, floor or curtains last chosen, and the wall, floor or window looked at. The places
## are numbered as in Wallpaper.
var paper := Wallpaper.all()[0]
var wall := NO_WALL
## The paint shown, or "" for the finish that things come with, and the one last chosen by the player,
## which new fences go up in.
var color := ""
var fence_color := ""
## What is in hand stands with its back to a wall or a trunk.
var _is_backed := false
## The player has turned what is in hand, so it stays that way.
var _was_turned := false
## The piece looked at, or 0, and the one being moved, or 0.
var piece := 0
var carrying := 0
## 0 to 1 while a piece is being taken back.
var hold_progress := 0.0

var _gnome: Gnome
var _belt: ToolBelt
var _view: BuildView
## The kind last chosen in each group, or "" for the first. The list grows and shrinks with
## what has been crafted, so a number would not do.
var _choices: Array[String] = []
var _last_on_shelf: Dictionary[String, String] = {}
## What options() and kind() last gave, and what they were worked out from. Both are asked for
## many times a frame, and sorting every piece each time is slow once much has been crafted.
var _options: Array[PieceKind] = []
var _option: PieceKind
var _options_from: Array = []
var _square := NOWHERE
var _drag_from := NOWHERE
var _turns := 0
## For what stands free: where the view meets the ground, where a drag began, and which way the
## piece is turned. In the cottage, points count from the middle of the floor.
var _stand := UNSEEN
var _stand_from := UNSEEN
var _turn := 0.0
var _turn_left := 0.0
## The way a fence leads on from the end it joins, or zero.
var _onward := Vector3.ZERO
## The same from when the button went down, and whether a single click there builds nothing.
var _lead := Vector3.ZERO
var _was_refused := false
var _planned: Array[Dictionary] = []
var _fitting: Array[Dictionary] = []
var _box := BoxShape3D.new()
var _area := Rect2i()
var _reason := ""
## The kind of single-square piece being cleared, from the first one until the key is let go.
var _clearing: PieceKind
var _has_taken := false
## The piece a single press began to take back, when holding is switched off.
var _tapped := 0
var _waits_for_release := false
var _is_tipping := false
## The paper that was just taken down here, which is not tried again until the view moves on.
var _shown_off := ""
## What was last chosen of each sort of wallpaper, floor and curtains.
var _papers: Dictionary[String, Wallpaper] = {}


func setup(gnome: Gnome, belt: ToolBelt, view: BuildView) -> void:
	_gnome = gnome
	_belt = belt
	_view = view
	_choices.resize(groups.size())
	Session.permissions_changed.connect(_on_permissions_changed)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("walls") and is_open and is_papering():
			# The same roll is not held up again over a wall that was just cleared.
			_shown_off = paper.id if patch["walls"].has(wall) and patch["walls"][wall] == null else ""
		if is_open and (patch.has("market") or patch.get("sanctuary", false) or (patch.has("firefly") and Session.garden.market.has_plan("moon_lamp"))):
			chose.emit()
		_aim())
	Session.garden_replaced.connect(_aim)
	Session.sleepers_changed.connect(func() -> void:
		if Session.is_in_bed(_gnome.peer_id):
			close())


func is_papering() -> bool:
	return groups[group] == WALLS


func is_painting() -> bool:
	return groups[group] == PAINT


## Whether a piece is chosen, and not something to put on what is already there.
func _has_kind() -> bool:
	return not is_papering() and not is_painting()


## "" first, for the finish that things come with, and then every paint.
static func colors() -> Array[String]:
	var all: Array[String] = [""]
	for paint in PieceKind.paints():
		all.append(paint.id)
	return all


## Begins with something to see: a color that is brewed, or the one that needs no garden.
func _open_paints() -> void:
	if is_painting() and color == "" and fence_color == "":
		var brewed := Session.garden.market.paints
		color = brewed[0] if not brewed.is_empty() else colors()[1]


func has_brewed(paint: String) -> bool:
	return paint == "" or paint in Session.garden.market.paints


## The color a new piece of this kind goes up in. Fences continue in the last one, and what was
## packed up painted comes out painted.
func color_for(item: PieceKind) -> String:
	if item.takes_paint and item.is_fence and fence_color != "" and has_brewed(fence_color):
		return fence_color
	return Session.garden.market.packed_paint(item.id)


## Never called while papering or painting, when "paper" is what is chosen. Not to be changed by the caller.
func options() -> Array[PieceKind]:
	_match_options()
	return _options


## Works out the options again if anything they depend on is different.
func _match_options() -> void:
	var market := Session.garden.market
	var from := [group, _belt.in_own_home(), _choices[group], market.crafted.hash(), market.butterflies, market.fireflies, market.prizes]
	if from == _options_from:
		return
	_options_from = from
	_options = _find_options()
	_option = null
	for item in _options:
		if item.id == _choices[group]:
			_option = item
			return
	if not _options.is_empty():
		_option = _options[0]


func _find_options() -> Array[PieceKind]:
	if not groups[group] in ["decor", "wildlife"]:
		return PieceKind.in_group(groups[group])
	var inside := _belt.in_own_home()
	return available_pieces(groups[group], _choices[group]).filter(func(item: PieceKind) -> bool:
		return _location_problem(item, inside) == "")


## Browse all uses the same stock, plans and filled variants as the tray. Only the
## tray keeps a depleted selection, so another press cannot place a different item.
static func available_pieces(which: String, selected := "") -> Array[PieceKind]:
	var market := Session.garden.market
	var ready: Array[PieceKind] = []
	for item in PieceKind.in_group(which):
		if item.has_choice():
			for made: String in market.crafted.keys() + [selected]:
				var variant := PieceKind.find(made)
				if variant and variant.base == item.id and variant.filling != "" and not variant in ready:
					ready.append(variant)
		# The last one placed stays chosen, so the next press never buys something else.
		elif market.has_plan(item.id) and (not item.is_craft_only() or market.crafted.has(item.id) or item.id == selected):
			ready.append(item)
	# Sorts of decoration stay together, in the order of their tabs.
	var sorted: Array[PieceKind] = []
	for shelf in PieceKind.SHELVES:
		sorted.append_array(ready.filter(func(item: PieceKind) -> bool: return item.shelf == shelf))
	return sorted


## The sorts of decoration with something to place, while the group has more than one.
func shelves() -> Array[String]:
	var found: Array[String] = []
	for item in options():
		if item.shelf != "" and not item.shelf in found:
			found.append(item.shelf)
	return found


## Revisit the last piece on a shelf if it's still available.
func _step_shelf(step: int, wraps := true) -> bool:
	if is_papering():
		var sorts: Array = Wallpaper.DATA.keys()
		var to := sorts.find(paper.sort) + step
		if not wraps and (to < 0 or to >= sorts.size()):
			return false
		_papers[paper.sort] = paper
		var sort: String = sorts[posmod(to, sorts.size())]
		paper = _papers.get(sort, Wallpaper.all(sort)[0])
		_shown_off = ""
		chose.emit()
		return true
	if not _has_kind():
		return false
	var all := shelves()
	var next := all.find(kind().shelf) + step
	if all.size() < 2 or (not wraps and (next < 0 or next >= all.size())):
		return false
	_let_go()
	var wanted := all[posmod(next, all.size())]
	var items := options().filter(func(item: PieceKind) -> bool: return item.shelf == wanted)
	var previous := PieceKind.find(_last_on_shelf.get(wanted, ""))
	_choose(previous if previous in items else items[0])
	chose.emit()
	return true


func _choose(item: PieceKind) -> void:
	_choices[group] = item.id
	if item.shelf != "":
		_last_on_shelf[item.shelf] = item.id


func can_browse() -> bool:
	return is_open and not carrying and not _is_dragging() and groups[group] in ["decor", "wildlife"]


func next_group(step: int) -> int:
	var index := posmod(group + step, groups.size())
	while not is_offered(index):
		index = posmod(index + step, groups.size())
	return index


func kind() -> PieceKind:
	_match_options()
	return _option


## Whether there is anything in a group for where the player is.
func is_offered(which: int) -> bool:
	return groups[which] in ["decor", "wildlife", WALLS, PAINT] if _belt.in_own_home() else groups[which] != WALLS


## Whether what is chosen or carried stands free of the squares.
func is_free() -> bool:
	if not _has_kind():
		return true
	# Nothing is in hand while a group has no pieces that go indoors.
	var held := _in_hand()
	return held == null or held.is_free()


## The kind that is chosen or carried.
func _in_hand() -> PieceKind:
	return Session.garden.layout.kind_of(carrying) if carrying else kind()


func _is_dragging() -> bool:
	return _drag_from != NOWHERE or _stand_from != UNSEEN


func _is_aimed() -> bool:
	return _stand != UNSEEN if is_free() else _square != NOWHERE


func _from_lawn() -> float:
	return (Vector2(_gnome.position.x, _gnome.position.z).abs() - MapData.GRID_HALF).max(Vector2.ZERO).length()


## A plan must fit the player's location before leaving the inventory. The actual
## spot, clearance and cost are still checked when the piece is put down.
func placement_problem(wanted: PieceKind) -> String:
	if not Session.may_build(_gnome.peer_id):
		return "Only the host can build"
	if wanted.is_paint():
		return "Leave your neighbor’s home first" if _belt.indoors() and not _belt.in_own_home() else ""
	if _belt.indoors() and not _belt.in_own_home():
		return "Leave your neighbor’s home first"
	if not wanted.is_free() and _from_lawn() > FARTHEST:
		return "Walk back to the lawn"
	return _location_problem(wanted, _belt.in_own_home())


static func _location_problem(wanted: PieceKind, inside: bool) -> String:
	if wanted.hangs and not inside:
		return "Cottage wall only"
	if wanted.is_ceiling and not inside:
		return "Cottage ceiling only"
	if inside and not wanted.goes_inside:
		return "Outdoors only"
	return ""


func needs_recipe() -> bool:
	if is_open and is_painting():
		return not has_brewed(color)
	return is_open and not carrying and not is_papering() and kind().is_craft_only() and not Session.garden.market.crafted.has(kind().id)


## What the Craft page opens at.
func recipe() -> String:
	return color if is_painting() else kind().id


## Opens the plans with one kind of piece chosen.
func open_with(kind_id: String) -> void:
	var wanted := PieceKind.find(kind_id)
	var problem := placement_problem(wanted)
	if problem != "":
		Session.told.emit(problem)
		return
	if not wanted.is_free() and not wanted.is_paint():
		if _from_lawn() > 0.0:
			_gnome.face(atan2(_gnome.position.x, _gnome.position.z))
	_let_go()
	group = groups.find(wanted.group)
	if wanted.is_paint():
		color = kind_id
		fence_color = kind_id
	else:
		_choose(wanted)
	Session.stand_up()
	_set_open(true)
	_view.show_grid(not is_free())
	_aim()
	chose.emit()


func close() -> void:
	_set_open(false)


## Steps back once: from carrying or dragging first, and then out of the plans.
func cancel() -> void:
	if carrying or _is_dragging():
		_let_go()
	else:
		close()


func _set_open(open: bool) -> void:
	if is_open == open:
		return
	is_open = open
	piece = 0
	_was_turned = false
	_belt.is_building = open
	_let_go()
	hold_progress = 0.0
	if open:
		# Whatever is put down first faces the player.
		_turn = snappedf(_gnome.rotation.y, DecorSpots.TURN_STEP)
		# There are no squares to build on in the cottage or far from the lawn.
		if not kind_fits_here():
			group = groups.find("decor")
	_is_tipping = open and _gnome.pitch > LEAST_PITCH and not _belt.indoors()
	_view.show_grid(open and not is_free())
	_shown_off = ""
	if not open:
		_try_paper(NO_WALL)
		_view.try_paint(0)
	toggled.emit()


func kind_fits_here() -> bool:
	return is_offered(group) and (not _has_kind() or kind().is_free() or _from_lawn() <= FARTHEST)


func _let_go() -> void:
	if carrying:
		carrying = 0
		chose.emit()
	_stand_from = UNSEEN
	_turns = 0
	_drag_from = NOWHERE


func _on_permissions_changed() -> void:
	if is_open and not Session.may_build(_gnome.peer_id):
		close()
		Session.told.emit("The host is keeping the building to themselves for now.")


func _unhandled_input(event: InputEvent) -> void:
	if (_belt.indoors() and not _belt.in_own_home()) or Controls.mouse_mode != Input.MOUSE_MODE_CAPTURED or _belt.is_reading or Session.is_in_bed(_gnome.peer_id):
		return
	if event.is_action_pressed("build"):
		Session.stand_up()
		if is_open:
			close()
		elif Session.may_build(_gnome.peer_id):
			# Away from the lawn there is only decorating to do.
			if _from_lawn() > LOW_LIFT_FROM and is_offered(group) and not is_free():
				group = groups.find("decor")
			_set_open(true)
		else:
			Session.told.emit("The host is keeping the building to themselves for now.")
		return
	if not is_open:
		return
	for i in groups.size():
		if event.is_action_pressed("tool_%d" % (i + 1)):
			if not is_offered(i):
				continue
			if i == group and not carrying:
				if not _step_shelf(1):
					_step_choice(1)
			else:
				_let_go()
				group = i
				_open_paints()
				chose.emit()
	for step: int in [-1, 1]:
		if event.is_action_pressed("group_next" if step > 0 else "group_previous") and not carrying:
			if _step_shelf(step, false):
				get_viewport().set_input_as_handled()
				return
			_let_go()
			group = next_group(step)
			_open_paints()
			chose.emit()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("right_tool") and is_papering():
		if wall != NO_WALL and paper.sort != Wallpaper.FLOORING:
			if _may_paper_all():
				Session.hang_paper(paper.id, Wallpaper.EVERY_WALL)
			else:
				Session.told.emit(_why_not_all())
	elif event.is_action_pressed("right_tool") and is_painting():
		if piece and Session.garden.layout.kind_of(piece).is_fence and has_brewed(color):
			fence_color = color
			Session.paint(color, piece, true)
	elif event.is_action_pressed("right_tool") and is_free():
		_turn_by(1)
		_turn_left = TURN_WAIT
	elif carrying and is_free() and (event.is_action_pressed("next_seed") or event.is_action_pressed("tool_next")):
		_turn_by(1)
	elif carrying and is_free() and event.is_action_pressed("tool_previous"):
		_turn_by(-1)
	elif event.is_action_pressed("next_seed") and carrying:
		_turns = (_turns + 1) % 2
	elif event.is_action_pressed("next_seed") or event.is_action_pressed("tool_next"):
		_step_choice(1)
	elif event.is_action_pressed("tool_previous"):
		_step_choice(-1)
	elif event.is_action_pressed("move_piece") and not is_painting():
		if carrying:
			_let_go()
		elif piece and Session.may_change(_gnome.peer_id, piece):
			_drag_from = NOWHERE
			_let_go()
			carrying = piece
			if is_free():
				_turn = Session.garden.layout.pieces[piece]["turn"]
			chose.emit()
	elif event.is_action_pressed("use_tool"):
		if Settings.tap_to_hold and _is_dragging():
			_release()
		else:
			_press()
	elif event.is_action_released("use_tool") and not Settings.tap_to_hold:
		_release()
	_view.show_grid(is_open and not is_free())
	_aim()


func _turn_by(steps: int) -> void:
	_was_turned = true
	_turn = wrapf(_turn + steps * DecorSpots.TURN_STEP, -PI, PI)


func _is_dragged_out() -> bool:
	return not kind().placing in [PieceKind.Placing.FIXED, PieceKind.Placing.BED]


func _step_choice(step: int) -> void:
	if carrying:
		return
	_let_go()
	if is_papering():
		var papers := Wallpaper.all(paper.sort)
		paper = papers[posmod(papers.find(paper) + step, papers.size())]
		_shown_off = ""
		chose.emit()
		return
	if is_painting():
		var all := colors()
		color = all[posmod(all.find(color) + step, all.size())]
		fence_color = color
		chose.emit()
		return
	var kinds := options()
	_choose(kinds[posmod(kinds.find(kind()) + step, kinds.size())])
	chose.emit()


func _press() -> void:
	_aim()
	if is_papering():
		if wall != NO_WALL and _reason == "":
			Session.hang_paper(paper.id, wall)
		return
	if is_painting():
		if piece and _reason == "":
			fence_color = color
			Session.paint(color, piece)
		return
	if not _is_aimed():
		return
	if is_free():
		_press_free()
	elif carrying:
		if _reason == "":
			Session.move_piece(carrying, _area.position, _turns)
			_let_go()
	elif not _is_dragged_out():
		if _reason == "":
			Session.build(kind().id, _square, _square)
	else:
		_drag_from = _square


func _press_free() -> void:
	if not carrying and _is_dragged_out():
		_stand_from = _stand
		_lead = _onward
		_was_refused = _reason != ""
	elif _reason == "" and carrying:
		Session.arrange(carrying, _stand, _turn)
		_let_go()
	elif _reason == "":
		Session.decorate(kind().id, _stand, _stand, _turn, _belt.in_own_home(), color_for(kind()))


func _release() -> void:
	if not _is_dragging():
		return
	_aim()
	if _stand_from != UNSEEN:
		if _stand != UNSEEN and _reason == "":
			Session.decorate(kind().id, _stand_from, _drag_end(), _turn, _belt.in_own_home(), color_for(kind()))
		_stand_from = UNSEEN
		return
	if _square != NOWHERE and _reason == "":
		Session.build(kind().id, _drag_from, _square)
	_drag_from = NOWHERE


func _process(delta: float) -> void:
	_gnome.lift = lerpf(_gnome.lift, _lift_here() if is_open else 0.0, 1.0 - exp(-LIFT_EASE * delta))
	if not is_open:
		return
	if _is_tipping:
		_gnome.pitch = lerpf(_gnome.pitch, LEAST_PITCH - 0.03, 1.0 - exp(-LIFT_EASE * delta))
		_is_tipping = _gnome.pitch > LEAST_PITCH
	if is_free() and _has_kind() and Controls.mouse_mode == Input.MOUSE_MODE_CAPTURED and not _belt.is_reading and Input.is_action_pressed("right_tool"):
		_turn_left -= delta
		if _turn_left <= 0.0:
			_turn_left = TURN_REPEAT
			_turn_by(1)
	_aim()
	if not is_painting():
		_hold_to_take_back(delta)


## High over the lawn, a little higher elsewhere, and at eye level under a roof.
func _lift_here() -> float:
	if _belt.indoors():
		return 0.0
	if not is_free() or _from_lawn() < LOW_LIFT_FROM:
		return LIFT
	var eyes := _gnome.position + Vector3.UP * Gnome.EYE_HEIGHT
	var hit := _cast(eyes, eyes + Vector3.UP * (LOW_LIFT + 0.3))
	return LOW_LIFT if hit.is_empty() else maxf(hit["position"].y - eyes.y - 0.3, 0.0)


func _hold_to_take_back(delta: float) -> void:
	if _belt.is_reading:
		# The same button closes a page, so wait until it is let go.
		_tapped = 0
		_waits_for_release = true
	if _waits_for_release:
		_waits_for_release = _belt.is_reading or Input.is_action_pressed("take_back")
		hold_progress = 0.0
		return
	# Walls count from one here, since no piece is number 0.
	var held := wall + 1 if is_papering() else piece
	if Settings.tap_to_hold and Input.is_action_just_pressed("take_back"):
		_tapped = held
	elif _tapped != held:
		_tapped = 0
	var is_holding := Controls.mouse_mode == Input.MOUSE_MODE_CAPTURED and (Input.is_action_pressed("take_back") or _tapped > 0)
	if not is_holding:
		_has_taken = false
		_clearing = null
	# After the first square of a path or hose, sweep over the rest to clear them too.
	if _clearing and piece and Session.garden.layout.kind_of(piece) == _clearing and why_keep() == "":
		Session.take_back(piece)
		return
	if not is_holding or _has_taken or not held or carrying or why_keep() != "":
		hold_progress = 0.0
		return
	hold_progress += delta / HOLD_SECONDS
	if hold_progress >= 1.0:
		hold_progress = 0.0
		_tapped = 0
		_has_taken = true
		if is_papering():
			Session.hang_paper("", wall)
			return
		var taken := Session.garden.layout.kind_of(piece)
		if taken.placing in [PieceKind.Placing.EACH, PieceKind.Placing.LINE]:
			_clearing = taken
		Session.take_back(piece)


## Works out which square is looked at, and what would happen there.
func _aim() -> void:
	if not is_open:
		return
	var garden := Session.garden
	if carrying and not garden.layout.pieces.has(carrying):
		# A neighbor took it back. Restore the chosen shelf and its controls.
		_let_go()
	if is_papering():
		_view.try_paint(0)
		_aim_at_wall()
		return
	_try_paper(NO_WALL)
	if is_painting():
		_aim_at_paint()
		return
	_view.try_paint(0)
	if is_free():
		_aim_free()
		return
	_square = _looked_at()
	piece = _piece_at(_square) if _square != NOWHERE and not carrying else 0
	if _square == NOWHERE:
		_reason = "Look at the lawn"
		_view.hide_ghost()
		return
	var shown := garden.layout.kind_of(carrying) if carrying else kind()
	if carrying:
		_area = garden.moved_area(carrying, _square, _turns % 2 == 1)
		_reason = garden.why_not_move(carrying, _area)
	else:
		var from := _drag_from if _drag_from != NOWHERE else _square
		_area = garden.building_area(shown, from, _square)
		_reason = garden.why_not_build(shown, from, _square, _gnome.peer_id)
	if piece and _reason != "" and _drag_from == NOWHERE:
		# Nothing is wrong: this is something to move or take back.
		_view.hide_ghost()
	else:
		_view.show_ghost(shown, _area, _reason == "")
	_view.show_chosen(piece if _drag_from == NOWHERE else 0)


## The same for wallpaper. The roll comes partway down the wall looked at, to see how it goes.
func _aim_at_wall() -> void:
	_square = NOWHERE
	_stand = UNSEEN
	piece = 0
	_view.hide_ghost()
	_view.show_chosen(0)
	var before := wall
	wall = NO_WALL
	if not _belt.in_own_home():
		# Out through the door, so on to something that can be placed there.
		group = groups.find("decor")
		_try_paper(NO_WALL)
		chose.emit()
		return
	var ray := PhysicsRayQueryParameters3D.create(global_position, global_position - global_basis.z * ROOM_REACH, Gnome.WORLD_LAYER, _view.free_bodies())
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and absf(hit["normal"].y) < 0.3:
		wall = Wallpaper.wall_facing(hit["normal"])
	if paper.sort == Wallpaper.FLOORING:
		# There is only one floor, wherever the view goes.
		wall = Wallpaper.FLOOR
	elif paper.sort == Wallpaper.CURTAINS:
		wall = Wallpaper.WINDOWS.get(wall, NO_WALL)
	if wall != before:
		_shown_off = ""
	_reason = "Look at a %s" % ("window" if paper.sort == Wallpaper.CURTAINS else "wall") if wall == NO_WALL else Session.garden.why_not_paper(paper.id, wall, _gnome.peer_id)
	_try_paper(NO_WALL if _shown_off == paper.id else wall)


## The same for paint. What is looked at shows the color before it is painted.
func _aim_at_paint() -> void:
	_square = NOWHERE
	_stand = UNSEEN
	hold_progress = 0.0
	_view.hide_ghost()
	var hit := _cast(global_position, global_position - global_basis.z * (ROOM_REACH if _belt.indoors() else REACH))
	var reach := ROOM_REACH if _belt.indoors() else REACH
	if not hit.is_empty():
		reach = global_position.distance_to(hit["position"]) + 0.5
	piece = _view.looked_at(global_position, -global_basis.z, reach)
	_reason = "Look at something to paint"
	var is_paintable := piece != 0 and Session.garden.layout.kind_of(piece).takes_paint
	if piece:
		_reason = Session.garden.why_not_paint(color, piece, false, _gnome.peer_id)
	_view.try_paint(piece if is_paintable and Session.may_change(_gnome.peer_id, piece) else 0, color)
	_view.show_chosen(piece if is_paintable else 0)


func _try_paper(on: int) -> void:
	var room := get_tree().get_first_node_in_group(&"papered_room") if is_inside_tree() else null
	if room:
		room.try_paper(on, paper.id if on != NO_WALL else "")


## The walls that would change if the whole room got this paper.
func _others_to_paper() -> Array[int]:
	return Session.garden.walls_to_paper(paper.id, Wallpaper.EVERY_WALL, _gnome.peer_id)


func _may_paper_all() -> bool:
	return Session.garden.why_not_paper(paper.id, Wallpaper.EVERY_WALL, _gnome.peer_id) == ""


func _why_not_all() -> String:
	var others := _others_to_paper()
	if others.is_empty():
		return Session.garden.why_not_paper(paper.id, Wallpaper.EVERY_WALL, _gnome.peer_id)
	return "%s %s %s %d coins, and you have %d" % ["Curtains for" if paper.sort == Wallpaper.CURTAINS else "Papering", _words_for(others), "cost" if paper.sort == Wallpaper.CURTAINS else "costs", Session.garden.paper_cost(paper.id, others), Session.garden.market.coins]


func _words_for(others: Array[int]) -> String:
	if paper.sort == Wallpaper.CURTAINS:
		if others.size() == Wallpaper.WINDOWS.size():
			return "every window"
		for one: int in Wallpaper.WINDOWS.values():
			if not one in others and Session.garden.paper_on(one) != paper.id:
				return "the window you can change" if others.size() == 1 else "the %d windows you can change" % others.size()
		if wall in others:
			return "every window"
		return "one more window" if others.size() == 1 else "the other windows"
	if others.size() == Wallpaper.WALLS:
		return "the whole room"
	for one in Wallpaper.WALLS:
		if not one in others and Session.garden.paper_on(one) != paper.id:
			# Somebody else has hung that one.
			return "the wall you can change" if others.size() == 1 else "the %d walls you can change" % others.size()
	if wall in others:
		return "every wall"
	return "the last wall" if others.size() == 1 else "all the other walls"


## The same for what stands free.
func _aim_free() -> void:
	var garden := Session.garden
	var inside := _belt.in_own_home()
	_square = NOWHERE
	_onward = Vector3.ZERO
	var held := _in_hand()
	_stand = _wall_looked_at() if held.hangs else _ceiling_looked_at() if held.is_ceiling else _top_looked_at() if held.is_small else UNSEEN
	if _stand == UNSEEN and not held.hangs and not held.is_ceiling:
		_stand = _ground_looked_at()
	var reach := ROOM_REACH if inside else REACH
	if _stand != UNSEEN:
		reach = global_position.distance_to(_stand + _origin()) + 0.5
	piece = 0 if carrying or _is_dragging() else _view.looked_at(global_position, -global_basis.z, reach)
	if _stand == UNSEEN:
		_reason = "Look at the floor" if inside else "Look at the ground"
		if held.hangs:
			_reason = "Look at a wall" if inside else "This hangs on a wall in the cottage"
		elif held.is_ceiling:
			_reason = "Look up at the ceiling" if inside else "This hangs from the ceiling of the cottage"
		_view.hide_ghost()
		_view.show_chosen(piece)
		return
	_stand = DecorSpots.waded(held, _stand) if not inside else _stand
	if held.wades and not held.seats.is_empty() and not carrying and not _was_turned:
		# Its seats look out over the water.
		var out := Place.here.map().pond - DecorSpots.flat(_stand)
		_turn = snappedf(atan2(out.x, out.y), DecorSpots.TURN_STEP)
	if inside and not held.hangs:
		var sample := garden.moved_decor(carrying, _stand, _turn) if carrying else DecorSpots.create(kind(), _stand, _turn, true)
		if not carrying and kind().placing == PieceKind.Placing.LINE:
			sample["length"] = DecorSpots.PANEL_DEPTH
		# Something on a shelf can touch the wall behind it.
		_stand = DecorSpots.slid_in(sample, DecorSpots.WALLS if DecorSpots.is_on_any(garden, sample) else DecorSpots.ROOM_HALF)
	if held.is_fence and held.placing == PieceKind.Placing.FIXED:
		_onward = _join_gate()
	if carrying:
		_planned = [garden.moved_decor(carrying, _stand, _turn)]
		_reason = garden.why_not_arrange(carrying, _stand, _turn)
	else:
		if held.placing == PieceKind.Placing.LINE:
			var join := DecorSpots.joined(garden, _stand, inside, DecorSpots.JOIN_REACH, 0, held.id == DecorSpots.CHANNEL)
			_stand = join[0]
			if not _is_dragging():
				_onward = join[1]
			elif _is_short():
				_onward = _lead
		_planned = DecorSpots.plan(kind(), _stand_from if _is_dragging() else _stand, _drag_end(), _turn, inside, Place.here.map())
		if color_for(held) != "":
			for one in _planned:
				one["paint"] = color_for(held)
		_fitting = garden.with_room(_planned)
		_reason = garden.why_not_decorate(_planned, _fitting)
		if _is_short() and _was_refused:
			_reason = "Drag to where %s should end" % ("the water" if held.id == DecorSpots.CHANNEL else "the fence")
	if _reason == "":
		_reason = _why_no_space()
	if not piece and not carrying and not _is_dragging() and _reason != "":
		piece = _building_at(_stand)
	var below: Dictionary = garden.layout.pieces.get(piece, {})
	if piece and (garden.layout.kind_of(piece).is_rug and not held.is_rug or DecorSpots.is_free(below) and DecorSpots.is_on(_planned[0], below)):
		# Things stand on mats and tables, and those can still be moved when nothing fits here.
		if _reason == "" and not DecorSpots.is_on(_planned[0], below):
			piece = 0
	elif piece and held.is_rug and _reason == "":
		# A blanket goes under a tent or a table that stands here already.
		piece = 0
	elif piece and _onward == Vector3.ZERO:
		var there := garden.layout.kind_of(piece)
		_reason = "There is no room on the %s for this" % there.title if held.is_small and _is_full(there) else "There is already %s here" % there.with_article()
	if not piece and not carrying and not inside and _reason != "":
		# A bed or a tap that is in the way can be moved from here too.
		piece = _piece_at(MapData.square_at(_stand))
		if piece and garden.layout.kind_of(piece).paving:
			piece = 0
	if piece and _reason != "":
		_view.hide_ghost()
	else:
		if carrying:
			_fitting = _planned
		if _reason != "":
			_fitting = []
		_view.show_free_ghost(_planned, _fitting)
	_view.show_chosen(piece)


## The building whose floor this is. Its walls and roof may be out of sight.
func _building_at(stand: Vector3) -> int:
	var pieces := Session.garden.layout.pieces
	for id in pieces:
		if DecorSpots.is_free(pieces[id]) and Session.garden.layout.kind_of(id).is_building and pieces[id]["inside"] == _belt.in_own_home():
			var at: Vector3 = (stand - pieces[id]["stand"]).rotated(Vector3.UP, -float(pieces[id]["turn"]))
			if absf(at.y) < 0.8 and Building.is_on_floor(Session.garden.layout.kind_of(id), DecorSpots.flat(at)):
				return id
	return 0


## Furniture that looks as if small things could go on it, but is taken up by its own.
func _is_full(there: PieceKind) -> bool:
	return there.top == Vector3.ZERO and there.shelf in ["tables", "storage"]


## Where a fence would end. One press without a drag leads on from the fence it joins.
func _drag_end() -> Vector3:
	if _onward == Vector3.ZERO:
		return _stand
	var end := (_stand_from if _is_dragging() else _stand) + _onward * DecorSpots.PANEL
	var map := Place.here.map()
	if not _belt.in_own_home() and absf(_stand.y - map.height_at(_stand.x, _stand.z)) < DecorSpots.RAISED:
		end.y = map.height_at(end.x, end.z)
	return end


## Whether a drag has gone nowhere yet, so letting go counts as a click.
func _is_short() -> bool:
	return _stand_from != UNSEEN and DecorSpots.flat(_stand).distance_to(DecorSpots.flat(_stand_from)) < DecorSpots.SHORTEST_PANEL


## Turns a gate into line with the fence it is held beside. Returns the way the fence leads on.
func _join_gate() -> Vector3:
	var gate := DecorSpots.create(_in_hand(), _stand, _turn, _belt.in_own_home())
	var joined := DecorSpots.gate_joined(Session.garden, gate, carrying)
	if joined["stand"] == gate["stand"]:
		return Vector3.ZERO
	_stand = joined["stand"]
	_turn = joined["turn"]
	return Vector3.RIGHT.rotated(Vector3.UP, _turn)


## The point on a wall of the cottage that a piece would hang from, facing into the room.
func _wall_looked_at() -> Vector3:
	if not _belt.in_own_home():
		return UNSEEN
	var hit := _cast(global_position, global_position - global_basis.z * ROOM_REACH)
	if hit.is_empty() or absf(hit["normal"].y) > 0.3:
		return UNSEEN
	_turn = atan2(hit["normal"].x, hit["normal"].z)
	return hit["position"] - _origin() + Vector3.DOWN * _in_hand().tall / 2.0


## Straight above, wherever the view meets the room. Looking level hangs it up ahead.
func _ceiling_looked_at() -> Vector3:
	if not _belt.in_own_home():
		return UNSEEN
	var from := global_position - _origin()
	var way := -global_basis.z
	if way.y < LOOKING_UP:
		return UNSEEN
	return DecorSpots.under_ceiling(from + way * (DecorSpots.BEAM_LOW - from.y) / way.y)


func _origin() -> Vector3:
	return MapData.ROOM if _belt.in_own_home() else Vector3.ZERO


## The ground, boards or floor in the middle of the view, or UNSEEN.
## Something small goes on top of a table, also when the view only meets its edge.
func _top_looked_at() -> Vector3:
	var best := UNSEEN
	var nearest := ROOM_REACH if _belt.in_own_home() else REACH
	for id in Session.garden.layout.pieces:
		var below := Session.garden.layout.pieces[id]
		if id == carrying or not DecorSpots.is_free(below) or below["inside"] != _belt.in_own_home():
			continue
		var surface := PieceKind.find(below["kind"])
		var top := surface.top
		if top == Vector3.ZERO:
			continue
		var pose := BuildView.pose_of(below)
		pose.origin += pose.basis * Vector3(surface.top_offset.x, 0.0, surface.top_offset.y)
		var from := pose.affine_inverse() * global_position
		var way := pose.basis.inverse() * -global_basis.z
		var half := Vector2(below.get("length", top.x), top.z) / 2.0
		var share := (top.y - from.y) / way.y if way.y < -0.02 else -1.0
		var at := from + way * share
		if from.y < top.y + EYE_ROOM:
			# Too high up to see onto, such as a bookcase: look at its upper edge.
			share = -from.z / way.z if absf(way.z) > 0.02 else -1.0
			at = from + way * share
			if at.y < top.y - 0.45 or at.y > top.y + 0.35:
				continue
		if share < 0.0:
			continue
		if share < nearest and absf(at.x) < half.x + EDGE_REACH and absf(at.z) < half.y + EDGE_REACH:
			nearest = share
			at = Vector3(clampf(at.x, -half.x + EDGE_ROOM, half.x - EDGE_ROOM), top.y, clampf(at.z, -half.y + EDGE_ROOM, half.y - EDGE_ROOM))
			best = pose * at - _origin()
	return best


func _ground_looked_at() -> Vector3:
	_is_backed = false
	var from := global_position
	var hit := _cast(from, from - global_basis.z * (ROOM_REACH if _belt.indoors() else REACH))
	if hit.is_empty():
		return UNSEEN
	var normal: Vector3 = hit["normal"]
	if normal.y < FLAT_ENOUGH:
		var away := Vector3(normal.x, 0.0, normal.z).normalized()
		_is_backed = _in_hand().is_backed
		if _is_backed:
			_turn = atan2(away.x, away.z)
		var beside: Vector3 = hit["position"] + away * _from_wall()
		if _is_backed and not _in_hand().is_small and _belt.in_own_home():
			beside += away * DecorSpots.past_shelves(_in_hand(), hit["position"] - _origin(), _turn)
		hit = _cast(beside, beside + Vector3.DOWN * 8.0)
		if hit.is_empty() or hit["normal"].y < FLAT_ENOUGH:
			return UNSEEN
	return hit["position"] - _origin()


## How far from a wall or a trunk the middle of the piece in hand stands. Furniture goes right up
## to it.
func _from_wall() -> float:
	if not _is_backed:
		return FROM_WALL
	return FROM_TRUNK if _in_hand().is_small else _in_hand().foot.y / 2.0 + BEHIND


## What a line meets first, looking past everything that stands free, apart from tables while
## something small is in hand.
func _cast(from: Vector3, to: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(from, to, Gnome.WORLD_LAYER, _view.free_bodies(is_open and _has_kind() and _in_hand().is_small, carrying))
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		# A line can slip through exactly where two triangles of the ground meet.
		ray.from += Vector3(0.004, 0.0, 0.0027)
		ray.to += Vector3(0.004, 0.0, 0.0027)
		hit = get_world_3d().direct_space_state.intersect_ray(ray)
	return hit


## Why a wall, a tree or the player is in the way, or "". Fences may run right up to things.
func _why_no_space() -> String:
	for one in _planned:
		if DecorSpots.is_over(one, _gnome.position):
			return "Step aside first"
	var held := _in_hand()
	if _planned[0].has("length") or held.hangs or held.is_ceiling or held.wades or (_is_backed and held.is_small) or DecorSpots.is_on_any(Session.garden, _planned[0]):
		return ""
	var foot := DecorSpots.foot_of(_planned[0])
	# Tall furniture against a wall can meet a window sill or a shelf higher up.
	var high := maxf(held.tall - 0.35, 0.5) if _is_backed else 0.5
	# Buildings have walls all around, so nothing can reach in at their edges.
	var share := 1.9 if held.is_building else 1.5
	_box.size = Vector3(foot.half.x * share, high, foot.half.y * share)
	var space := PhysicsShapeQueryParameters3D.new()
	space.shape = _box
	space.transform = BuildView.pose_of(_planned[0]).translated_local(Vector3.UP * (0.3 + high / 2.0))
	space.collision_mask = Gnome.WORLD_LAYER
	space.exclude = _view.free_bodies()
	return "" if get_world_3d().direct_space_state.intersect_shape(space, 1).is_empty() else "Something is in the way"


func _looked_at() -> Vector2i:
	var from := global_position
	var direction := -global_basis.z
	if direction.y > -0.02:
		return NOWHERE
	var at := from + direction * (from.y / -direction.y)
	var square := MapData.square_at(at)
	# The top of a bed is met before the ground behind it.
	for bed_kind in PieceKind.in_group("beds"):
		var above := from + direction * ((from.y - bed_kind.height) / -direction.y)
		var bed := Session.garden.layout.bed_at(MapData.square_at(above))
		if bed and Session.garden.layout.kind_of(bed) == bed_kind:
			at = above
			square = MapData.square_at(above)
			break
	if not Layout.LAWN.has_point(square):
		# A drag that runs past the edge still counts, up to the edge.
		if _drag_from == NOWHERE:
			return NOWHERE
		square = square.clamp(Vector2i.ZERO, Layout.SQUARES - Vector2i.ONE)
	return square if at.distance_to(from) < REACH or _drag_from != NOWHERE else NOWHERE


## Prefers a piece of the sort being placed, and then whatever is uppermost.
func _piece_at(square: Vector2i) -> int:
	var layout := Session.garden.layout
	if not kind().is_free():
		var same := layout.piece_at(kind().layer, square)
		if same:
			return same
		var decoration := _view.looked_at(global_position, -global_basis.z, REACH)
		if decoration:
			return decoration
	var layers: Array[PieceKind.Layer] = [PieceKind.Layer.COVER, PieceKind.Layer.SUPPORT, PieceKind.Layer.HOSE, PieceKind.Layer.GROUND]
	for layer in layers:
		var id := layout.piece_at(layer, square)
		if id:
			return id
	return 0


## Why the piece looked at has to stay, or "" if it can be taken back.
func why_keep() -> String:
	if is_papering():
		return Session.garden.why_not_paper("", wall, _gnome.peer_id)
	if not Session.may_change(_gnome.peer_id, piece):
		return "Only the host can change this"
	return Session.garden.why_keep(piece)


func prompt_text() -> String:
	if is_papering():
		return _paper_prompt()
	if is_painting():
		return _paint_prompt()
	if is_free():
		return _free_prompt()
	if _square == NOWHERE:
		return "Look at the lawn to build" if _from_lawn() <= 0.0 else "Look at the lawn to build, or choose Decor to decorate here"
	if carrying:
		var put := "{use_tool}   Put it down here" if _reason == "" else _reason
		return "%s\n{next_seed}   Turn it        {move_piece}   Leave it where it was" % put
	if _drag_from != NOWHERE and _drag_from != _square:
		if _reason != "":
			return _reason
		var is_largest := kind().placing == PieceKind.Placing.AREA and _is_past_limit()
		return "%s   %d × %d%s, %s" % ["{use_tool} again to build" if Settings.tap_to_hold else "Let go to build", _area.size.x, _area.size.y, ", the largest bed" if is_largest else "",
			_price_text(_drag_from)]
	var lines: Array[String] = []
	if _reason == "" and Session.garden.rebuilt_bed(kind(), _square, _square):
		lines.append("{use_tool}   Turn it into %s, %s" % [kind().with_article(), _price_text(_square)])
	elif _reason == "":
		lines.append("%s   Build %s, %s" % ["{drag}" if _is_dragged_out() else "{use_tool}", kind().with_article(), _price_text(_square)])
	elif not piece:
		lines.append(_reason)
	if piece:
		var layout := Session.garden.layout
		if _reason != "" and layout.kind_of(piece).group != kind().group:
			lines.append(_reason)
		if layout.kind_of(piece).waters and not piece in layout.running_sprinklers():
			lines.append("This sprinkler needs a hose from a tap")
		lines.append_array(_piece_lines())
	return "\n".join(lines)


## The tray already identifies the item and shows stock. Keep the immediate
## charge on the action, including the first purchase after stock runs out.
func tray_prompt() -> String:
	if _has_kind() and is_free():
		return _free_prompt(true)
	return prompt_text()


func _free_prompt(compact := false) -> String:
	if carrying:
		var put := _reason if _reason != "" else "{use_tool}   Put it down here"
		return "%s\n%s{move_piece}   Leave it where it was" % [put, "" if _in_hand().hangs else "{right_tool}   Turn it        "]
	if _is_dragging():
		if _reason != "":
			return _reason
		var short := " (you have %d)" % _fitting.size() if kind().is_craft_only() and _fitting.size() == Session.garden.market.crafted.get(kind().id, 0) and _planned.size() > _fitting.size() else ""
		return "%s   %d %s%s, %s" % ["{use_tool} again to build" if Settings.tap_to_hold else "Let go to build",
			_fitting.size(), ("piece" if kind().id == DecorSpots.CHANNEL else "panel") + ("" if _fitting.size() == 1 else "s"), short, _free_price()]
	var lines: Array[String] = []
	if _reason == "":
		var turn := "        {right_tool}   Turn it" if _onward == Vector3.ZERO and not kind().hangs else ""
		var use := "{drag}" if _is_dragged_out() else "{use_tool}"
		if compact:
			var cost := Session.garden.decor_cost(kind(), _fitting.size())
			lines.append(use + "   Place" + (" for %d coins" % cost if cost else ""))
			if turn != "":
				lines.append("{right_tool}   Turn")
		else:
			lines.append("%s   Place %s, %s%s" % [use, kind().with_article(), _free_price(), turn])
	elif not piece or not Session.garden.layout.kind_of(piece).is_free() or (kind().is_small and (Session.garden.layout.kind_of(piece).top != Vector3.ZERO or _is_full(Session.garden.layout.kind_of(piece)))):
		lines.append(_reason)
	if piece:
		lines.append_array(_piece_lines())
	return "\n".join(lines)


func _paper_prompt() -> String:
	if wall == NO_WALL:
		return "Look at a %s to try %s" % ["window" if paper.sort == Wallpaper.CURTAINS else "wall", paper.title]
	var garden := Session.garden
	var lines: Array[String] = [_reason]
	if _reason == "":
		lines[0] = "{use_tool}   %s %s here, %s" % ["Lay" if paper.sort == Wallpaper.FLOORING else "Hang", paper.title, _coins_text(garden.paper_cost(paper.id, garden.walls_to_paper(paper.id, wall, _gnome.peer_id)))]
	var others := _others_to_paper()
	if not others.is_empty() and others != ([wall] as Array[int]):
		if _may_paper_all():
			lines.append("{right_tool}   %s %s, %s" % ["Hang them at" if paper.sort == Wallpaper.CURTAINS else "Paper", _words_for(others), _coins_text(garden.paper_cost(paper.id, others))])
		elif _reason == "" or not wall in others:
			lines.append(_why_not_all())
	if garden.walls.has(wall) and why_keep() == "":
		lines.append("{hold_take_back}   Take %s %s, %s" % ["up" if paper.sort == Wallpaper.FLOORING else "down", Wallpaper.find(garden.paper_on(wall)).title, _coins_text(-int(garden.walls[wall]["paid"]))])
	if lines.size() > 1 and garden.paper_on(wall) == paper.id:
		# The other lines already say what hangs here.
		lines.remove_at(0)
	return "\n".join(lines)


func _paint_prompt() -> String:
	var garden := Session.garden
	var finish := PieceKind.find(color).title if color != "" else "original finish"
	if not piece:
		return "Look at something you have placed to try %s" % finish if color != "" else "Look at something painted to take its paint off"
	var looked := garden.layout.kind_of(piece)
	if not looked.takes_paint:
		return "The %s %s own colors" % [looked.title, "keep their" if looked.is_plural else "keeps its"]
	if not Session.may_change(_gnome.peer_id, piece):
		return "Only the host can paint this"
	if not has_brewed(color):
		return "%s, not brewed yet" % PieceKind.find(color).label()
	var lines: Array[String] = [_reason]
	if _reason == "":
		lines[0] = "{use_tool}   Paint the %s %s" % [looked.title, finish.trim_suffix(" paint")] if color != "" else "{use_tool}   Bring back the original finish"
	if looked.is_fence:
		var rest := garden.pieces_to_paint(color, piece, true, _gnome.peer_id)
		if rest.size() > (1 if _reason == "" else 0):
			lines.append("{right_tool}   %s the whole fence" % ("Paint" if color != "" else "Restore"))
	return "\n".join(lines)


func _coins_text(cost: int) -> String:
	return "%d coins back" % -cost if cost < 0 else "%d coins" % cost if cost else "at no cost"


## What can be done with the piece looked at.
func _piece_lines() -> Array[String]:
	var lines: Array[String] = []
	var looked := Session.garden.layout.kind_of(piece)
	if Session.may_change(_gnome.peer_id, piece):
		var is_full := looked.is_building and not DecorSpots.riders(Session.garden.layout, piece).is_empty()
		lines.append("{move_piece}   Move the %s%s" % [looked.title, " and what is inside" if is_full else ""])
	var keep := why_keep()
	if keep == "":
		var is_single := looked.placing in [PieceKind.Placing.EACH, PieceKind.Placing.LINE]
		# Move already names the target. Keep its return destination legible on a controller.
		lines.append("{hold_take_back}%s   Take back%s" % [" and sweep" if is_single and not Settings.tap_to_hold else "", _refund_text()])
	elif _reason != "" and looked.is_free() == is_free():
		# Not worth saying while something else can be built here.
		lines.append(keep)
	return lines


func _free_price() -> String:
	var garden := Session.garden
	if kind().cost == 0 and not kind().is_craft_only():
		return "free"
	var cost := garden.decor_cost(kind(), _fitting.size())
	return "%d coins" % cost if cost else "from your inventory"


func _price_text(from: Vector2i) -> String:
	var cost := Session.garden.build_cost(kind(), from, _square, _gnome.peer_id)
	if cost < 0:
		return "%d coins back" % -cost
	return "%d coins" % cost


func _refund_text() -> String:
	if Session.garden.layout.pieces[piece].get("made", false):
		return " to inventory"
	var refund := Session.garden.refund_of(piece)
	return " for %d coins" % refund if refund else ""


func _is_past_limit() -> bool:
	var asked := (_square - _drag_from).abs() + Vector2i.ONE
	return asked.x > kind().most.x or asked.y > kind().most.y
