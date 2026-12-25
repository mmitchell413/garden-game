extends Node
## The dev bridge: a local socket through which tools/devmcp.py reads the game
## and, in a sandboxed copy, plays it. Listens on 127.0.0.1 only; every line
## must carry the one-time token written to <notes>/bridge/<pid>.json.
##
## One JSON object per line each way:
##   {"token": .., "id": n, "cmd": .., "args": {..}} -> {"id": n, "ok": bool, "result"|"error": ..}

const _Probe := preload("res://tools/devnotes/probe.gd")
const _Store := preload("res://tools/devnotes/note_store.gd")
const _Actor := preload("res://tools/devnotes/actor.gd")
const _Pick := preload("res://tools/devnotes/pick.gd")

const MAX_LINE := 1 << 20
const DEFAULT_WIDTH := 960.0
const DEFAULT_SECTIONS := ["game", "player", "windows"]
const KEPT_SHOTS := 40

var root: String = ""
var control := false
var live_log: Node = null
## The DevNotes node, which takes the pictures.
var notes: Node = null
var token := ""
var port := 0

var _server := TCPServer.new()
var _peers: Array = []  # {"peer": StreamPeerTCP, "buf": PackedByteArray, "busy": bool}
var _file := ""
var _last_state: Dictionary = {}
var _shot_count := 0
var _actor: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_actor = _Actor.new()
	_actor.name = "Actor"
	_actor.bridge = self
	add_child(_actor)
	token = Crypto.new().generate_random_bytes(16).hex_encode()
	if _server.listen(0, "127.0.0.1") != OK:
		push_warning("DevBridge: could not listen")
		return
	port = _server.get_local_port()
	_file = root.path_join("bridge/%d.json" % OS.get_process_id())
	_Store.write_text(_file, JSON.stringify({"port": port, "token": token, "pid": OS.get_process_id(),
		"control": control, "log": live_log.path if live_log != null else "",
		"user_dir": OS.get_user_data_dir(), "godot": OS.get_executable_path(),
		"started": Time.get_datetime_string_from_system(false, true)}))
	# So that a sandbox can be started later with the same Godot.
	_Store.write_text(root.path_join("godot.json"), JSON.stringify({"godot": OS.get_executable_path()}))


func _exit_tree() -> void:
	_server.stop()
	if not _file.is_empty():
		DirAccess.remove_absolute(_file)


func _process(_delta: float) -> void:
	while _server.is_connection_available():
		_peers.append({"peer": _server.take_connection(), "buf": PackedByteArray(), "busy": false})
	for p: Dictionary in _peers.duplicate():
		var peer: StreamPeerTCP = p["peer"]
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_peers.erase(p)
			continue
		# Packed arrays copy on write: take the buffer out, change it, put it back.
		var buf: PackedByteArray = p["buf"]
		var n := peer.get_available_bytes()
		if n > 0:
			buf.append_array(peer.get_data(n)[1])
			p["buf"] = buf
		if buf.size() > MAX_LINE:
			_drop(p)
			continue
		if p["busy"]:
			continue
		var end := buf.find(10)
		if end < 0:
			continue
		p["buf"] = buf.slice(end + 1)
		_serve(p, buf.slice(0, end).get_string_from_utf8())


func _drop(p: Dictionary) -> void:
	(p["peer"] as StreamPeerTCP).disconnect_from_host()
	_peers.erase(p)


func _serve(p: Dictionary, line: String) -> void:
	var json := JSON.new()
	var request: Variant = json.data if json.parse(line) == OK else null
	# Anything that is not our protocol with our token (a browser posting to
	# the port, say) is cut off at its first line.
	if not request is Dictionary or str((request as Dictionary).get("token", "")) != token:
		_drop(p)
		return
	p["busy"] = true
	var reply: Dictionary = await handle(str(request.get("cmd", "")), request.get("args", {}))
	reply["id"] = request.get("id", 0)
	p["busy"] = false
	var peer: StreamPeerTCP = p["peer"]
	if peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		peer.put_data((JSON.stringify(reply) + "\n").to_utf8_buffer())


