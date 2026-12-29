class_name World
extends Node3D
## The garden everyone stands in. Builds the map, places a gnome for each player in the
## session and keeps the sky in step with the clock. With no session running it is a calm
## backdrop for the menu.

const SPAWN_SPREAD := 1.3
## How near its gnome a landing rail has to be for Clover, how far off the gnome can go before she
## leaves it, and how high its branch is.
const RAIL_REACH := 6.0
const RAIL_LEASH := 8.0
const RAIL_HEIGHT := 0.96
## The menu shows a slow stroll around the garden at this hour.
const BACKDROP_HOUR := 9.2
const MARKET_EARSHOT := 3.0
## How often a second friends hear about an animal on the move, and the longest wait otherwise.
const PET_REPORTS := 12.0
const PET_REMINDER := 1.0

var _favorite: Texture2D
var _map: MapData
## Everything that belongs to one garden's land. It is built anew after a journey.
var _land: Node3D
var _meadow: Meadow
var _scenery: Scenery
var _fishing: Node3D
var wildlife: Wildlife
var villagers: Villagers
var _backdrop: Backdrop
var _market: MarketGreen
var _festival: FestivalView
var _finds: Node3D
const GROUNDS_VIEW := preload("res://src/world/grounds_view.gd")
## Walls, gates and what lies behind them in a bigger garden.
var _grounds: Node3D
var _beds := GardenView.new()
var _built := BuildView.new()
var _nodes: NodesView
var _sky := SkyRig.new()
var _weather := WeatherView.new()
var _clover := preload("res://src/world/clover.gd").new()
var _gardener := Session.HOST_ID
var _invited := false
var _celebrating := 0.0
var _perch_time := 0.0
var _robin := Robin.new()
var _zen := Zen.new()
var _junior := Junior.new()
var _pebble := Pebble.new()
var _hazel := Hazel.new()
var _puddle := Puddle.new()
var _pets: Array[Pet] = [_junior, _zen, _pebble, _hazel, _puddle]
var _pet_wait: Dictionary[String, float] = {}
var _pet_told: Dictionary[String, Dictionary] = {}
var _soundscape := Soundscape.new()
var _backdrop_camera := Camera3D.new()
var _gnomes: Dictionary[int, Gnome] = {}
var _shown_hour := BACKDROP_HOUR
var _backdrop_time := 0.0


func _ready() -> void:
	for piece: Node3D in [_beds, _built, _sky, _weather, _robin, _clover, _junior, _zen, _pebble, _hazel, _puddle, _backdrop_camera]:
		add_child(piece)
	for pet in _pets:
		pet.others = _pets.filter(func(other: Pet) -> bool: return other != pet)
	_clover.rest()
	add_child(_soundscape)
	_beds.build()
	_built.build()
	_match_place()
	_backdrop_camera.far = Gnome.SIGHT
	_backdrop_camera.fov = 60.0
	_backdrop_camera.make_current()
	Session.place_changed.connect(_match_place.call_deferred)
	Session.arrived.connect(func(_place: Place) -> void: _step_out())
	Session.roster_changed.connect(_match_roster)
	Session.pose_received.connect(_on_pose_received)
	Session.line_cast.connect(func(id: int) -> void:
		if _gnomes.has(id):
			_gnomes[id].cast_line())
	Session.wave_received.connect(_on_wave_received)
	Session.pet_moved.connect(func(id: String, state: Dictionary) -> void:
		if _pet(id):
			_pet(id).follow_state(state))
	Session.pet_stroked.connect(_on_pet_stroked)
	Session.day_started.connect(func(_day: int, _notes: Array[String]) -> void: _weather.snap())
	Session.tool_used.connect(_on_tool_used)
	Session.garden_changed.connect(_hear_building)
	Session.garden_changed.connect(_see_gathering)
	Session.garden_changed.connect(_on_companion_command)
	Session.garden_replaced.connect(_reset_invitation)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if Session.garden.market.companion_mode("clover") != "follow":
			return
		if patch.get("find") in ["cottage", "pond", "call"] or (patch.get("find") == "feather" and Session.garden.outing.done):
			_perch_time = 12.0
			Sounds.play_at("songbird", _map.on_ground(Session.garden.first_days.spot("call")), -3.0)
		if patch.get("find") == "lift":
			_celebrating = 1.8
			_clover.greet())
	Session.sleepers_changed.connect(_show_sleepers)
	Settings.changed.connect(func() -> void: _meadow.set_density(Settings.grass_density))


