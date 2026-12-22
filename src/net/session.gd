extends Node
## Everything that crosses the network. Autoloaded as Session.
##
## The host owns the garden. Guests send requests to the host, the host checks them, and
## the result goes out to everyone. Solo play is a host with no guests, so game code never
## needs a separate single-player path. Each gnome's own movement is the one exception:
## players steer locally so walking feels instant, and the host only checks and relays it.

signal joined
signal join_failed(reason: String)
signal ended(reason: String)
signal roster_changed
signal pose_received(id: int, pose: Dictionary)
signal wave_received(id: int)
signal day_started(day: int)

enum Mode { NONE, SOLO, HOST, GUEST }

const MAX_PLAYERS := 4
const DEFAULT_PORT := 24560
## Raise this whenever a message changes, so mismatched versions refuse politely.
const PROTOCOL := 1
const HOST_ID := 1
const JOIN_TIMEOUT := 8.0
const CLOCK_SYNC_INTERVAL := 1.0
## Clock differences larger than this (in game hours) snap instead of easing.
const CLOCK_SNAP_HOURS := 0.25
const POSE_CHANNEL := 1
const WORLD_LIMIT := 80.0
const NO_ANSWER := "No answer. Check the address, and that your friend is hosting on the same network."

var mode := Mode.NONE
var clock := DayClock.new()
## Peer id -> profile, only for players who have been let in.
var roster: Dictionary[int, Dictionary] = {}

var _join_time_left := 0.0
var _clock_sync_left := 0.0
var _own_profile := {}


func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected_to_host)
	multiplayer.connection_failed.connect(_fail_join.bind(NO_ANSWER))
	multiplayer.server_disconnected.connect(_on_host_left)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	# Guests talk only to the host.
	(multiplayer as SceneMultiplayer).server_relay = false


func _process(delta: float) -> void:
	if _join_time_left > 0.0:
		_join_time_left -= delta
		if _join_time_left <= 0.0:
			_fail_join(NO_ANSWER)
	if mode == Mode.NONE:
		return
	if not is_host():
		# Guests keep time between updates but wait for the host to start a new day.
		clock.hour = minf(clock.hour + delta * DayClock.HOURS_PER_SECOND, DayClock.DAY_END_HOUR)
		return
	if clock.advance(delta):
		_announce_new_day()
	_clock_sync_left -= delta
	if _clock_sync_left <= 0.0:
		_send_clock()


func is_active() -> bool:
	return mode != Mode.NONE


func is_host() -> bool:
	return mode == Mode.SOLO or mode == Mode.HOST


func own_id() -> int:
	return multiplayer.get_unique_id()


func start_solo(profile: Dictionary) -> void:
	_reset()
	mode = Mode.SOLO
	roster[HOST_ID] = GnomeProfile.sanitize(profile)


func start_host(profile: Dictionary, port := DEFAULT_PORT) -> Error:
	_reset()
	var peer := ENetMultiplayerPeer.new()
	# Spare connections let the host tell a fifth player the garden is full.
	var error := peer.create_server(port, MAX_PLAYERS * 2)
	if error != OK:
		return error
	multiplayer.multiplayer_peer = peer
	mode = Mode.HOST
	roster[HOST_ID] = GnomeProfile.sanitize(profile)
	return OK


func join(address: String, profile: Dictionary, port := DEFAULT_PORT) -> Error:
	_reset()
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, port)
	if error != OK:
		return error
	_own_profile = GnomeProfile.sanitize(profile)
	multiplayer.multiplayer_peer = peer
	_join_time_left = JOIN_TIMEOUT
	return OK


func leave() -> void:
	_reset()


## Shares where this player's gnome is. Called often, so lost updates are fine.
func send_pose(pose: Dictionary) -> void:
	match mode:
		Mode.HOST:
			_relay_pose_to_guests(HOST_ID, pose)
		Mode.GUEST:
			_submit_pose.rpc_id(HOST_ID, pose)


func send_wave() -> void:
	if is_host():
		_spread_wave(own_id())
	elif mode == Mode.GUEST:
		_request_wave.rpc_id(HOST_ID)


## Preview control for looking at the light. Only the host can move time.
func skip_hours(hours: float) -> void:
	if not is_host():
		return
	if clock.advance_hours(hours):
		_announce_new_day()
	_send_clock()


static func sanitize_pose(raw: Dictionary) -> Dictionary:
	if not raw.get("position") is Vector3:
		return {}
	var position: Vector3 = raw["position"]
	if not position.is_finite():
		return {}
	var limit := Vector3.ONE * WORLD_LIMIT
	return {
		"position": position.clamp(-limit, limit),
		"yaw": wrapf(_finite(raw.get("yaw")), -PI, PI),
		"pitch": clampf(_finite(raw.get("pitch")), -PI / 2.0, PI / 2.0),
	}


