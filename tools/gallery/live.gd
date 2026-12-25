extends Node3D
## A real garden inside the gallery: the same World the game runs, with a full lawn and purse.
## The gallery's camera flies around in it, or a gnome walks through it with the whole HUD.

const ALBUM_PATH := "user://gallery_photos.dat"

signal walk_ended

var world: World
var hud: Hud
var _photos: Control
var _layer: CanvasLayer
## Closing a card that was opened from the gallery leads back there, not into the garden.
var _only_card := false


func build(layer: CanvasLayer) -> void:
	_layer = layer
	world = World.new()
	add_child(world)


func is_walking() -> bool:
	return hud != null


## Every place worth looking at in this garden, as [name, where].
func bookmarks() -> Array[Array]:
	var map := Place.here.map()
	var found: Array[Array] = [
		["Garden beds", Vector3.ZERO], ["Cottage", map.on_ground(map.cottage)], ["Pond", map.on_ground(map.pond)],
		["Market", map.on_ground(map.market)], ["Mole Road", map.on_ground(map.tunnel)], ["Mailbox", map.on_ground(map.mailbox)],
		["Ribbon rack", map.on_ground(map.ribbon_rack)],
	]
	for i in map.mooncaps.size():
		found.append(["Mooncaps %d" % (i + 1), map.on_ground(map.mooncaps[i])])
	for id in map.homes:
		found.append(["%s’s home" % Neighbor.find(id).title, map.on_ground(map.homes[id])])
	for id in map.walks:
		var walk := map.walks[id]
		found.append([Species.capitalized(Place.here.land["grounds"].get(id, {}).get("name", id)), map.on_ground(walk[walk.size() / 2])])
	found.append(["Inside the cottage", MapData.ROOM + Vector3.UP])
	for id in map.homes:
		found.append(["Inside %s’s home" % Neighbor.find(id).title, MapData.room_origin(id) + Vector3.UP])
	return found


## Neighbors' rooms are only built when somebody visits.
func furnish_rooms() -> void:
	for id in Place.here.map().homes:
		world._scenery.visit_home(id)


func walk() -> void:
	_start_hud()
	Controls.mouse_mode = Input.MOUSE_MODE_CAPTURED


func take_photos() -> void:
	_photos.start()


## One of the game's screens over the garden. "open" is called with the HUD.
func show_card(open: Callable) -> void:
	_start_hud()
	_only_card = true
	open.call(hud)


func _start_hud() -> void:
	stop_walking()
	world.enter()
	hud = Hud.new()
	_layer.add_child(hud)
	_photos = preload("res://src/ui/photo_mode.gd").new()
	_photos.album.path = ALBUM_PATH
	_layer.add_child(_photos)
	_photos.setup(world, hud)
	hud.menu.photos.use(_photos.album, world)
	hud.menu.camera_requested.connect(func() -> void: _photos.start())
	hud.begin(world.own_gnome())
	hud.card_opened.connect(func() -> void: Controls.mouse_mode = Input.MOUSE_MODE_VISIBLE)
	hud.card_closed.connect(_on_card_closed)
	hud.menu.left.connect(func(_message := "") -> void: _end_walk.call_deferred())


func _on_card_closed() -> void:
	if _only_card:
		_end_walk.call_deferred()
	elif is_walking():
		Controls.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _end_walk() -> void:
	if is_walking():
		stop_walking()
		walk_ended.emit()


func stop_walking() -> void:
	_only_card = false
	Controls.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not hud:
		return
	_photos.close()
	Controls.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_photos.queue_free()
	hud.queue_free()
	hud = null
	# The land stays, only the gnome goes.
	for id: int in world._gnomes.keys():
		world._remove_gnome(id)


## The same keys as in the game. Escape ends the walk.
func _unhandled_input(event: InputEvent) -> void:
	if not is_walking() or hud.is_card_open():
		return
	if _photos.visible:
		_photos.handle(event)
		return
	if event.is_action_pressed("pause"):
		if hud.is_building():
			hud.step_back_from_building()
		else:
			_end_walk()
	elif event.is_action_pressed("camera") and not hud.is_building():
		_photos.start()
	elif event.is_action_pressed("menu"):
		hud.open_menu()
	elif event.is_action_pressed("wave"):
		Session.send_wave()
	else:
		var pressed := GardenMenu.SHORTCUTS.keys().filter(func(action: String) -> bool: return event.is_action_pressed(action))
		if pressed.is_empty():
			return
		hud.open_menu(GardenMenu.SHORTCUTS[pressed[0]])
	# The menu listens too, and would close again at the same key.
	get_viewport().set_input_as_handled()
