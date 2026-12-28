class_name Wildlife
extends Node3D
## Wild visitors use the shared clock, so arriving late, looking away, or changing
## motion settings never changes where another gardener sees an animal.
const WINGS := preload("res://src/garden/butterflies.gd")
const FLIGHT := preload("res://src/world/butterfly_flight.gd")
const VISITORS := preload("res://src/world/visitors.gd")
const GROUP := &"roaming_wildlife"
const BIRD_CENTER := Vector3.UP * 0.32
const MEADOW_STOPS := 20
const SLACK := 0.055
## Roamers keep the same number however many come: the kind, and which one of the family.
const ROAMERS := 1000
const FAMILY := 10

class Guest:
	var body: Node3D
	var species: int
	var bird: bool
	var habitat := ""
	var height := 0.21
	var rise := 0.0
	var route: Array[Vector3]
	var offset: float
	var spacing: float
	var companion := Vector3.ZERO
	var pose_time := 0.0

	func title() -> String:
		if habitat != "":
			return Market.VISITOR_NAMES[habitat]
		return WINGS.GUIDE.BIRD_NAMES[species] if bird else WINGS.NAMES[species]

	func recorded() -> bool:
		var market := Session.garden.market
		if habitat != "":
			return market.portraits.has(habitat)
		return ((market.birds if bird else market.butterflies) & (1 << species)) != 0

	func center() -> Vector3:
		return body.global_position + (BIRD_CENTER if bird else Vector3.UP * rise)

	## Where its middle was at this hour, for a picture that was taken a moment ago.
	func center_at(hour: float) -> Vector3:
		return at(hour) + (BIRD_CENTER if bird else Vector3.ZERO)

	## How near a photographer has to be.
	func reach() -> float:
		return WINGS.photo_range(bird)

	## See clear_view().
	func slack() -> float:
		return SLACK

	## Each leg includes a long rest. Rise and bank on departure, fold the
	## wings on landing. A negative delta samples the shutter time without
	## disturbing the live model on the host.
	func at(hour: float, delta := -1.0) -> Vector3:
		var step := hour * (4.3 if bird else 5.7) + offset + spacing * route.size()
		var i := floori(step) % route.size()
		var start := route[i]
		var end := route[(i + 1) % route.size()]
		var toward := end - start
		var span := toward.length()
		var kind := FLIGHT.kind_of(species) if not bird else -1
		var dart := not bird and kind == FLIGHT.Kind.DRAGONFLY
		var duration := clampf(span / (52.0 if bird else 24.0), 0.13 if bird else 0.19, 0.5)
		var flight := 1.0 - (1.0 - fmod(step, 1.0)) / duration
		var t := maxf(flight, 0.0)
		var progress := smoothstep(0.0, 1.0, t)
		if dart:
			# A short hover after takeoff and a quick dash between flowers.
			progress = lerpf(progress, smoothstep(0.21, 0.83, t), 0.72)
		var lift := 4.0 * t * (1.0 - t)
		var arc := minf(span * 0.19, 3.5) + (0.83 if bird else 0.53)
		var side := toward.cross(Vector3.UP).normalized()
		var bend := sin(i * 2.4 + offset) * minf(span * 0.17, 1.6)
		var pos := start.lerp(end, progress) + side * (4.0 * progress * (1.0 - progress) * bend)
		pos.y += arc * lift
		var tangent := toward + side * (4.0 * (1.0 - 2.0 * progress) * bend)
		if not bird:
			var bee := kind == FLIGHT.Kind.BEE
			if not bee and not dart:
				# Scallop the path with small turns. Both offsets vanish on
				# the blossom, including when the host samples a past photo.
				var sway := progress * TAU * 1.5 + i + offset
				var reach := minf(0.27, span * 0.065)
				pos += side * (reach * lift * sin(sway))
				pos.y += 0.11 * lift * sin(1.7 * sway)
				tangent += side * (reach * lift * TAU * 1.5 * cos(sway))
			pos.y += 0.092 if bee or dart else 0.054
			pos += companion
		if delta >= 0.0:
			body.position = pos
			# Look into the next arc before leaving the perch. Ease back to
			# facing the clearing after touchdown, when the next leg starts.
			var rest := atan2(start.x, start.z) + (0.76 if i % 2 else -0.76)
			var yaw := lerp_angle(rest, atan2(-tangent.x, -tangent.z), smoothstep(-0.2, -0.015, flight))
			body.rotation.y = lerp_angle(body.rotation.y, yaw, 1.0 - exp(-delta * 10.0))
			var bank := clampf(3.2 * bend / maxf(span, 0.5), -0.42, 0.42) * lift
			if bird:
				(body as Robin).model.pose(delta, flight, bank)
			else:
				pose_time += delta
				var flying := 1.0 if companion != Vector3.ZERO else smoothstep(0.0, 0.19, lift)
				FLIGHT.pose(body, kind, pose_time, flying, bank, 0.23 * (1.0 - 2.0 * t) * lift)
		return pos


