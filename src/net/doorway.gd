class_name Doorway
extends Node
## Asks the home router to let friends in from the internet, and to stop when the garden
## closes. Routers answer slowly, so the asking happens on a thread of its own.

## Things went from one State to another.
signal changed

enum State { SHUT, ASKING, OPEN, FAILED }

const DISCOVER_MSEC := 2500
## The router forgets the opening by itself after this long, in case the game stops suddenly.
const LEASE_SECONDS := 12 * 3600
const NO_ROUTER := "Your router did not answer. Turn on UPnP in its settings and try again, or forward UDP port %d to this computer yourself."
const NO_OPENING := "Your router would not open the way. Turn on UPnP in its settings and try again, or forward UDP port %d to this computer yourself."
const NO_ADDRESS := "Your internet provider shares one address between many homes, so friends cannot reach you directly. A friend could host instead."

var state := State.SHUT
## For friends to type in, while OPEN.
var code := ""
## What went wrong, while FAILED.
var trouble := ""
## Whether forwarding the port by hand could help.
var can_open_by_hand := false

var _thread: Thread
var _port := 0
var _router: UPNP
var _address := ""
## Counts the times the router was asked, to tell a late answer from the one waited for.
var _asked := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func open(port: int) -> void:
	if state in [State.ASKING, State.OPEN]:
		return
	_port = port
	_asked += 1
	_become(State.ASKING)
	# An earlier question may still be out, and it is waited for before this one is asked.
	var earlier := _thread
	_thread = Thread.new()
	_thread.start(_ask_router.bind(port, _asked, earlier))


## For someone who has set up their router themselves. Friends then need no code, only the
## address, and so does anyone else who finds it.
func open_by_hand() -> void:
	Session.door_key = Session.OPEN_DOOR
	_become(State.OPEN)


## Makes a new code, so the last one stops working.
func renew() -> void:
	if state == State.OPEN and code != "":
		Session.door_key = Invite.new_key()
		code = Invite.write(_address, _port, Session.door_key)
		changed.emit()


func shut() -> void:
	code = ""
	if state == State.SHUT:
		return
	# When the router is still thinking, _finish() tidies up after it.
	if _router:
		_wait_for_thread()
		_thread = Thread.new()
		_thread.start(_close_way.bind(_router, _port))
		_router = null
	_become(State.SHUT)


func _exit_tree() -> void:
	shut()
	_wait_for_thread()


static func _close_way(router: UPNP, port: int) -> void:
	router.delete_port_mapping(port, "UDP")


func _ask_router(port: int, asked: int, earlier: Thread) -> void:
	if earlier and earlier.is_started():
		earlier.wait_to_finish()
	var router := UPNP.new()
	router.discover(DISCOVER_MSEC, 2, "InternetGatewayDevice")
	_open_way(router, port, asked)


func _open_way(router: UPNP, port: int, asked: int) -> void:
	var gateway := router.get_gateway()
	if gateway == null or not gateway.is_valid_gateway():
		_finish.call_deferred(asked, null, "", NO_ROUTER % port)
		return
	var result := router.add_port_mapping(port, port, "Garden Game", "UDP", LEASE_SECONDS)
	if result != UPNP.UPNP_RESULT_SUCCESS:
		# Some routers only know openings without an end.
		result = router.add_port_mapping(port, port, "Garden Game", "UDP", 0)
	if result != UPNP.UPNP_RESULT_SUCCESS:
		_finish.call_deferred(asked, null, "", NO_OPENING % port)
		return
	var address := router.query_external_address()
	if address == "" or Invite.is_private(address):
		router.delete_port_mapping(port, "UDP")
		_finish.call_deferred(asked, null, "", NO_ADDRESS)
		return
	_finish.call_deferred(asked, router, address, "")


func _finish(asked: int, router: UPNP, address: String, why: String) -> void:
	if asked != _asked:
		# A newer question is out, about the same way in.
		return
	_wait_for_thread()
	if state != State.ASKING:
		# The garden closed while the router was thinking.
		if router:
			_thread = Thread.new()
			_thread.start(_close_way.bind(router, _port))
		return
	_address = address
	can_open_by_hand = why != NO_ADDRESS
	_router = router
	trouble = why
	if router:
		Session.door_key = Invite.new_key()
		code = Invite.write(address, _port, Session.door_key)
	_become(State.OPEN if router else State.FAILED)


func _wait_for_thread() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()
	_thread = null


func _become(now: State) -> void:
	state = now
	changed.emit()
