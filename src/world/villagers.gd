class_name Villagers
extends Node3D
## The four neighbors themselves, wherever their day takes them. NeighborDay decides where that is.

const NOTICE_DISTANCE := 7.0
const TURN_EASE := 4.0
## Steps in a second above which they hurry, when somebody sleeps or skips an hour.
const CATCH_UP := 9.0
## Dark enough to carry a light.
const LANTERN_NIGHT := 0.2
## Seconds between one bit of work and the next.
const WORK_SECONDS := 5.0

var _map: MapData
var _bodies: Dictionary[String, StaticBody3D] = {}
var _models: Dictionary[String, GnomeModel] = {}
var _lights: Dictionary[String, Node3D] = {}
var _glass: ShaderMaterial
var _has_greeted: Dictionary[String, bool] = {}
var _was_at: Dictionary[String, int] = {}
var _work: Dictionary[String, float] = {}
var _time := 0.0


func build(map: MapData) -> void:
	_map = map
	_glass = Paint.toon(Color("f7dc9a")).duplicate()
	_glass.set_shader_parameter("glow", Palette.BUTTER)
	for neighbor in Neighbor.all():
		var body := StaticBody3D.new()
		body.name = neighbor.id.capitalize()
		add_child(body)
		var shape := CollisionShape3D.new()
		var round_shape := CapsuleShape3D.new()
		round_shape.radius = 0.24
		round_shape.height = 1.2
		shape.shape = round_shape
		shape.position.y = 0.6
		body.add_child(shape)
		var model := GnomeModel.new()
		body.add_child(model)
		model.dress(neighbor.look)
		var light := Node3D.new()
		model.add_child(light)
		BoundaryKit.lantern(light, BoundaryKit.REGIONS[map.land["home"]], _glass, Vector3.ZERO, 0.5)
		model.lantern = light
		Paint.shelter(light)
		light.hide()
		_bodies[neighbor.id] = body
		_models[neighbor.id] = model
		_lights[neighbor.id] = light
		_work[neighbor.id] = WORK_SECONDS * _work.size() / 4.0


func model_of(id: String) -> GnomeModel:
	return _models[id]


## Moves everyone to where the clock has them, with their eyes on whoever is close.
func live(hour: float, night: float, gnomes: Array[Vector3], delta: float) -> void:
	_time += delta
	_glass.set_shader_parameter("glow_strength", 0.6 + night * 1.6)
	for id in _bodies:
		var where := NeighborDay.of(id, Place.here, Session.clock.day, hour, Session.garden.market.gardens.size(), Session.weather)
		var at: int = where["at"]
		var is_new := not _was_at.has(id)
		if not is_new and at != _was_at[id] and NeighborDay.At.TEA in [at, _was_at[id]]:
			# In from the snow, or out into it again.
			Sounds.play_at("knock" if at == NeighborDay.At.TEA else "door", MapData.ROOM + MapData.EXIT + Vector3.UP, -2.0)
			_has_greeted[id] = false
			is_new = true
		elif not is_new and at != _was_at[id] and NeighborDay.At.HOME in [at, _was_at[id]]:
			Sounds.play_at("door", _map.on_ground(where["spot"]) + Vector3.UP, -4.0)
			is_new = true
		_was_at[id] = at
		var body := _bodies[id]
		var model := _models[id]
		_lights[id].visible = at == NeighborDay.At.ROAD and night > LANTERN_NIGHT
		(body.get_child(0) as CollisionShape3D).disabled = at in [NeighborDay.At.ROAD, NeighborDay.At.STALL]
		if at == NeighborDay.At.HOME:
			var pose := NeighborDay.home_pose(id)
			pose.origin += MapData.room_origin(id)
			_be_indoors(id, body, model, pose, NeighborDay.home_sits(id), gnomes, delta)
			continue
		if at == NeighborDay.At.TEA:
			var folk := Session.garden.market.folk
			_be_indoors(id, body, model, WinterEvening.guest_pose(folk, Session.garden.layout), WinterEvening.guest_sits(folk, Session.garden.layout), gnomes, delta)
			continue
		var goal := _footing(where)
		var facing := atan2(-where["ahead"].x, -where["ahead"].y)
		if is_new:
			body.position = goal
			body.rotation.y = facing
		var before := body.position
		body.position = goal if goal.distance_to(before) > CATCH_UP * 4.0 else before.move_toward(goal, CATCH_UP * delta)
		# Steps up onto a board or a bridge are soft.
		if is_new or absf(goal.y - before.y) > 1.5:
			body.position.y = goal.y
		else:
			body.position.y = lerpf(before.y, goal.y, 1.0 - exp(-10.0 * delta))
		var speed := Vector2(body.position.x - before.x, body.position.z - before.z).length() / maxf(delta, 0.001)
		var guest := _closest(body.position, gnomes)
		if at == NeighborDay.At.ROAD:
			body.rotation.y = lerp_angle(body.rotation.y, facing, 1.0 - exp(-6.0 * delta))
			model.rotation.y = 0.0
			model.position = Vector3.ZERO
			model.animate(delta, minf(speed, 4.0), 0.0)
			model.look_aside(clampf(angle_difference(body.rotation.y, _yaw_to(body.position, guest)), -1.0, 1.0) if guest.is_finite() else 0.0)
		else:
			body.rotation.y = lerp_angle(body.rotation.y, facing, 1.0 - exp(-6.0 * delta))
			_keep_company(id, body, model, guest, at == NeighborDay.At.STALL, delta)
		_greet(id, body.position, guest.is_finite())