## Builds the land of the garden everyone is in, if it is not there yet.
func _match_place() -> void:
	if _map == Place.here.map():
		return
	_map = Place.here.map()
	if _land:
		_land.queue_free()
	_land = Node3D.new()
	add_child(_land)
	var ground := Ground.new()
	var foliage := Foliage.new()
	_meadow = Meadow.new()
	_scenery = Scenery.new()
	_backdrop = Backdrop.new()
	_market = MarketGreen.new()
	for piece: Node3D in [ground, _meadow, foliage, _scenery, _backdrop, _market]:
		_land.add_child(piece)
	var field := ImageTexture.create_from_image(_map.field)
	ground.build(_map, field)
	_meadow.build(_map, ground.ground_material)
	foliage.build(_map)
	_scenery.build(_map, ground.pond_material)
	_fishing = preload("res://src/world/fishing_rod.gd").new()
	_land.add_child(_fishing)
	_fishing.build(_map, _rod_in_hand)
	_scenery.frame_photo(_favorite)
	wildlife = Wildlife.new()
	_land.add_child(wildlife)
	wildlife.build(foliage, _scenery, _meadow, _robin)
	_robin.perches = _scenery.perches
	_sky.water_surfaces.assign([ground.pond_material])
	_backdrop.build(_map, ground.ground_material)
	if _backdrop.sea_material:
		_sky.water_surfaces.append(_backdrop.sea_material)
	if ground.brook_material:
		_sky.water_surfaces.append(ground.brook_material)
	_sky.water_surfaces.append_array(ground.stream_materials)
	_market.build(_map)
	villagers = Villagers.new()
	_land.add_child(villagers)
	villagers.build(_map)
	_festival = FestivalView.new()
	_land.add_child(_festival)
	_festival.build(_map)
	if Place.here.id == Market.HAZEL_PLACE:
		_land.add_child(OldStump.new())
	if Place.here.id == Place.HOME:
		_finds = preload("res://src/world/first_days_view.gd").new()
		_land.add_child(_finds)
		_finds.build(_map)
	else:
		_finds = preload("res://src/world/local_find_view.gd").new()
		_land.add_child(_finds)
	_grounds = null
	if Market.GROUNDS.has(Place.here):
		_grounds = load(GROUNDS_VIEW.VIEWS[Place.here.id]).new()
		_land.add_child(_grounds)
		_grounds.waters = ground.stream_materials
		_grounds.build(_map, ground.ground_material, _backdrop)
	if _grounds:
		wildlife.settle(_grounds.trunks(), _grounds.thickets(), _grounds.seats())
	else:
		wildlife.settle([], [], [] as Array[Vector3])
	_zen.wildlife = wildlife
	_junior.haunts = wildlife.land()
	_nodes = NodesView.new()
	_land.add_child(_nodes)
	_nodes.build(_map)
	_built.lay_on(ground, _meadow)
	_weather.snap()


## Everyone comes out of the round door together.
func _step_out() -> void:
	_reset_companions()
	_match_place()
	_shown_hour = Session.clock.hour
	_weather.snap()
	var slot := 0
	for id in Session.roster:
		if _gnomes.has(id):
			_gnomes[id].stand_at(_map.on_ground(_arrival_point(slot)) + Vector3.UP * 0.05)
			_face_garden(_gnomes[id])
		slot += 1


func _arrival_point(slot: int) -> Vector2:
	var out := (_map.tunnel_stand - _map.tunnel).normalized()
	return _map.tunnel_stand + out * 0.6 + out.orthogonal() * (slot - 1.5) * 0.9


func _face_garden(gnome: Gnome) -> void:
	var toward := Vector2(0.0, signf(gnome.position.z) * 9.0) - Vector2(gnome.position.x, gnome.position.z)
	gnome.face(atan2(-toward.x, -toward.y))


## Brings everyone in the session into the garden.
func enter() -> void:
	Session.companion_spot = _companion_spot
	_reset_invitation()
	_match_place()
	_finds.refresh()
	if _grounds:
		_grounds.refresh()
	_shown_hour = Session.clock.hour
	_weather.snap()
	_match_roster()
	_beds.refresh()
	_built.refresh()
	_nodes.refresh()
	_show_sleepers()


