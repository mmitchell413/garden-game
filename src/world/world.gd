class_name World
extends Node3D
## The garden everyone stands in. Builds the map, places a gnome for each player in the
## session and keeps the sky in step with the clock. With no session running it is a calm
## backdrop for the menu.

const SPAWN_SPREAD := 1.3
## The menu shows a slow stroll around the garden at this hour.
const BACKDROP_HOUR := 9.2

var _map := MapData.shared()
var _ground := Ground.new()
var _meadow := Meadow.new()
var _foliage := Foliage.new()
var _hollow := CottageHollow.new()
var _market := MarketGreen.new()
var _beds := GardenView.new()
var _built := BuildView.new()
var _sky := SkyRig.new()
var _weather := WeatherView.new()
var _robin := Robin.new()
var _backdrop_camera := Camera3D.new()
var _gnomes: Dictionary[int, Gnome] = {}
var _shown_hour := BACKDROP_HOUR
var _backdrop_time := 0.0


func _ready() -> void:
	var field := ImageTexture.create_from_image(_map.field)
	for piece: Node3D in [_ground, _meadow, _foliage, _hollow, _market, _beds, _built, _sky, _weather, _robin, _backdrop_camera]:
		add_child(piece)
	_ground.build(_map, field)
	_meadow.build(_map)
	_foliage.build(_map)
	_hollow.build(_map)
	_market.build(_map)
	_beds.build()
	_built.build(_ground, _meadow)
	_backdrop_camera.far = 220.0
	_backdrop_camera.fov = 60.0
	_backdrop_camera.make_current()
	Session.roster_changed.connect(_match_roster)
	Session.pose_received.connect(_on_pose_received)
	Session.wave_received.connect(_on_wave_received)
	Session.day_started.connect(func(_day: int, _notes: Array[String]) -> void: _weather.snap())
	Session.tool_used.connect(_on_tool_used)
	Session.sleepers_changed.connect(_show_sleepers)
	Settings.changed.connect(func() -> void: _meadow.set_density(Settings.grass_density))


## Brings everyone in the session into the garden.
func enter() -> void:
	_shown_hour = Session.clock.hour
	_weather.snap()
	_match_roster()
	_beds.refresh()
	_built.refresh()
	_show_sleepers()


func leave() -> void:
	for id: int in _gnomes.keys():
		_remove_gnome(id)
	_beds.refresh()
	_built.refresh()
	_weather.snap()
	_backdrop_camera.make_current()


func own_gnome() -> Gnome:
	return _gnomes.get(Session.own_id())


func gnome(id: int) -> Gnome:
	return _gnomes.get(id)


func _process(delta: float) -> void:
	if Session.is_active():
		# Glide through skipped hours, but start a new morning cleanly.
		var target := Session.clock.hour
		_shown_hour = target if target < _shown_hour - 1.0 else lerpf(_shown_hour, target, 1.0 - exp(-4.0 * delta))
	else:
		_shown_hour = BACKDROP_HOUR
		_drift_backdrop(delta)
	_weather.show_weather(Session.weather, Session.clock.day, _shown_hour, delta)
	_sky.show_sky(_shown_hour, _weather)
	_hollow.set_life(SkyRig.darkness(_shown_hour), Session.today().high, _weather.falling)
	_market.light_up(SkyRig.darkness(_shown_hour))
	_part_grass()
	var gnomes: Array[Vector3] = []
	for id in _gnomes:
		gnomes.append(_gnomes[id].position)
	_market.greet(gnomes, delta)
	_robin.visit(Session.clock.day, _shown_hour, Session.today(), gnomes, delta)


func _drift_backdrop(delta: float) -> void:
	# A slow swing back and forth, which keeps clear of the cottage and trees.
	_backdrop_time += delta
	var angle := 0.55 + sin(_backdrop_time * 0.05) * 0.4
	var focus := Vector3(-6.0, 1.6, -13.0)
	var offset := Vector3(sin(angle) * 17.0, 3.4, cos(angle) * 17.0)
	_backdrop_camera.look_at_from_position(focus + offset, focus)


func _part_grass() -> void:
	var positions := PackedVector4Array()
	for id in _gnomes:
		var at := _gnomes[id].position
		positions.append(Vector4(at.x, at.y, at.z, 1.0))
	positions.resize(Session.MAX_PLAYERS)
	_meadow.set_gnomes(positions)


func _match_roster() -> void:
	for id: int in _gnomes.keys():
		if not Session.roster.has(id):
			_remove_gnome(id)
	for id in Session.roster:
		if not _gnomes.has(id):
			_add_gnome(id)


func _add_gnome(id: int) -> void:
	var newcomer := Gnome.new()
	var slot := _gnomes.size()
	var point := MapData.SPAWN + Vector2.from_angle(TAU * slot / Session.MAX_PLAYERS) * SPAWN_SPREAD
	newcomer.setup(id, Session.roster[id], id == Session.own_id(), _map.on_ground(point) + Vector3.UP * 0.05)
	# Look towards the garden gate.
	var toward := Vector2(0.0, -9.0) - point
	newcomer.face(atan2(-toward.x, -toward.y))
	_gnomes[id] = newcomer
	add_child(newcomer)
	if newcomer.is_own:
		newcomer.take_tools(_beds, _built, Session.roster[id])


func _remove_gnome(id: int) -> void:
	_gnomes[id].queue_free()
	_gnomes.erase(id)


func _on_pose_received(id: int, pose: Dictionary) -> void:
	if _gnomes.has(id) and not _gnomes[id].is_own:
		_gnomes[id].follow_pose(pose)


func _on_wave_received(id: int) -> void:
	if _gnomes.has(id):
		_gnomes[id].wave()


func _on_tool_used(id: int, _tool: Garden.Tool, _slot: Vector2i) -> void:
	if _gnomes.has(id) and not _gnomes[id].is_own:
		_gnomes[id].swing_tool()


## Friends who have gone to bed are indoors.
func _show_sleepers() -> void:
	for id in _gnomes:
		_gnomes[id].visible = _gnomes[id].is_own or not Session.is_in_bed(id)
