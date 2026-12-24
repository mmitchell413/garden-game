class_name Builder
extends Node3D
## Planning the garden: choosing pieces, placing them, moving them and taking them back.
## Sits on the camera beside the tool belt, and raises the view so the lawn lies below like a
## plan. Session makes the changes, so this only asks.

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
const NOWHERE := Vector2i(-1, -1)

var is_open := false
var group := 0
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
var _square := NOWHERE
var _drag_from := NOWHERE
var _turns := 0
var _area := Rect2i()
var _reason := ""
## The kind of single-square piece being cleared, from the first one until the key is let go.
var _clearing: PieceKind
var _has_taken := false
## The piece a single press began to take back, when holding is switched off.
var _tapped := 0
var _waits_for_release := false
var _is_tipping := false


func setup(gnome: Gnome, belt: ToolBelt, view: BuildView) -> void:
	_gnome = gnome
	_belt = belt
	_view = view
	_choices.resize(PieceKind.GROUPS.size())
	Session.permissions_changed.connect(_on_permissions_changed)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if is_open and (patch.has("market") or patch.get("sanctuary", false) or (patch.has("firefly") and Session.garden.market.has_plan("moon_lamp"))):
			chose.emit()
		_aim())
	Session.garden_replaced.connect(_aim)
	Session.sleepers_changed.connect(func() -> void:
		if Session.is_in_bed(_gnome.peer_id):
			close())


func options() -> Array[PieceKind]:
	var kinds := PieceKind.in_group(PieceKind.GROUPS[group])
	if PieceKind.GROUPS[group] in ["decor", "wildlife"]:
		var market := Session.garden.market
		return kinds.filter(func(item: PieceKind) -> bool:
			# The last one placed stays chosen, so the next press never buys something else.
			var is_there := not item.is_craft_only() or market.crafted.has(item.id) or item.id == _choices[group]
			return market.has_plan(item.id) and is_there)
	return kinds


func kind() -> PieceKind:
	var kinds := options()
	for item in kinds:
		if item.id == _choices[group]:
			return item
	return kinds[0]


## Opens the plans with one kind of piece chosen.
func open_with(kind_id: String) -> void:
	if not Session.may_build(_gnome.peer_id) or _belt.indoors():
		Session.told.emit("Step outside to place this." if _belt.indoors() else "The host is keeping the building to themselves for now.")
		return
	var feet := Vector2(_gnome.position.x, _gnome.position.z)
	var from_lawn := (feet.abs() - MapData.GRID_HALF).max(Vector2.ZERO).length()
	if from_lawn > FARTHEST:
		Session.told.emit("Walk back to the lawn to place this.")
		return
	if from_lawn > 0.0:
		_gnome.face(atan2(feet.x, feet.y))
	group = PieceKind.GROUPS.find(PieceKind.find(kind_id).group)
	_choices[group] = kind_id
	_set_open(true)
	chose.emit()


func close() -> void:
	_set_open(false)


## Steps back once: from carrying or dragging first, and then out of the plans.
func cancel() -> void:
	if carrying or _drag_from != NOWHERE:
		_let_go()
	else:
		close()


func _set_open(open: bool) -> void:
	if is_open == open:
		return
	is_open = open
	_belt.is_building = open
	_let_go()
	hold_progress = 0.0
	_is_tipping = open and _gnome.pitch > LEAST_PITCH
	_view.show_grid(open)
	toggled.emit()


func _let_go() -> void:
	carrying = 0
	_turns = 0
	_drag_from = NOWHERE


func _on_permissions_changed() -> void:
	if is_open and not Session.may_build(_gnome.peer_id):
		close()
		Session.told.emit("The host is keeping the building to themselves for now.")


func _unhandled_input(event: InputEvent) -> void:
	if _belt.indoors() or Controls.mouse_mode != Input.MOUSE_MODE_CAPTURED or _belt.is_reading or Session.is_in_bed(_gnome.peer_id):
		return
	if event.is_action_pressed("build"):
		if is_open:
			close()
		elif Session.may_build(_gnome.peer_id):
			_set_open(true)
		else:
			Session.told.emit("The host is keeping the building to themselves for now.")
		return
	if not is_open:
		return
	for i in PieceKind.GROUPS.size():
		if event.is_action_pressed("tool_%d" % (i + 1)):
			if i == group and not carrying:
				_step_choice(1)
			else:
				_let_go()
				group = i
				chose.emit()
	for step: int in [-1, 1]:
		if event.is_action_pressed("group_next" if step > 0 else "group_previous") and not carrying:
			_let_go()
			group = posmod(group + step, PieceKind.GROUPS.size())
			chose.emit()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("next_seed") and carrying:
		_turns = (_turns + 1) % (4 if Session.garden.layout.kind_of(carrying).group == "decor" else 2)
	elif event.is_action_pressed("next_seed") or event.is_action_pressed("tool_next"):
		_step_choice(1)
	elif event.is_action_pressed("tool_previous"):
		_step_choice(-1)
	elif event.is_action_pressed("move_piece"):
		if carrying:
			_let_go()
		elif piece and Session.may_change(_gnome.peer_id, piece):
			_drag_from = NOWHERE
			carrying = piece
			_turns = 0
	elif event.is_action_pressed("use_tool"):
		if Settings.tap_to_hold and _drag_from != NOWHERE:
			_release()
		else:
			_press()
	elif event.is_action_released("use_tool") and not Settings.tap_to_hold:
		_release()
	_aim()


func _is_dragged_out() -> bool:
	return not kind().placing in [PieceKind.Placing.FIXED, PieceKind.Placing.BED]