func leave() -> void:
	Session.companion_spot = Callable()
	_reset_companions()
	_gardener = Session.HOST_ID
	for id: int in _gnomes.keys():
		_remove_gnome(id)
	_beds.refresh()
	_built.refresh()
	_nodes.refresh()
	_weather.snap()
	_backdrop_camera.make_current()


func frame_photo(image: Texture2D) -> void:
	_favorite = image
	_scenery.frame_photo(image)


## A distant wild visitor shouldn't hide a close portrait of a companion.
func photo_focus(camera: Camera3D, crop: Rect2) -> Dictionary:
	var focus := wildlife.focus(camera, crop)
	if focus.has("guest"):
		return focus
	var subject := portrait_subject(camera, crop)
	return {"animal": subject} if subject != "" else focus


## Companions and the doorstep snail earn personal album stamps.
func portrait_subject(camera: Camera3D, crop: Rect2) -> String:
	var candidates := {
		_clover: ["Clover", 0.31, 0.64], _zen: ["Zen", 0.6, 1.2],
		_junior: ["Junior", 0.85, 1.7], _pebble: ["Pebble", 0.24, 0.55], _hazel: ["Hazel", 0.32, 0.7], _puddle: ["Puddle", 0.32, 0.7],
		_scenery._visitors._snail: ["Snail", 0.08, 0.17],
	}
	var best := ""
	var nearest := INF
	for body: Node3D in candidates:
		if not body.is_visible_in_tree():
			continue
		var info: Array = candidates[body]
		var center := body.global_position + Vector3.UP * float(info[1])
		if not camera.is_position_in_frustum(center):
			continue
		var point := camera.unproject_position(center)
		var offset := (point - crop.get_center()) / crop.size
		var height := point.distance_to(camera.unproject_position(center + camera.global_basis.y * float(info[2])))
		if offset.abs().x > 0.32 or offset.abs().y > 0.32 or height < crop.size.y * 0.07 or height > crop.size.y * 1.1:
			continue
		if not wildlife.clear_view(camera.global_position, center):
			continue
		if offset.length() < nearest:
			best = info[0]
			nearest = offset.length()
	return best


func own_gnome() -> Gnome:
	return _gnomes.get(Session.own_id())


func gnome(id: int) -> Gnome:
	return _gnomes.get(id)


func _rod_in_hand() -> ToolModel:
	var caster := gnome(Session.angler)
	return caster.fishing_rod() if caster else null


func _reset_invitation() -> void:
	_perch_time = 0.0
	_invited = false
	_celebrating = 0.0


func _guide_perch(gnome: Gnome) -> Vector3:
	var first := Session.garden.first_days
	var feet := Vector2(gnome.position.x, gnome.position.z)
	if Place.here.id != Place.HOME:
		var market := Session.garden.market
		var id := Market.LOCAL.on(Place.here.id, Session.clock.day, market.nights)
		if id != "" and not Market.LOCAL.is_found(market, Place.here.id):
			var find := Market.LOCAL.spot(Place.here, id, market.nights)
			if feet.distance_to(find) < 9.0:
				return _map.on_ground(find + feet.direction_to(find).orthogonal() * 1.1)
		return Vector3.INF
	if _perch_time > 0.0 and first.perch != "":
		return _map.on_ground(first.spot("call")) + Vector3.UP * 1.12
	var outing := Session.garden.outing
	if outing.active("packet") and feet.distance_to(outing.LEAVES[outing.variant]) < 5.0:
		return _map.on_ground(outing.LEAVES[outing.variant] + Vector2(0.9, -1.0))
	if outing.active("feather") or (outing.active("wings") and Market.WINGS.flying(Session.clock.hour)):
		var goal := outing.point(_map, first, Session.garden.market)
		if outing.id == "wings":
			goal = wildlife.nearest(Market.WINGS.species(outing.variant, Session.clock.day), feet)
		if feet.distance_to(goal) < 9.0:
			var toward := feet.direction_to(goal)
			var perch := goal + toward.orthogonal() * 0.95
			if outing.id == "feather" and not outing.stage and feet.distance_to(goal) > 4.0:
				perch = goal - toward * 3.0
			return _map.on_ground(perch)
	if Session.clock.day >= 6 and not first.kit and feet.distance_to(first.KIT) < 4.0:
		return _map.on_ground(first.KIT + Vector2(1.0, 0.1))
	if Session.clock.day == 5:
		for i in _map.festival_stops.size():
			if (Session.garden.festival_stops & (1 << i)) == 0 and feet.distance_to(_map.festival_stops[i]) < 9.0:
				var flag := _map.festival_stops[i]
				return _map.on_ground(flag + flag.direction_to(feet).orthogonal() * 0.95)
	if Session.clock.day == 1 and not first.pulled and not Session.garden.plants.is_empty():
		if feet.y > 6 and feet.y < 14 and absf(feet.x) < 4:
			return _map.on_ground(first.PLANTER) + Vector3(-0.75, 0.1, 0)
	if Session.clock.day == 2:
		if _celebrating > 0.0:
			return _map.on_ground(first.ROUTE[-1])
		if first.found:
			return Vector3.INF
		if Session.trail_leader:
			return _map.on_ground(first.ROUTE[Session.trail_step])
		if feet.distance_to(first.ROUTE[0]) < 5.0:
			if not _invited:
				Sounds.play_at("songbird", _map.on_ground(first.ROUTE[0]), -3.0)
				_clover.greet()
				_invited = true
			return _map.on_ground(first.ROUTE[0])
	return Vector3.INF