static func _finite(value: Variant) -> float:
	return value if value is float and is_finite(value) else 0.0


func _reset() -> void:
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	mode = Mode.NONE
	roster.clear()
	clock = DayClock.new()
	_join_time_left = 0.0
	_clock_sync_left = 0.0


## Keeps hats different, so friends can always tell each other apart. There is a hat for
## every player, and newcomers whose hat is taken get the next one along.
func _with_free_hat(profile: Dictionary) -> Dictionary:
	var taken := roster.values().map(func(player: Dictionary) -> int: return player["hat"])
	while taken.has(profile["hat"]):
		profile["hat"] = (profile["hat"] + 1) % GnomeProfile.HAT_COLORS.size()
	return profile


func _guest_ids() -> Array[int]:
	var ids: Array[int] = []
	for id in roster:
		if id != HOST_ID:
			ids.append(id)
	return ids


func _fail_join(reason: String) -> void:
	_reset()
	join_failed.emit(reason)


func _announce_new_day() -> void:
	day_started.emit(clock.day)
	_send_clock()


func _send_clock() -> void:
	_clock_sync_left = CLOCK_SYNC_INTERVAL
	for id in _guest_ids():
		_sync_clock.rpc_id(id, clock.day, clock.hour)


func _relay_pose_to_guests(about: int, pose: Dictionary) -> void:
	for id in _guest_ids():
		if id != about:
			_receive_pose.rpc_id(id, about, pose)


func _spread_wave(about: int) -> void:
	wave_received.emit(about)
	for id in _guest_ids():
		_receive_wave.rpc_id(id, about)


func _on_connected_to_host() -> void:
	_request_entry.rpc_id(HOST_ID, PROTOCOL, _own_profile)


func _on_host_left() -> void:
	# While still joining, the refusal message or timeout explains what happened.
	if mode == Mode.GUEST:
		_reset()
		ended.emit("The host closed the garden.")
	elif _join_time_left > 0.0:
		_fail_join("The garden closed before you got in.")


func _on_peer_disconnected(id: int) -> void:
	if mode != Mode.HOST or not roster.erase(id):
		return
	roster_changed.emit()
	for guest in _guest_ids():
		_sync_roster.rpc_id(guest, roster)


# --- Guest to host ---------------------------------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func _request_entry(protocol: int, profile: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != Mode.HOST or roster.has(id):
		return
	if protocol != PROTOCOL:
		_refuse_entry.rpc_id(id, "Your game version does not match the host's.")
		return
	if roster.size() >= MAX_PLAYERS:
		_refuse_entry.rpc_id(id, "That garden already has four gnomes.")
		return
	roster[id] = _with_free_hat(GnomeProfile.sanitize(profile))
	_welcome.rpc_id(id, roster, clock.day, clock.hour)
	for guest in _guest_ids():
		if guest != id:
			_sync_roster.rpc_id(guest, roster)
	roster_changed.emit()


@rpc("any_peer", "call_remote", "unreliable_ordered", POSE_CHANNEL)
func _submit_pose(raw_pose: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != Mode.HOST or not roster.has(id):
		return
	var pose := sanitize_pose(raw_pose)
	if pose.is_empty():
		return
	pose_received.emit(id, pose)
	_relay_pose_to_guests(id, pose)


@rpc("any_peer", "call_remote", "reliable")
func _request_wave() -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and roster.has(id):
		_spread_wave(id)


# --- Host to guests --------------------------------------------------------------------

@rpc("authority", "call_remote", "reliable")
func _welcome(players: Dictionary, day: int, hour: float) -> void:
	_join_time_left = 0.0
	mode = Mode.GUEST
	roster.assign(players)
	clock.day = day
	clock.hour = hour
	joined.emit()


@rpc("authority", "call_remote", "reliable")
func _refuse_entry(reason: String) -> void:
	_fail_join(reason)


@rpc("authority", "call_remote", "reliable")
func _sync_roster(players: Dictionary) -> void:
	roster.assign(players)
	roster_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _sync_clock(day: int, hour: float) -> void:
	if mode != Mode.GUEST:
		return
	var is_new_day := day != clock.day
	clock.day = day
	if is_new_day or absf(hour - clock.hour) > CLOCK_SNAP_HOURS:
		clock.hour = hour
	else:
		clock.hour = lerpf(clock.hour, hour, 0.3)
	if is_new_day:
		day_started.emit(day)


@rpc("authority", "call_remote", "unreliable_ordered", POSE_CHANNEL)
func _receive_pose(id: int, pose: Dictionary) -> void:
	if mode == Mode.GUEST and roster.has(id):
		pose_received.emit(id, pose)


@rpc("authority", "call_remote", "reliable")
func _receive_wave(id: int) -> void:
	if roster.has(id):
		wave_received.emit(id)