var guests: Array[Guest] = []
## Fixed indices for the shelter visitors, then today's wild animals.
var subjects: Array[Guest] = []
var birds := false
var day := -1
var hour := 0.0
var _perches: Array[Vector3] = []
var _border: Array[Vector3] = []
var _beds: Array[Vector3] = []
var _daisies: Array[Vector3] = []
var _meadow: Array[Vector3] = []
var _dirty := true
## The animals that wander on their own business, by number. See fauna.gd and roamer.gd.
var roamers: Dictionary[int, Roamer] = {}
var _wild := Node3D.new()
var _haunts := Haunts.new()
var _scenery: Scenery
var _foliage: Foliage
var _waiting: Array[int] = []
var _roster_key := ""


func _resident(habitat: String, body: Node3D, height: float, rise := 0.0) -> void:
	var guest := Guest.new()
	guest.habitat = habitat
	guest.body = body
	guest.bird = habitat == "birdhouse"
	guest.height = height
	guest.rise = rise
	subjects.append(guest)


func build(foliage: Foliage, scenery: Scenery, meadow: Meadow, robin: Robin) -> void:
	add_to_group(GROUP)
	var residents := scenery._visitors
	_resident("birdhouse", robin, 0.57)
	_resident("pond", residents._frog, 0.2, 0.09)
	_resident("ladybug_logs", residents._ladybug, 0.1, 0.045)
	_resident("bee_hotel", residents._fliers[0], 0.15)
	_resident("butterfly_dish", residents._fliers[1], 0.15)
	_perches.assign(foliage.branches)
	for rock in scenery.rocks:
		if Vector2(rock.x, rock.z).length() < MapData.EDGE_RADIUS:
			_perches.append(rock)
	_perches.sort_custom(_around)
	_border.assign(scenery.flower_tips)
	_border.sort_custom(_around)
	_daisies = meadow.daisies
	# Roamers are also out while the songbirds and butterflies sleep.
	get_parent().add_child(_wild)
	_scenery = scenery
	_foliage = foliage
	Session.garden_replaced.connect(func() -> void: day = -1)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("pieces") or patch.has("plants"):
			_dirty = true
		if patch.has("pieces") and day == Session.clock.day and not birds:
			_wildflowers()
		if patch.has("outing") or patch.has("butterfly"):
			_gather())


static func _around(a: Vector3, b: Vector3) -> bool:
	return atan2(a.z, a.x) < atan2(b.z, b.x)


## Keep the same number and order of stops when someone picks a flower.
## Swap the nearest border stops for open blossoms in the beds.
func _flowers() -> void:
	_dirty = false
	_beds.assign(_border)
	var garden := Session.garden
	for bloom in VISITORS.blossoms(garden):
		var best := -1
		var distance := INF
		for i in _beds.size():
			var gap := _beds[i].distance_squared_to(bloom)
			if _beds[i] == _border[i] and gap < distance:
				distance = gap
				best = i
		if best >= 0:
			_beds[best] = bloom - Vector3.UP * 0.07


## Pick actual daisy heads around the garden, following the same seasonal
## fade as flower.gdshader. Open flower clumps persist in winter.
func _wildflowers() -> void:
	var bloom := float(SeasonLook.on(day).bloom) * 1.01 - 0.01
	_meadow.clear()
	var choices: Dictionary[int, Vector3] = {}
	for flower in _daisies:
		if fposmod(flower.x * 7.31 + flower.z * 3.17, 1.0) > bloom:
			continue
		var point := Vector2(flower.x, flower.z)
		var sector := floori(point.angle() * MEADOW_STOPS / TAU)
		var target := Vector2.from_angle((sector + 0.5) * TAU / MEADOW_STOPS) * (23.0 + 4.0 * sin(day + sector))
		var chosen: Vector3 = choices.get(sector, Vector3.INF)
		if point.distance_squared_to(target) < Vector2(chosen.x, chosen.z).distance_squared_to(target):
			choices[sector] = flower
	for flower in choices.values():
		if not Session.garden.layout.free_at(flower):
			_meadow.append(flower)
	if _meadow.size() < 8:
		_meadow.append_array(_border)
	_meadow.sort_custom(_around)


