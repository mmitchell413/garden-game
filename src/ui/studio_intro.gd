extends ColorRect
## Structurally Optimistic Studios, over the same green as the loading screen.

signal finished

const FILM := "res://assets/ui/brand/studio_splash.ogv"
const MATTE := preload("res://shaders/studio_splash.gdshader")

var _player := VideoStreamPlayer.new()
var _start_frame := -1


func _ready() -> void:
	color = ProjectSettings.get_setting("application/boot_splash/bg_color")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The two halves of the frame make one square, centred even on wide screens.
	var square := AspectRatioContainer.new()
	square.ratio = 1.0
	square.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(square)
	var matte := ShaderMaterial.new()
	matte.shader = MATTE
	_player.material = matte
	_player.expand = true
	_player.bus = "Effects"
	_player.accessibility_name = "Structurally Optimistic Studios"
	square.add_child(_player)
	_start_frame = Engine.get_process_frames()
	if ResourceLoader.exists(FILM):
		_player.stream = load(FILM)
	if _player.stream:
		_player.finished.connect(_finish)
		_player.play()
	if not _player.is_playing():
		_finish(true)


func _process(_delta: float) -> void:
	# Fade the final still into the green before revealing the garden.
	var remaining := _player.get_stream_length() - _player.stream_position
	_player.modulate.a = smoothstep(0.0, 0.35, remaining)


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventScreenTouch:
		# Swallow held buttons at startup and keep the skip from also starting a garden.
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo() and Engine.get_process_frames() > _start_frame:
			_finish(true)


func _finish(skip := false) -> void:
	if _player.visible:
		set_process(false)
		_player.stop()
		_player.hide()
		finished.emit()
	if skip:
		queue_free()
	else:
		var fade := create_tween().set_trans(Tween.TRANS_SINE)
		fade.tween_property(self, "color:a", 0.0, 0.6)
		fade.tween_callback(queue_free)
