extends Node
## Developer notes (F1), the live log and the dev bridge. See docs/DEV_NOTES.md.
##
## Only there when the game runs from the project: tools/ is left out of every release, and the
## main scene and the gallery add this only in the editor's Godot. It sits beside the current
## scene, so it stays when the scene changes.
##
## Options after "--":
##   --devbridge           log and answer even without a window (watch only)
##   --devbridge-control   also let the bridge play. Only works in a sandbox user folder, which
##                         tools/devmcp.py sets up

const Self := preload("res://tools/devnotes/devnotes.gd")
const Probe := preload("res://tools/devnotes/probe.gd")
const Pick := preload("res://tools/devnotes/pick.gd")
const Store := preload("res://tools/devnotes/note_store.gd")
const NoteWindow := preload("res://tools/devnotes/note_window.gd")
const LiveLog := preload("res://tools/devnotes/live_log.gd")
const Bridge := preload("res://tools/devnotes/bridge.gd")

const NODE_NAME := "DevNotes"
## How much of the log goes into a note.
const NOTE_LOG_SECONDS := 60.0
const TOLD_SECONDS := 3.0
## Drivers that draw with the processor, about a second a frame.
const SLOW_DRIVERS: Array[String] = ["llvmpipe", "swiftshader", "softpipe"]

var live_log: LiveLog
var bridge: Bridge
var window: NoteWindow
var root := Store.default_root()

var _paused_by_us := false
var _mouse_was := Input.MOUSE_MODE_VISIBLE


static func attach(tree: SceneTree) -> void:
	if not OS.has_feature("editor") or tree.root.has_node(NODE_NAME):
		return
	var notes := Self.new()
	notes.name = NODE_NAME
	# The root is still busy adding the scene that asks for this.
	tree.root.add_child.call_deferred(notes)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var options := OS.get_cmdline_user_args()
	var wants_control := "--devbridge-control" in options
	if DisplayServer.get_name() == "headless" and not wants_control and not "--devbridge" in options:
		return  # Tests stay quiet.
	live_log = LiveLog.new()
	live_log.root = root
	add_child(live_log)
	bridge = Bridge.new()
	bridge.root = root
	bridge.notes = self
	bridge.live_log = live_log
	bridge.control = wants_control and OS.get_user_data_dir().replace("\\", "/").contains("/.devnotes/")
	add_child(bridge)
	if bridge.control:
		_be_played()
	elif wants_control:
		push_warning("DevNotes: will not be played, because this is not a sandbox: %s" % OS.get_user_data_dir())


## This copy belongs to Claude: a plain window that never takes the person's mouse.
func _be_played() -> void:
	Controls.simulate_mouse = true
	Controls.ignores_focus = true
	if DisplayServer.get_name() == "headless":
		return
	Settings.full_screen = false
	Settings.changed.emit()
	var driver := RenderingServer.get_video_adapter_name().to_lower()
	if SLOW_DRIVERS.any(func(slow: String) -> bool: return driver.contains(slow)):
		RenderingServer.render_loop_enabled = false
	# The project starts full screen, which forgets the size that was asked for.
	await get_tree().process_frame
	var options := OS.get_cmdline_args()
	var at := options.find("--resolution")
	var size := options[at + 1].split("x") if at >= 0 and at + 1 < options.size() else PackedStringArray()
	get_window().mode = Window.MODE_WINDOWED
	if size.size() == 2:
		get_window().size = Vector2i(size[0].to_int(), size[1].to_int())


func is_open() -> bool:
	return is_instance_valid(window) and not window.is_queued_for_deletion()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.physical_keycode == KEY_F1 or key and key.keycode == KEY_F1:
		get_viewport().set_input_as_handled()
		if key.pressed and not key.echo and not is_open():
			open_note()
	elif live_log and not is_open():
		live_log.see_input(event)


func _process(_delta: float) -> void:
	if is_open():
		_hold_still()


## Friends share the garden, so it only stands still for someone alone.
func _hold_still() -> void:
	if not get_tree().paused and not Session.mode in [Session.Mode.HOST, Session.Mode.GUEST]:
		get_tree().paused = true
		_paused_by_us = true


## Takes the picture and notes how the game stands, then opens the window.
func open_note() -> NoteWindow:
	if is_open():
		return window
	_hold_still()
	var shot := await picture()
	var state := Probe.collect(get_tree())
	var recent: Array = live_log.recent(NOTE_LOG_SECONDS) if live_log else []
	window = NoteWindow.new()
	window.root = root
	window.setup(shot, state, recent, Pick.view_of(get_tree()))
	window.closed.connect(_on_closed)
	window.told.connect(_tell)
	_mouse_was = Controls.mouse_mode
	Controls.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().root.add_child(window)
	return window


## The last frame that was drawn, or null without a window.
func picture() -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	if not RenderingServer.render_loop_enabled:
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
	var image := get_tree().root.get_texture().get_image()
	if image == null or image.is_empty():
		return null
	image.convert(Image.FORMAT_RGB8)
	return image


func _on_closed() -> void:
	window = null
	if _paused_by_us:
		get_tree().paused = false
	_paused_by_us = false
	# A page may have opened behind the note, for example when the window lost focus.
	var hud := Probe.hud(get_tree())
	var is_playing := Session.is_active() and hud and not hud.is_card_open()
	if _mouse_was != Input.MOUSE_MODE_CAPTURED or is_playing:
		Controls.mouse_mode = _mouse_was


## A line at the top of the screen, whichever scene is open.
func _tell(text: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 126
	add_child(layer)
	var label := Label.new()
	label.theme = CozyTheme.create()
	label.text = text
	label.add_theme_stylebox_override("normal", CozyTheme.slip())
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.offset_top = 24.0
	layer.add_child(label)
	get_tree().create_timer(TOLD_SECONDS).timeout.connect(layer.queue_free)