func _arrive() -> void:
	for guest in guests:
		guest.body.hide()
		guest.body.queue_free()
	subjects.resize(subjects.size() - guests.size())
	guests.clear()
	day = Session.clock.day
	birds = WINGS.perching(hour)
	if not birds:
		_flowers()
		_wildflowers()
	var species := WINGS.visitors(day, birds)
	# A pair of each kind, spread out so there is always life near the lawn
	# and further afield. The birds share a circuit of rocks and branches.
	for i in species.size() * 2:
		var guest := Guest.new()
		guest.species = species[i % species.size()]
		guest.bird = birds
		guest.pose_time = fposmod(2.17 * i + day * 0.71, 7.3)
		# Stagger takeoffs. Keep spacing relative to the current route so a
		# new arrival sees the same flock after someone moves a decoration.
		guest.offset = day + fmod(i * 0.37, 0.85)
		if birds:
			var bird := Robin.new()
			bird.species = guest.species
			bird.phase = guest.pose_time
			add_child(bird)
			guest.body = bird
			guest.height = bird.model.tall()
			guest.route = _perches
			guest.spacing = float(i) / (species.size() * 2)
		else:
			guest.body = FLIGHT.butterfly(self, guest.species)
			guest.body.scale = Vector3.ONE * 1.38
			Paint.shelter(guest.body)
			guest.route = _beds if i < species.size() else _meadow
			guest.spacing = (float(i % species.size()) + (0.5 if i >= species.size() else 0.0)) / species.size()
		guests.append(guest)
		subjects.append(guest)
	_gather()


## A successful sunny outing brings familiar insects alongside the subject.
func _gather() -> void:
	var outing := Session.garden.outing
	if birds or Place.here.id != Place.HOME or outing.day != day or outing.id != "wings" or not outing.done:
		return
	var lead := guests[outing.variant]
	for i in range(guests.size() / 2, guests.size()):
		var guest := guests[i]
		if guest.species != lead.species and guest.recorded():
			guest.route = lead.route
			guest.offset = lead.offset
			guest.spacing = lead.spacing
			guest.companion = Vector3(0.48 * cos(i * 2.4), 0.34, 0.48 * sin(i * 2.4))


## What the animals know about the land.
func land() -> Haunts:
	return _haunts


## Learns the land once everything stands on it. "trunks" are the trees of the grounds, and
## "thickets" the plants there that would hide an animal, and "seats" more places to land.
func settle(trunks: Array[MeshInstance3D], thickets: Array, seats: Array[Vector3]) -> void:
	_haunts.build(_wild, Place.here.map(), Place.here.id, _foliage, _scenery, trunks, thickets, seats)
	_roster_key = ""


## Calls in the animals of the day. Each plans its whole day at once, so only one does so in a frame.
func _call_roamers(at_once := false) -> void:
	var market := Session.garden.market
	var stormy := Session.today().kind == DayWeather.Kind.STORM
	var called := Fauna.guests(Place.here.id, Session.clock.day, market)
	var key := "%s %d %s %d %s %s" % [Place.here.id, Session.clock.day, market.grounds.keys(), market.gardens.size(), stormy, called]
	if key != _roster_key:
		_roster_key = key
		for roamer: Roamer in roamers.values():
			roamer.leave()
		roamers.clear()
		_waiting.clear()
		_haunts.booked.clear()
		for id in Fauna.roster(Place.here.id, Session.clock.day, market.grounds, stormy, called):
			for i: int in Fauna.KINDS[id].get("count", 1):
				_waiting.append(ROAMERS + Fauna.KINDS.keys().find(id) * FAMILY + i)
	while not _waiting.is_empty():
		_call(_waiting.pop_front())
		if not at_once:
			break