## Runs one command; returns {"ok", "result"} or {"ok": false, "error"}.
func handle(cmd: String, args: Variant) -> Dictionary:
	var a: Dictionary = args if args is Dictionary else {}
	match cmd:
		"ping":
			return _ok({"pid": OS.get_process_id(), "control": control, "seq": live_log.seq if live_log != null else 0})
		"state":
			return _ok(state(a))
		"log":
			if live_log == null:
				return _error("no live log")
			return _ok({"entries": live_log.query(int(a.get("since", 0)), a.get("kinds", []),
				str(a.get("match", "")), int(a.get("limit", 60))), "seq": live_log.seq})
		"screenshot":
			var shot: Dictionary = await screenshot(a)
			return _error(shot["error"]) if shot.has("error") else _ok(shot)
		"act":
			if not control:
				return _error("this is the person's own game: watch only. Start your own with the game tool.")
			var steps: Variant = a.get("steps", [])
			if not steps is Array:
				return _error("steps must be a list")
			return _ok(await _actor.run(steps))
		"quit":
			if not control:
				return _error("watch only: will not close the person's game")
			get_tree().quit.call_deferred()
			return _ok({})
	return _error("unknown command '%s'" % cmd)


## args: sections (game, player and windows unless given), match (only ui and things with this
## text), limit, look_at [x, y] (what that window pixel shows) and changes_only (only what is
## different from the last answer).
func state(a: Dictionary) -> Dictionary:
	var tree := get_tree()
	var sections: Array = a.get("sections", [] if a.has("look_at") else DEFAULT_SECTIONS)
	var needle := str(a.get("match", "")).to_lower()
	var limit := int(a.get("limit", 30))
	var out := {}
	for section: Variant in sections:
		var found: Variant = _Probe.read(tree, str(section), 1000)
		out[str(section)] = _filter(found, needle).slice(0, limit) if section in ["ui", "things"] else found
	if a.has("look_at"):
		var pixel: Array = a["look_at"]
		out["look_at"] = _Pick.at(tree, _Pick.view_of(tree), Vector2(pixel[0], pixel[1]))
	if not bool(a.get("changes_only", false)):
		for k: String in out:
			_last_state[k] = out[k].duplicate(true) if out[k] is Dictionary or out[k] is Array else out[k]
		return out
	var changed := {}
	for k: String in out:
		var now: Variant = out[k]
		var before: Variant = _last_state.get(k)
		if now is Dictionary and before is Dictionary:
			var diff := {}
			for key: Variant in now:
				if JSON.stringify(now[key]) != JSON.stringify((before as Dictionary).get(key)):
					diff[key] = now[key]
			if not diff.is_empty():
				changed[k] = diff
		elif JSON.stringify(now) != JSON.stringify(before):
			changed[k] = now
		_last_state[k] = now
	return changed


## args: scale (default: down to DEFAULT_WIDTH wide), crop [x, y, w, h] in window pixels. Saves a PNG
## in <notes>/shots/ and returns its path.
func screenshot(a: Dictionary) -> Dictionary:
	if DisplayServer.get_name() == "headless":
		return {"error": "no screenshots headless"}
	if RenderingServer.render_loop_enabled:
		await RenderingServer.frame_post_draw
	var image: Image = await notes.picture()
	if image == null:
		return {"error": "no frame yet"}
	var full := image.get_size()
	var origin := Vector2i.ZERO
	var crop: Variant = a.get("crop")
	if crop is Array and (crop as Array).size() == 4:
		var r := Rect2i(int(crop[0]), int(crop[1]), int(crop[2]), int(crop[3])).intersection(Rect2i(Vector2i.ZERO, full))
		if r.size.x > 0 and r.size.y > 0:
			image = image.get_region(r)
			origin = r.position
	var scale := clampf(float(a.get("scale", minf(1.0, DEFAULT_WIDTH / image.get_width()))), 0.1, 1.0)
	if scale < 1.0:
		image.resize(maxi(1, roundi(image.get_width() * scale)), maxi(1, roundi(image.get_height() * scale)), Image.INTERPOLATE_LANCZOS)
	_shot_count = (_shot_count + 1) % KEPT_SHOTS
	var path := root.path_join("shots/%d_%02d.png" % [OS.get_process_id(), _shot_count])
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if image.save_png(path) != OK:
		return {"error": "could not write %s" % path}
	return {"path": path, "size": [image.get_width(), image.get_height()], "scale": scale,
		"origin": [origin.x, origin.y], "window": [full.x, full.y]}


static func _filter(items: Array, needle: String) -> Array:
	if needle.is_empty():
		return items
	return items.filter(func(i: Dictionary) -> bool: return JSON.stringify(i).to_lower().contains(needle))


static func _ok(result: Variant) -> Dictionary:
	return {"ok": true, "result": result}


static func _error(message: String) -> Dictionary:
	return {"ok": false, "error": message}
