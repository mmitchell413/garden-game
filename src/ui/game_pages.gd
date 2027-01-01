class_name GamePages
extends VBoxContainer
## The two short pages of the Game section: every key at a glance, and the way out.

signal left

const KEYS := [
	["{walk}", "walk"], ["{look}", "look"], ["{skip_along}", "skip along"], ["{jump}", "hop"],
	["{use_tool}", "use tool"], ["{tools}", "change tool"], ["{right_tool}", "right tool"], ["{next_seed}", "next seeds"],
	["{interact}", "talk, sleep, travel or brush flowers"], ["{build}", "build"], ["{move_piece}", "move a piece"], ["{take_back}", "take a piece back"],
	["{menu}", "open the menu"], ["{pause}", "friends and settings"], ["{inventory}", "inventory and crafting"],
	["{camera}", "camera"], ["{toggle_view}", "change view"], ["{wave}", "wave"],
]
## On a controller these are a page away from the menu button.
const KEYBOARD_KEYS := [["{calendar}", "today and calendar"], ["{journal}", "journal"], ["{places}", "places"]]
const HOST_KEY := ["{pass_hour}", "wait one hour alone"]

var _is_sure := false
var _note: Label
var _leave: Button


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 14)


func show_shortcuts() -> void:
	MenuParts.clear(self)
	add_child(CozyTheme.heading("Every button" if Controls.is_pad else "Every key", 30))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 5)
	add_child(grid)
	var keys: Array = KEYS.duplicate()
	if not Controls.is_pad:
		keys.append_array(KEYBOARD_KEYS)
	if Session.is_host() and Session.roster.size() <= 1:
		keys.append(HOST_KEY)
	for entry: Array in keys:
		var key := CozyTheme.note(Controls.fill(entry[0]))
		key.autowrap_mode = TextServer.AUTOWRAP_OFF
		key.add_theme_font_size_override("font_size", 18)
		key.add_theme_color_override("font_color", CozyTheme.INK)
		key.add_theme_stylebox_override("normal", CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 4, Color("eadac0")))
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(key)
		var words := CozyTheme.note(entry[1])
		words.autowrap_mode = TextServer.AUTOWRAP_OFF
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(words)


func show_leave() -> void:
	var had_focus := is_instance_valid(_leave) and _leave.has_focus()
	MenuParts.clear(self)
	_is_sure = false
	add_child(CozyTheme.heading("Off for now?", 30))
	_note = CozyTheme.note("We’ll save your garden before you go." if Session.is_host() \
		else "The garden is kept on your friend's computer. You can visit again whenever it is open.")
	add_child(_note)
	_leave = CozyTheme.button("Close the garden for everyone" if _has_guests() else "Leave the garden", _on_leave_pressed)
	_leave.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(_leave)
	if had_focus:
		_leave.grab_focus()


func _has_guests() -> bool:
	return Session.is_host() and Session.roster.size() > 1


func step_back() -> bool:
	if not _is_sure:
		return false
	show_leave()
	return true


## Friends would be sent home too, so that takes a second press.
func _on_leave_pressed() -> void:
	if _has_guests() and not _is_sure:
		_is_sure = true
		_note.text = "Your friends will go home too. We’ll save the garden first."
		_leave.text = "Yes, close it for everyone"
		return
	left.emit()