func _call(index: int) -> void:
	var market := Session.garden.market
	var id: String = Fauna.KINDS.keys()[(index - ROAMERS) / FAMILY]
	var roamer := Roamer.new()
	var seconds := DayClock.day_length(market.gardens.size()) / (DayClock.DAY_END_HOUR - DayClock.DAY_START_HOUR)
	roamer.plan(id, (index - ROAMERS) % FAMILY, _haunts, Fauna.haunts(id, Place.here.id, market.grounds), Session.clock.day, seconds, _wild)
	roamers[index] = roamer


func _move_roamers(delta: float) -> void:
	_wild.visible = Session.is_active()
	if not _wild.visible or _haunts.map != Place.here.map():
		return
	_call_roamers()
	var camera := get_viewport().get_camera_3d()
	var eyes := camera.global_position if camera else Vector3.INF
	for roamer: Roamer in roamers.values():
		roamer.at(Session.clock.hour, delta)
		roamer.move(delta, eyes)


## Everybody who can be in a picture, by number.
func subject(index: int) -> Guest:
	if index >= ROAMERS:
		return roamers.get(index)
	return subjects[index] if index >= 0 and index < subjects.size() else null


func _process(delta: float) -> void:
	_move_roamers(delta)
	hour = Session.clock.hour
	visible = Session.is_active() and (WINGS.perching(hour) or WINGS.flying(hour))
	if not visible:
		return
	if day != Session.clock.day or birds != WINGS.perching(hour):
		_arrive()
	elif _dirty and not birds:
		_flowers()
	for guest in guests:
		guest.at(hour, delta)


func nearest(species: int, feet: Vector2) -> Vector2:
	var best := Vector2.INF
	if visible and not birds:
		for guest in guests:
			if guest.species == species:
				var point := Vector2(guest.body.position.x, guest.body.position.z)
				if feet.distance_squared_to(point) < feet.distance_squared_to(best):
					best = point
	return best


## "slack" is how near its middle something solid may be, such as the trunk that it clings to.
func clear_view(eyes: Vector3, center: Vector3, slack := SLACK) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(eyes, center, Gnome.WORLD_LAYER)
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(ray)
	# The walls at the edge stop feet, not eyes.
	while not hit.is_empty() and hit.collider.is_in_group(&"unseen"):
		ray.exclude = ray.exclude + [hit.rid]
		hit = space.intersect_ray(ray)
	# A robin on a picket is above the wood but inside the walking obstacle.
	if not hit.is_empty() and hit.collider.is_in_group(&"garden_fence") and hit.position.y > 1.1:
		ray.exclude = ray.exclude + [hit.rid]
		hit = space.intersect_ray(ray)
	return hit.is_empty() or hit.position.distance_to(center) <= slack


## Pick one subject from the saved crop. A hint without an animal name is
## guidance only and can never earn a stamp or a journal entry.
func focus(camera: Camera3D, crop: Rect2) -> Dictionary:
	if not Session.is_active() or not camera or not crop.has_area():
		return {}
	var best := {}
	var score := INF
	var eyes := camera.global_position
	for i: int in range(subjects.size()) + roamers.keys():
		var guest := subject(i)
		if guest.habitat == "" and i < ROAMERS and day != Session.clock.day:
			continue
		var reach := guest.reach()
		var center := guest.center()
		var distance := center.distance_to(eyes)
		if distance > reach * 2.5 or not guest.body.is_visible_in_tree() or not camera.is_position_in_frustum(center):
			continue
		var point := camera.unproject_position(center)
		var offset := ((point - crop.get_center()) / crop.size).abs()
		if offset.x > 0.32 or offset.y > 0.32 or not clear_view(eyes, center, guest.slack()):
			continue
		var height := point.distance_to(camera.unproject_position(center + camera.global_basis.y * guest.height)) / crop.size.y
		var hint := ""
		if distance > reach:
			hint = "Move closer   ·   %.1f m away   ·   Get within %d m" % [distance, reach]
		elif offset.x > 0.18 or offset.y > 0.18:
			hint = "Center the animal"
		elif height < 0.05:
			hint = "Zoom in or move closer"
		elif height > 1.05:
			hint = "Step back or zoom out"
		var rank := offset.length() + float(hint != "")
		if rank >= score:
			continue
		score = rank
		if hint != "":
			best = {"hint": hint}
		else:
			best = {"animal": guest.title(), "guest": i, "known": guest.recorded(), "again": guest is Roamer and guest.recorded() and (guest as Roamer).is_due()}
	return best
