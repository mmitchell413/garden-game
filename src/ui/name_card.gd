class_name NameCard
extends PanelContainer
## Asks for the name of a flower that was bred here, with a picture of it and a few ideas.

signal closed

## Whether the player chose "Not now". Nightfall or a trip can also close the card.
var is_put_off := false

var _variety: Variety
## Names being typed when something else closed the card, by variety.
var _drafts: Dictionary[String, String] = {}
var _was := ""
var _ideas := 0
var _title := CozyTheme.heading("", 34)
var _about := CozyTheme.note()
var _picture := TextureRect.new()
var _edit := LineEdit.new()
var _problem := CozyTheme.note()
var _keep := CozyTheme.button("", _on_keep)
var _idea := CozyTheme.secondary(CozyTheme.button("Another idea", _suggest))
var _later := CozyTheme.secondary(CozyTheme.button("Not now", _put_off))


func _ready() -> void:
	add_child(CardFocus.new())
	hide()
	custom_minimum_size.x = 620
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	add_child(page)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	page.add_child(top)
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	top.add_child(_picture)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(words)
	words.add_child(_title)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_about)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	page.add_child(row)
	_edit.max_length = OwnBloom.MOST_LETTERS
	_edit.accessibility_name = "Name of the flower"
	_edit.placeholder_text = "Its name"
	_edit.select_all_on_focus = true
	_edit.size_flags_horizontal = SIZE_EXPAND_FILL
	_edit.text_changed.connect(func(_text: String) -> void: _check())
	_edit.text_submitted.connect(func(_text: String) -> void: _on_keep())
	row.add_child(_edit)
	row.add_child(_idea)
	_problem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(_problem)
	page.add_child(preload("res://src/ui/trip_strip.gd").new())
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	bottom.alignment = BoxContainer.ALIGNMENT_END
	page.add_child(bottom)
	bottom.add_child(_later)
	bottom.add_child(_keep)
	_edit.focus_neighbor_bottom = _edit.get_path_to(_keep)
	_idea.focus_neighbor_bottom = _idea.get_path_to(_keep)
	# A friend may name it first.
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if visible and patch.has("market"):
			if Session.garden.market.names.get(_variety.id, "") != _was:
				close()
			else:
				_check())
	Session.garden_replaced.connect(func() -> void:
		if visible:
			_check())


func open(variety: Variety) -> void:
	_variety = variety
	_was = Session.garden.market.names.get(variety.id, "")
	_ideas = 0
	is_put_off = false
	Session.is_talking = true
	_picture.texture = ToolIcons.variety(variety.id, 96)
	_title.text = "A new name" if _was else "A flower of your own"
	_about.text = variety.marks if _was else variety.marks + " Nobody has grown this one before."
	_keep.text = "Rename it" if _was else "Name it"
	_later.text = "Keep the old name" if _was else "Not now"
	_edit.text = _drafts[variety.id] if _drafts.has(variety.id) else _was if _was else _fresh_idea()
	show()
	_check()
	CozyTheme.reveal(self)
	focus_card()


func shown() -> Variety:
	return _variety


func focus_card() -> void:
	_edit.grab_focus()
	_edit.edit()


func close() -> void:
	if visible:
		_drafts[_variety.id] = _edit.text
		hide()
		Session.is_talking = false
		closed.emit()


func _put_off() -> void:
	is_put_off = true
	close()
	_drafts.erase(_variety.id)


func _suggest() -> void:
	_edit.text = _fresh_idea()
	_check()


## Skips the ideas that were used before.
func _fresh_idea() -> String:
	var idea := ""
	for i in 40:
		idea = OwnBloom.suggest(_variety.id, _ideas)
		_ideas += 1
		if Session.garden.market.name_problem(_variety.id, idea) == "":
			break
	return idea


func _check() -> void:
	var problem := Session.garden.market.name_problem(_variety.id, _edit.text)
	_keep.disabled = problem != ""
	var starts := _variety.starts_noun(OwnBloom.STARTS)
	_problem.text = problem if problem else "The name shows everywhere, to your friends too." if _was \
		else "You also get %d %s, which grow exactly like it. Pip will sell more." % [OwnBloom.STARTS, starts]


func _on_keep() -> void:
	if _keep.disabled:
		return
	if OwnBloom.tidy(_edit.text) != _was:
		Session.name_flower(_variety.id, _edit.text, _was)
	close()
	_drafts.erase(_variety.id)


## Before the text field, which would take the first press of Escape for itself.
func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		_put_off()