func _step_choice(step: int) -> void:
	if carrying:
		return
	_drag_from = NOWHERE
	var kinds := options()
	_choices[group] = kinds[posmod(kinds.find(kind()) + step, kinds.size())].id
	chose.emit()


func _press() -> void:
	_aim()
	if _square == NOWHERE:
		return
	if carrying:
		if _reason == "":
			Session.move_piece(carrying, _area.position, _turns)
			_let_go()
	elif not _is_dragged_out():
		if _reason == "":
			Session.build(kind().id, _square, _square)
	else:
		_drag_from = _square


func _release() -> void:
	if _drag_from == NOWHERE:
		return
	_aim()
	if _square != NOWHERE and _reason == "":
		Session.build(kind().id, _drag_from, _square)
	_drag_from = NOWHERE


func _process(delta: float) -> void:
	_gnome.lift = lerpf(_gnome.lift, LIFT if is_open else 0.0, 1.0 - exp(-LIFT_EASE * delta))
	if not is_open:
		return
	if _is_tipping:
		_gnome.pitch = lerpf(_gnome.pitch, LEAST_PITCH - 0.03, 1.0 - exp(-LIFT_EASE * delta))
		_is_tipping = _gnome.pitch > LEAST_PITCH
	_aim()
	_hold_to_take_back(delta)


func _hold_to_take_back(delta: float) -> void:
	if _belt.is_reading:
		# The same button closes a page, so wait until it is let go.
		_tapped = 0
		_waits_for_release = true
	if _waits_for_release:
		_waits_for_release = _belt.is_reading or Input.is_action_pressed("take_back")
		hold_progress = 0.0
		return
	if Settings.tap_to_hold and Input.is_action_just_pressed("take_back"):
		_tapped = piece
	elif _tapped != piece:
		_tapped = 0
	var is_holding := Controls.mouse_mode == Input.MOUSE_MODE_CAPTURED and (Input.is_action_pressed("take_back") or _tapped > 0)
	if not is_holding:
		_has_taken = false
		_clearing = null
	# After the first square of a path or hose, sweep over the rest to clear them too.
	if _clearing and piece and Session.garden.layout.kind_of(piece) == _clearing and why_keep() == "":
		Session.take_back(piece)
		return
	if not is_holding or _has_taken or not piece or carrying or why_keep() != "":
		hold_progress = 0.0
		return
	hold_progress += delta / HOLD_SECONDS
	if hold_progress >= 1.0:
		hold_progress = 0.0
		_tapped = 0
		_has_taken = true
		var taken := Session.garden.layout.kind_of(piece)
		if taken.placing in [PieceKind.Placing.EACH, PieceKind.Placing.LINE]:
			_clearing = taken
		Session.take_back(piece)


## Works out which square is looked at, and what would happen there.
func _aim() -> void:
	if not is_open:
		return
	var garden := Session.garden
	if not garden.layout.pieces.has(carrying):
		carrying = 0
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
		var facing := 0
		if carrying and shown.group == "decor":
			facing = (garden.layout.pieces[carrying].get("facing", 0) + _turns) % 4
		_view.show_ghost(shown, _area, _reason == "", facing, carrying)
	_view.show_chosen(piece if _drag_from == NOWHERE else 0)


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
	var layers: Array[PieceKind.Layer] = [
		kind().layer, PieceKind.Layer.DECOR, PieceKind.Layer.COVER, PieceKind.Layer.SUPPORT, PieceKind.Layer.HOSE, PieceKind.Layer.GROUND,
	]
	for layer in layers:
		var id := Session.garden.layout.piece_at(layer, square)
		if id:
			return id
	return 0


## Why the piece looked at has to stay, or "" if it can be taken back.
func why_keep() -> String:
	if not Session.may_change(_gnome.peer_id, piece):
		return "Only the host can change this"
	return Session.garden.why_keep(piece)


func prompt_text() -> String:
	if _square == NOWHERE:
		return "Look at the lawn to build"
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
		var title := layout.kind_of(piece).title
		if _reason != "" and layout.kind_of(piece).group != kind().group:
			lines.append(_reason)
		if layout.kind_of(piece).waters and not piece in layout.running_sprinklers():
			lines.append("This sprinkler needs a hose from a tap")
		var keep := why_keep()
		if Session.may_change(_gnome.peer_id, piece):
			lines.append("{move_piece}   Move the %s" % title)
		if keep == "":
			var is_single := layout.kind_of(piece).placing in [PieceKind.Placing.EACH, PieceKind.Placing.LINE]
			lines.append("{hold_take_back}%s   Take back the %s%s" % [" and sweep" if is_single and not Settings.tap_to_hold else "", title, _refund_text()])
		elif _reason != "":
			# Not worth saying while something else can be built here.
			lines.append(keep)
	return "\n".join(lines)


func _price_text(from: Vector2i) -> String:
	if kind().id in ["moon_lamp", "sanctuary"] or kind().id in GardenCalendar.PRIZES:
		return "free"
	var cost := Session.garden.build_cost(kind(), from, _square, _gnome.peer_id)
	if cost == 0 and Session.garden.market.crafted.has(kind().id):
		return "from your inventory"
	if cost < 0:
		return "%d coins back" % -cost
	return "%d coins" % cost


func _refund_text() -> String:
	if Session.garden.layout.pieces[piece].get("made", false):
		return ", into your inventory"
	var refund := Session.garden.refund_of(piece)
	return ", %d coins back" % refund if refund else ""


func _is_past_limit() -> bool:
	var asked := (_square - _drag_from).abs() + Vector2i.ONE
	return asked.x > kind().most.x or asked.y > kind().most.y