## Clover's own rail, when somebody works close to one.
func _landing_rail(gnome: Gnome) -> Vector3:
	if _is_rail(_clover.landing()) and _clover.landing().distance_to(gnome.position) < RAIL_LEASH:
		return _clover.landing()
	var nearest := RAIL_REACH
	var rail := Vector3.INF
	for piece: Dictionary in Session.garden.layout.pieces.values():
		if piece["kind"] == "landing_rail":
			var top := DecorSpots.place_of(piece) + Vector3.UP * RAIL_HEIGHT
			if top.distance_to(gnome.position) < nearest:
				nearest = top.distance_to(gnome.position)
				rail = top
	return rail


static func _is_rail(top: Vector3) -> bool:
	return top.is_finite() and Session.garden.layout.pieces.values().any(func(piece: Dictionary) -> bool:
		return piece["kind"] == "landing_rail" and DecorSpots.place_of(piece).distance_to(top - Vector3.UP * RAIL_HEIGHT) < 0.1)


func _reset_companions() -> void:
	_clover.rest()
	for pet in _pets:
		pet.rest()
	_pet_told.clear()
	_pet_wait.clear()


func _companion_spot(id: String) -> Vector3:
	if _pet(id) and _pet(id).visible:
		return _pet(id).position
	if id == "clover" and _clover.visible:
		return _clover.landing()
	return Vector3.INF


func _on_companion_command(patch: Dictionary) -> void:
	if not patch.has("companion"):
		return
	var market := Session.garden.market
	var pet := _pet(patch.companion)
	if pet:
		_pet_told.erase(pet.id)
		_pet_wait.erase(pet.id)
		if not market.companion_here(pet.id):
			pet.rest()
			Session.pets.erase(pet.id)
		elif market.companion_mode(pet.id) == "follow":
			pet.call_over(patch.by)
	else:
		_reset_invitation()
		if not market.companion_here("clover"):
			_clover.rest()
		elif market.companion_mode("clover") == "follow":
			_gardener = patch.by
			_clover.greet()


func _pet(id: String) -> Pet:
	for pet in _pets:
		if pet.id == id:
			return pet
	return null


## The host's animals make up their own minds, and everybody else's follow.
func _mind_pet(pet: Pet, delta: float) -> void:
	if _gnomes.is_empty():
		return
	var market := Session.garden.market
	var is_met := market.has_companion(pet.id)
	var meeting := Session.meeting_spot(pet.id)
	if not (market.companion_here(pet.id) if is_met else meeting.is_finite()):
		if pet.visible:
			pet.rest()
			Session.pets.erase(pet.id)
		return
	if not Session.is_host():
		pet.shadow(_gnomes, delta)
		return
	pet.live(_gnomes, _map, delta, market.stay_spot(pet.id) if is_met else _map.on_ground(meeting))
	var wait: float = _pet_wait.get(pet.id, 0.0) - delta
	_pet_wait[pet.id] = wait
	if not pet.visible or wait > 0.0:
		return
	var state := pet.state()
	# Say it again now and then, for whoever has just joined.
	if state != _pet_told.get(pet.id, {}) or wait < 1.0 / PET_REPORTS - PET_REMINDER:
		_pet_wait[pet.id] = 1.0 / PET_REPORTS
		_pet_told[pet.id] = state
		Session.share_pet(pet.id, state)


