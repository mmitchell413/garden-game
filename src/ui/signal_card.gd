class_name SignalCard
extends PanelContainer
## The flag after three turns of the wind wheels: what it says, and whether to fly it.

signal closed
signal flown(pattern: String)

var pattern := ""

var _title := CozyTheme.heading("", 38)
var _spelled := CozyTheme.note()
var _note := CozyTheme.note()
var _flag := Control.new()
var _fly := CozyTheme.button("Fly this flag", func() -> void:
	flown.emit(pattern)
	pattern = ""
	close())
var _undo := CozyTheme.secondary(CozyTheme.button("Undo the last turn", func() -> void:
	pattern = pattern.left(-1)
	close()))
var _again := CozyTheme.secondary(CozyTheme.button("Start over", func() -> void:
	pattern = ""
	close()))
var _later := CozyTheme.secondary(CozyTheme.button("Not now", close))


func _ready() -> void:
	add_child(CardFocus.new())
	hide()
	custom_minimum_size.x = 640
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	add_child(row)
	_flag.custom_minimum_size = Vector2(120, 270)
	_flag.draw.connect(_draw_flag)
	row.add_child(_flag)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 12)
	row.add_child(page)
	page.add_child(CozyTheme.note("The flag says"))
	page.add_child(_title)
	page.add_child(_spelled)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(_note)
	var gap := Control.new()
	gap.size_flags_vertical = SIZE_EXPAND_FILL
	page.add_child(gap)
	page.add_child(_fly)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	page.add_child(bottom)
	bottom.add_child(_undo)
	bottom.add_child(_again)
	bottom.add_spacer(false)
	bottom.add_child(_later)


func open(made: String) -> void:
	pattern = made
	var flying: String = Session.garden.market.folk.flag
	_title.text = "“%s”" % WindSignal.title(made)
	_spelled.text = WindSignal.spell(made)
	_fly.disabled = flying == made
	_fly.text = "Already flying" if flying == made else "Fly this flag"
	_note.text = "Everyone in the garden will see it." if flying == "" or flying == made else "It takes the place of “%s”. Everyone in the garden will see it." % WindSignal.title(flying)
	_flag.queue_redraw()
	Session.is_talking = true
	show()
	reset_size()
	CozyTheme.reveal(self)
	(_again if _fly.disabled else _fly).grab_focus()


func close() -> void:
	if visible:
		hide()
		Session.is_talking = false
		closed.emit()


func _draw_flag() -> void:
	var blue := Color("4f8a8b")
	_flag.draw_rect(Rect2(14, 8, 92, 8), Color("b07a48"))
	_flag.draw_colored_polygon(PackedVector2Array([Vector2(20, 16), Vector2(100, 16), Vector2(100, 262), Vector2(60, 232), Vector2(20, 262)]), blue)
	for i in pattern.length():
		var at := Vector2(60, 54 + i * 68)
		_flag.draw_rect(Rect2(26, at.y - 29, 68, 58), Palette.CREAM)
		if pattern[i] == WindSignal.SUN:
			for ray in 10:
				var way := Vector2.from_angle(ray * TAU / 10)
				_flag.draw_line(at + way * 12, at + way * 23, Color("d99a3a"), 5, true)
			_flag.draw_circle(at, 14, Color("e2a33d"), true, -1, true)
		else:
			var moon := PackedVector2Array()
			for step in 21:
				moon.append(at + Vector2(3, 0) + Vector2.from_angle(deg_to_rad(52 + 256 * step / 20.0)) * 22)
			for step in 21:
				moon.append(at + Vector2(11, 0) + Vector2.from_angle(deg_to_rad(286 - 212 * step / 20.0)) * 17.7)
			_flag.draw_colored_polygon(moon, Color("6f7fae"))


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()
