class_name CardFocus
extends Node
## Moves a controller or the arrow keys through the buttons of a card row by row. Add it to the card.
##
## Godot goes to the button whose edge is nearest. Beside a row of small buttons that is often the
## wide reply above it, which left some buttons out of reach. This follows the rows and columns that
## the card is built from instead: left and right stay in the row, up and down go to the next one.

const SIDES: Dictionary[String, Side] = {
	"ui_left": SIDE_LEFT, "ui_up": SIDE_TOP, "ui_right": SIDE_RIGHT, "ui_down": SIDE_BOTTOM,
}


## Runs before Godot moves the focus. Cards change while they are open, so look again every time.
func _input(event: InputEvent) -> void:
	var card := get_parent() as Control
	if not card.is_visible_in_tree():
		return
	var focused := get_viewport().gui_get_focus_owner()
	if not focused or not card.is_ancestor_of(focused):
		return
	for action in SIDES:
		if event.is_action(action):
			var next := beside(card, focused, SIDES[action])
			focused.set_focus_neighbor(SIDES[action], focused.get_path_to(next if next else focused))


## The control on this side of another one, or null at the edge of the card.
static func beside(card: Control, from: Control, side: Side) -> Control:
	var is_across := side in [SIDE_LEFT, SIDE_RIGHT]
	var step := -1 if side in [SIDE_LEFT, SIDE_TOP] else 1
	var part := from
	while part != card:
		var box := part.get_parent() as Control
		for line in _lines_after(box, part, is_across, step):
			var found: Array[Control] = []
			for child in line:
				_enter(child, is_across, step, found)
			if not found.is_empty():
				return _nearest(found, from, is_across)
		part = box
	return null


## What lies past a part of a box in this direction, one row or column at a time, nearest first.
static func _lines_after(box: Control, part: Control, is_across: bool, step: int) -> Array[Array]:
	var parts := _shown(box)
	var at := parts.find(part)
	var lines: Array[Array] = []
	if box is GridContainer:
		var columns: int = box.columns
		var column := at % columns
		if is_across:
			for i in range(column + step, columns if step > 0 else -1, step):
				var index := at - column + i
				if index < parts.size():
					lines.append([parts[index]])
		else:
			var rows := ceili(parts.size() / float(columns))
			for row in range(at / columns + step, rows if step > 0 else -1, step):
				lines.append(parts.slice(row * columns, (row + 1) * columns))
	elif box is BoxContainer and box.vertical != is_across:
		for i in range(at + step, parts.size() if step > 0 else -1, step):
			lines.append([parts[i]])
	return lines


## The controls met first when coming into a part from outside.
static func _enter(part: Control, is_across: bool, step: int, found: Array[Control]) -> void:
	if part.focus_mode == Control.FOCUS_ALL:
		found.append(part)
		return
	var parts := _shown(part)
	if parts.is_empty():
		return
	var lines: Array[Array] = []
	if part is BoxContainer and part.vertical != is_across:
		for child in parts:
			lines.append([child])
	elif part is GridContainer and not is_across:
		for i in range(0, parts.size(), part.columns):
			lines.append(parts.slice(i, i + part.columns))
	else:
		lines.append(parts)
	if step < 0:
		lines.reverse()
	for line in lines:
		var before := found.size()
		for child: Control in line:
			_enter(child, is_across, step, found)
		if found.size() > before:
			return


static func _nearest(found: Array[Control], from: Control, is_across: bool) -> Control:
	var axis := Vector2.AXIS_Y if is_across else Vector2.AXIS_X
	var middle := from.get_global_rect().get_center()[axis]
	var best := found[0]
	for control in found:
		if absf(control.get_global_rect().get_center()[axis] - middle) < absf(best.get_global_rect().get_center()[axis] - middle):
			best = control
	return best


static func _shown(box: Control) -> Array[Control]:
	var parts: Array[Control] = []
	for child in box.get_children():
		if child is Control and child.visible:
			parts.append(child)
	return parts