func _physics_process(delta: float) -> void:
	for pet in _pets:
		_mind_pet(pet, delta)
	var market := Session.garden.market
	if not Session.is_active() or not market.companion_here("clover") or (market.clover_days == 0 and _perch_time <= 0.0):
		_clover.rest()
		return
	_perch_time = maxf(0.0, _perch_time - delta)
	_celebrating = maxf(0.0, _celebrating - delta)
	if Session.trail_leader:
		_gardener = Session.trail_leader
	if not _gnomes.has(_gardener):
		_gardener = Session.HOST_ID
	if _gnomes.has(_gardener):
		var gnome := _gnomes[_gardener]
		var spot := market.stay_spot("clover")
		if spot.is_finite() and is_equal_approx(spot.y, _map.on_ground(Vector2(spot.x, spot.z)).y + RAIL_HEIGHT) and not _is_rail(spot):
			# She was told to stay on a rail that has been packed up.
			spot.y -= RAIL_HEIGHT
		var perch := spot if spot.is_finite() else _guide_perch(gnome)
		if not perch.is_finite():
			perch = _landing_rail(gnome)
		_clover.follow(gnome, _map, market.bond(), delta, perch, spot.is_finite())


func _process(delta: float) -> void:
	if Session.is_active():
		# Glide through skipped hours, but start a new morning cleanly.
		var target := Session.clock.hour
		_shown_hour = target if target < _shown_hour - 1.0 else lerpf(_shown_hour, target, 1.0 - exp(-4.0 * delta))
	else:
		_shown_hour = BACKDROP_HOUR
		_drift_backdrop(delta)
	_weather.visible = not own_gnome() or own_gnome().position.y > -20.0
	_weather.show_weather(Session.weather, Session.clock.day, _shown_hour, delta)
	_sky.show_sky(_shown_hour, _weather)
	_scenery.set_life(SkyRig.darkness(_shown_hour), Session.today().high, _weather.falling)
	_backdrop.turn_vanes(_weather.breeze, delta)
	_market.light_up(SkyRig.darkness(_shown_hour))
	_market.mind_boxes()
	_festival.light_up(SkyRig.darkness(_shown_hour), delta)
	_part_grass()
	var gnomes: Array[Vector3] = []
	for id in _gnomes:
		gnomes.append(_gnomes[id].position)
	if Session.is_active():
		villagers.live(_shown_hour, SkyRig.darkness(_shown_hour), gnomes, delta)
	villagers.visible = Session.is_active()
	_robin.visit(Session.clock.day, _shown_hour, Session.today(), gnomes, delta,
			_scenery._visitors.bird_perch, _scenery._visitors.bird_turn)
	var listener := get_viewport().get_camera_3d().global_position
	_soundscape.listen(_shown_hour, Session.today(), _weather, _map, listener, delta)
	Sounds.music.suit(_mood(Vector2(listener.x, listener.z)))


## Which tune fits the moment.
func _mood(at: Vector2) -> String:
	if not Session.is_active():
		return "title"
	if SkyRig.darkness(_shown_hour) > 0.6:
		return "night"
	if _map.market_distance(at) < MARKET_EARSHOT:
		return "market"
	return Place.here.id


func _drift_backdrop(delta: float) -> void:
	# A slow swing back and forth, which keeps clear of the cottage and trees.
	if not Settings.less_motion:
		_backdrop_time += delta
	var angle := 0.55 + sin(_backdrop_time * 0.05) * 0.4
	# The same view of each garden, however its land is turned.
	var turned := Vector3(signf(-_map.cottage.x), 1.0, signf(-_map.cottage.y))
	var focus := Vector3(-6.0, 1.6, -13.0) * turned
	var offset := Vector3(sin(angle) * 17.0, 3.4, cos(angle) * 17.0) * turned
	_backdrop_camera.look_at_from_position(focus + offset, focus)


