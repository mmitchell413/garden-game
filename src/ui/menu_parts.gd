class_name MenuParts
extends RefCounted
## The slips and rows that the pages of the menu share.


## A slip of paper to put rows on.
static func slip(parent: Control, is_chosen := false) -> VBoxContainer:
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", CozyTheme.slip(is_chosen))
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(paper)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 5)
	paper.add_child(rows)
	return rows


## A picture, a line with a smaller one under it, and something at the end.
static func line(parent: Control, picture: Texture2D, title: String, note := "", end := "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	if picture:
		var icon := TextureRect.new()
		icon.texture = picture
		icon.custom_minimum_size.x = 40.0
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		row.add_child(icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", -2)
	row.add_child(words)
	var first := Label.new()
	first.text = title
	first.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(first)
	if note != "":
		var second := CozyTheme.note(note)
		second.add_theme_font_size_override("font_size", 17)
		words.add_child(second)
	if end != "":
		var last := CozyTheme.note(end)
		last.autowrap_mode = TextServer.AUTOWRAP_OFF
		last.add_theme_font_size_override("font_size", 18)
		row.add_child(last)
	return row


static func clear(parent: Control) -> void:
	for old in parent.get_children():
		parent.remove_child(old)
		old.queue_free()


## A column that shares the width of the page with its neighbor.
static func column(parent: Control) -> VBoxContainer:
	var made := VBoxContainer.new()
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.size_flags_stretch_ratio = 1.0
	made.add_theme_constant_override("separation", 9)
	parent.add_child(made)
	return made
