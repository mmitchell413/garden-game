class_name Hud
extends Control
## The little that stays on screen while you play: date, time, friends and a few hints.

const FADE_SHADER := preload("res://shaders/fade.gdshader")
const HINT_SECONDS := 14.0

var _date := Label.new()
var _time := Label.new()
var _friends := Label.new()
var _hints := Label.new()
var _morning := Label.new()
var _fade_material := ShaderMaterial.new()
var _fade_tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = CozyTheme.create()
	CozyTheme.float_text(_date, 26)
	CozyTheme.float_text(_time, 20)
	CozyTheme.float_text(_friends, 18)
	CozyTheme.float_text(_hints, 18)
	CozyTheme.float_text(_morning, 44)
	_date.position = Vector2(28.0, 20.0)
	_time.position = Vector2(28.0, 54.0)
	add_child(_date)
	add_child(_time)

	_friends.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_friends.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_friends.offset_right = -28.0
	_friends.offset_top = 20.0
	_friends.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_friends)

	_hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hints.offset_bottom = -26.0
	_hints.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hints)

	var dot := Panel.new()
	var dot_style := StyleBoxFlat.new()
	dot_style.bg_color = Color(CozyTheme.PAPER, 0.75)
	dot_style.set_corner_radius_all(3)
	dot.add_theme_stylebox_override("panel", dot_style)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.offset_left = -3.0
	dot.offset_top = -3.0
	dot.offset_right = 3.0
	dot.offset_bottom = 3.0
	add_child(dot)

	var fade := ColorRect.new()
	_fade_material.shader = FADE_SHADER
	fade.material = _fade_material
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	_morning.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_morning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_morning.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_morning.modulate.a = 0.0
	add_child(_morning)

	Session.roster_changed.connect(_refresh_friends)
	Session.day_started.connect(_on_day_started)


func begin() -> void:
	_refresh_friends()
	var time_hint := "     T  let an hour pass" if Session.is_host() else ""
	_hints.text = "WASD  walk     Shift  skip along     Space  hop     G  wave%s     Esc  menu" % time_hint
	_hints.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(HINT_SECONDS)
	tween.tween_property(_hints, "modulate:a", 0.0, 1.5)


func _process(_delta: float) -> void:
	if not Session.is_active():
		return
	_date.text = GardenCalendar.label(Session.clock.day)
	_time.text = Session.clock.time_label()


func _refresh_friends() -> void:
	var names: Array[String] = []
	if Session.roster.size() > 1:
		for id in Session.roster:
			names.append(Session.roster[id]["name"])
	_friends.text = "\n".join(names)


## Eyes close at midnight and open on the new day.
func _on_day_started(day: int) -> void:
	_morning.text = "Good morning\n%s" % GardenCalendar.label(day)
	if _fade_tween:
		_fade_tween.kill()
	_set_closed(1.0)
	_morning.modulate.a = 0.0
	_fade_tween = create_tween()
	_fade_tween.tween_property(_morning, "modulate:a", 1.0, 0.6)
	_fade_tween.tween_interval(1.2)
	_fade_tween.tween_method(_set_closed, 1.0, 0.0, 1.8).set_trans(Tween.TRANS_SINE)
	_fade_tween.parallel().tween_property(_morning, "modulate:a", 0.0, 1.0)


func _set_closed(amount: float) -> void:
	_fade_material.set_shader_parameter("closed", amount)
