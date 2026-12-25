extends Node
## Everything that happens, as it happens: printed lines, warnings and errors with their script
## and line, the signals of Session, scene changes, and presses of keys and buttons. The latest
## is kept in memory, and all of it goes to .devnotes/logs/<start>_<pid>.jsonl, one JSON object
## to a line.

const MAX_RING := 800
const MAX_FILE_BYTES := 6 * 1024 * 1024
const KEEP_FILES := 8
const MAX_MSG := 500
## Signals that come many times a second.
const SKIPPED: Array[String] = ["pose_received"]


## Receives the engine's messages (from any thread).
class Tap extends Logger:
	var _mutex := Mutex.new()
	var _queue: Array = []

	func push(kind: String, msg: String) -> void:
		_mutex.lock()
		if _queue.size() < 2000:
			_queue.append([kind, msg, Time.get_ticks_msec()])
		_mutex.unlock()

	func take() -> Array:
		_mutex.lock()
		var out := _queue
		_queue = []
		_mutex.unlock()
		return out

	func _log_message(message: String, error: bool) -> void:
		var m := message.strip_edges()
		if not m.is_empty():
			push("stderr" if error else "print", m)

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
		var msg := "%s (%s:%d in %s)" % [code if rationale.is_empty() else rationale, file, line, function]
		for bt in script_backtraces:
			for i in mini(bt.get_frame_count(), 6):
				msg += "\n  at %s:%d in %s" % [bt.get_frame_file(i), bt.get_frame_line(i), bt.get_frame_function(i)]
		push("warning" if error_type == ERROR_TYPE_WARNING else "error", msg)


var root: String = ""
var path: String = ""
## Number of the last entry.
var seq: int = 0

var _tap := Tap.new()
var _ring: Array[Dictionary] = []
var _file: FileAccess = null
var _scene: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_open_file()
	OS.add_logger(_tap)
	for about: Dictionary in (Session.get_script() as Script).get_script_signal_list():
		if about["name"] not in SKIPPED:
			Session.connect(about["name"], _on_signal.bind(about["name"]))
	add("note", "log started, user dir %s" % OS.get_user_data_dir())


func _exit_tree() -> void:
	OS.remove_logger(_tap)
	_drain()
	if _file != null:
		_file.close()
		_file = null


func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != _scene:
		_scene = scene
		if scene != null:
			add("scene", scene.scene_file_path)
	_drain()


## Entries newer than `seconds`, oldest first.
func recent(seconds: float, limit: int = 150) -> Array:
	_drain()
	var from := Time.get_ticks_msec() - int(seconds * 1000.0)
	var out: Array = _ring.filter(func(e: Dictionary) -> bool: return int(e["ms"]) >= from)
	return out.slice(maxi(0, out.size() - limit)).duplicate(true)


## Entries after `since` of the given kinds (empty: all) containing `match`.
func query(since: int = 0, kinds: Array = [], match_text: String = "", limit: int = 60) -> Array:
	_drain()
	var out: Array = []
	var needle := match_text.to_lower()
	for e in _ring:
		if int(e["seq"]) <= since:
			continue
		if not kinds.is_empty() and not kinds.has(e["kind"]):
			continue
		if not needle.is_empty() and not str(e["msg"]).to_lower().contains(needle):
			continue
		out.append(e)
	return out.slice(maxi(0, out.size() - limit))


func add(kind: String, msg: String, ms: int = -1) -> void:
	msg = msg.left(MAX_MSG if kind != "error" else 2000)
	if not _ring.is_empty():
		var last: Dictionary = _ring.back()
		if last["kind"] == kind and last["msg"] == msg:
			last["n"] = int(last.get("n", 1)) + 1
			return
	seq += 1
	var entry := {"seq": seq, "ms": ms if ms >= 0 else Time.get_ticks_msec(), "kind": kind, "msg": msg}
	_ring.append(entry)
	if _ring.size() > MAX_RING:
		_ring.pop_front()
	if _file != null and _file.get_position() < MAX_FILE_BYTES:
		_file.store_line(JSON.stringify(entry))
		_file.flush()


## Presses of keys and buttons, but not what is typed into a field.
func see_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey:
		if not get_viewport().gui_get_focus_owner() is LineEdit:
			add("input", "key " + event.as_text())
	elif event is InputEventJoypadButton:
		add("input", event.as_text())
	elif event is InputEventMouseButton and event.button_index < MOUSE_BUTTON_WHEEL_UP:
		if Controls.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			add("input", "mouse %d" % event.button_index)
			return
		var at := get_tree().root.get_final_transform() * (event.position as Vector2)
		var over := get_viewport().gui_get_hovered_control()
		add("input", "mouse %d at (%d, %d)%s" % [event.button_index, at.x, at.y,
			" on " + str(over.get_path()).trim_prefix("/root/") if over else ""])


func _drain() -> void:
	for m: Array in _tap.take():
		add(m[0], m[1], m[2])


func _open_file() -> void:
	var dir := root.path_join("logs")
	DirAccess.make_dir_recursive_absolute(dir)
	var old := Array(DirAccess.get_files_at(dir))
	old.sort()
	while old.size() >= KEEP_FILES:
		DirAccess.remove_absolute(dir.path_join(str(old.pop_front())))
	var stamp := Time.get_datetime_string_from_system(false, true).replace(" ", "_").replace(":", "-")
	path = dir.path_join("%s_%d.jsonl" % [stamp, OS.get_process_id()])
	_file = FileAccess.open(path, FileAccess.WRITE)


func _on_signal(...parts: Array) -> void:
	var which: String = parts.pop_back()
	var words := PackedStringArray()
	for part: Variant in parts:
		words.append(str(part.id) if part is Object and "id" in part else str(part).left(160))
	add("event", ("%s %s" % [which, ", ".join(words)]).strip_edges())