## Turned to a guest, or at work when there is nobody.
func _keep_company(id: String, body: Node3D, model: GnomeModel, guest: Vector3, is_working: bool, delta: float) -> void:
	var turn := clampf(angle_difference(body.rotation.y, _yaw_to(body.position, guest)), -1.2, 1.2) if guest.is_finite() else 0.0
	var pitch := 0.0
	var aside := 0.0
	if not guest.is_finite() and is_working:
		_work[id] += delta
		var step := floori(_work[id] / WORK_SECONDS)
		var share := fmod(_work[id], WORK_SECONDS) / WORK_SECONDS
		match id:
			"wren":
				# Up at the clouds, then a look across the roofs.
				turn = [0.5, -0.45, 0.1][step % 3]
				pitch = 0.55 * smoothstep(0.1, 0.3, share) * smoothstep(1.0, 0.8, share)
			_:
				aside = [-0.34, 0.05, 0.36][(step * 2) % 3]
				turn = -aside * 0.7
				pitch = -0.4
				if share > 0.28 and share < 0.34 and not model.is_busy():
					model.potter()
	elif not guest.is_finite():
		# Looks about the garden.
		turn = 0.7 * sin(_time * 0.35)
	var ease := 1.0 - exp(-TURN_EASE * delta)
	var before := model.position.x
	model.position.x = lerpf(before, aside, ease * 0.5)
	model.rotation.y = lerp_angle(model.rotation.y, turn, ease)
	_pitches[id] = lerpf(_pitches.get(id, 0.0), pitch, ease)
	model.animate(delta, absf(model.position.x - before) / maxf(delta, 0.001), _pitches[id])
	model.look_aside(0.0)


var _pitches: Dictionary[String, float] = {}


func _be_indoors(id: String, body: Node3D, model: GnomeModel, pose: Transform3D, sits: bool, gnomes: Array[Vector3], delta: float) -> void:
	if sits:
		pose.origin.y -= Gnome.SEAT_DROP
	body.position = pose.origin
	body.rotation.y = pose.basis.get_euler().y
	var guest := _closest(body.position, gnomes)
	if sits:
		model.position = Vector3.ZERO
		model.rotation.y = 0.0
		var goal := clampf(angle_difference(body.rotation.y, _yaw_to(body.position, guest)), -1.1, 1.1) if guest.is_finite() else 0.0
		_pitches[id] = lerp_angle(_pitches.get(id, 0.0), goal, 1.0 - exp(-TURN_EASE * delta))
		model.sit(delta, 0.0, _pitches[id])
	else:
		# At home there is room to turn right round.
		var goal := angle_difference(body.rotation.y, _yaw_to(body.position, guest)) if guest.is_finite() else 0.0
		model.position = Vector3.ZERO
		model.rotation.y = lerp_angle(model.rotation.y, goal, 1.0 - exp(-TURN_EASE * delta))
		if not guest.is_finite() and fmod(_time + body.position.y, 7.0) < delta:
			model.potter()
		model.animate(delta, 0.0, 0.0 if guest.is_finite() or id == "wren" else -0.35)
		model.look_aside(0.0)
	_greet(id, body.position, guest.is_finite())


func _greet(id: String, at: Vector3, is_near: bool) -> void:
	if is_near and not _has_greeted.get(id, false):
		_models[id].wave()
		Sounds.speak(id, at + Vector3.UP)
	_has_greeted[id] = is_near


## The closest gnome in sight, or infinity.
func _closest(at: Vector3, gnomes: Array[Vector3]) -> Vector3:
	var found := Vector3.INF
	var nearest := NOTICE_DISTANCE
	for gnome in gnomes:
		if gnome.distance_to(at) < nearest:
			nearest = gnome.distance_to(at)
			found = gnome
	return found


static func _yaw_to(from: Vector3, to: Vector3) -> float:
	return atan2(from.x - to.x, from.z - to.z)


## On the ground, or on whatever board or bridge lies over it here.
func _footing(where: Dictionary) -> Vector3:
	var foot := _map.on_ground(where["spot"])
	if where["at"] == NeighborDay.At.STALL:
		return foot + Vector3.UP * MarketGreen.STEP
	if not is_inside_tree() or where["at"] != NeighborDay.At.ROAD:
		return foot
	var ray := PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.9, foot + Vector3.DOWN * 0.2, Gnome.WORLD_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position if hit and hit.normal.y > 0.7 else foot