func _part_grass() -> void:
	var positions := PackedVector4Array()
	for id in _gnomes:
		var at := _gnomes[id].position
		positions.append(Vector4(at.x, at.y, at.z, 1.0))
	positions.resize(Session.MAX_PLAYERS)
	_meadow.set_gnomes(positions)
	if _grounds:
		_grounds.walkers = positions


func _match_roster() -> void:
	for id: int in _gnomes.keys():
		if not Session.roster.has(id):
			_remove_gnome(id)
	for id in Session.roster:
		if not _gnomes.has(id):
			_add_gnome(id)
		_gnomes[id].wear(Session.roster[id])


func _add_gnome(id: int) -> void:
	var newcomer := Gnome.new()
	var slot := _gnomes.size()
	var point := _map.spawn + Vector2.from_angle(TAU * slot / Session.MAX_PLAYERS) * SPAWN_SPREAD
	newcomer.setup(id, Session.roster[id], id == Session.own_id(), _map.on_ground(point) + Vector3.UP * 0.05)
	_gnomes[id] = newcomer
	add_child(newcomer)
	_face_garden(newcomer)
	if newcomer.is_own:
		newcomer.take_tools(_beds, _built, Session.roster[id])


func _remove_gnome(id: int) -> void:
	_gnomes[id].queue_free()
	_gnomes.erase(id)


func _on_pose_received(id: int, pose: Dictionary) -> void:
	if _gnomes.has(id) and not _gnomes[id].is_own:
		_gnomes[id].follow_pose(pose)


func _on_pet_stroked(id: String, by: int) -> void:
	if _pet(id):
		_pet(id).stroke(by)
	if _gnomes.has(by):
		_gnomes[by].stroke()


## The animal close enough to stroke, and most squarely in front of the player at this computer, or "".
func pet_in_reach() -> String:
	var gnome := own_gnome()
	var best := ""
	var most := 0.8
	if not gnome:
		return best
	for pet in _pets:
		if not pet.visible or pet.is_petted() or absf(pet.position.y - gnome.position.y) > 1.2:
			continue
		var toward := pet.position - gnome.position
		toward.y = 0.0
		var facing := (-gnome.global_basis.z).dot(toward.normalized())
		if toward.length() < Pet.REACH and facing > most:
			most = facing
			best = pet.id
	return best


func wants_belly_rub(id: String) -> bool:
	return id == _junior.id and _junior.wants_belly_rub()


func _on_wave_received(id: int) -> void:
	if _gnomes.has(id):
		for pet in _pets:
			if Session.garden.market.companion_mode(pet.id) == "follow":
				pet.call_over(id)
		_gnomes[id].wave()
		if Session.clock.day == 2 and not Session.trail_leader:
			_invited = false
			_gardener = id


func _on_tool_used(id: int, tool: Garden.Tool, spot: Vector2) -> void:
	if tool in [Garden.Tool.TROWEL, Garden.Tool.CAN, Garden.Tool.SHEARS, Garden.Tool.BASKET]:
		_gardener = id
		_clover.greet()
	if _gnomes.has(id) and not _gnomes[id].is_own:
		_gnomes[id].swing_tool(tool, GardenView.work_point(spot))


func _see_gathering(patch: Dictionary) -> void:
	var brusher: int = patch["brushed"].get("by", 0) if patch.has("brushed") else 0
	if _gnomes.has(brusher) and not _gnomes[brusher].is_own:
		_gnomes[brusher].brush()
	var id: int = patch["gathered"].get("by", 0) if patch.has("gathered") else 0
	if _gnomes.has(id) and not _gnomes[id].is_own:
		_gnomes[id].swing_tool(patch["gathered"]["tool"], NodesView.work_point(_map, patch["gathered"]))


## A knock of wood wherever something was built or moved.
func _hear_building(patch: Dictionary) -> void:
	for id: int in patch.get("pieces", {}):
		if Session.garden.layout.pieces.has(id):
			Sounds.play_at("brush" if patch.has("painted") else "knock", Session.garden.layout.place_of(id))
			return
		if own_gnome() and own_gnome().builder.is_open:
			Sounds.play("pull", -4.0)
		return


## Friends who have gone to bed are indoors.
func _show_sleepers() -> void:
	for id in _gnomes:
		_gnomes[id].visible = _gnomes[id].is_own or not Session.is_in_bed(id)
