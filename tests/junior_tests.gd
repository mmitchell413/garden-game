extends Node
## Junior the golden retriever: his coat and sounds, how he greets, plays and rests, and that he leaves
## Zen some room. His poses and paces are checked with Zen's. Run with tests/run.sh, at a fixed frame rate.

const FPS := 60

var _checks := 0
var _failures := 0
var _world: World


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAILED: ", what)


func _ready() -> void:
	_test_coat()
	_test_sounds()
	_test_mouth()
	await _test_company()
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)


func _test_coat() -> void:
	var arrays := GardenKit.mesh(JuniorModel.MODEL).surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var chest := 0
	var back := 0
	for i in points.size():
		_check(tags[i].x > 69.5 and tags[i].x < 73.5, "every point has one of his own colors")
		if absf(tags[i].x - 70.0) > 0.1:
			continue
		var at := points[i]
		if at.z < -0.66 and at.y > 0.75 and at.y < 1.0 and tags[i].y > 0.35:
			chest += 1
		if absf(at.z) < 0.3 and at.y > 1.15 and tags[i].y < 0.2:
			back += 1
	_check(chest > 60 and back > 60, "a pale ruff and a golden back: %d and %d points" % [chest, back])


func _test_sounds() -> void:
	for sound: String in ["woof", "pant", "sniff", "shake", "sigh"]:
		_check(Sounds.versions(sound) == 4, "four versions of %s" % sound)


func _test_mouth() -> void:
	var dog := JuniorModel.new()
	add_child(dog)
	var jaw := func() -> float: return dog._rig.get_bone_pose_rotation(dog._index.jaw).get_angle()
	dog.pose = PetModel.Pose.SLEEP
	for i in FPS * 2:
		dog.animate(1.0 / FPS)
	_check(jaw.call() < 0.03, "he sleeps with his mouth shut, %.2f open" % jaw.call())
	dog.pose = PetModel.Pose.STAND
	dog.speed = 6.0
	for i in FPS * 4:
		dog.animate(1.0 / FPS)
	dog.speed = 0.0
	for i in FPS:
		dog.animate(1.0 / FPS)
	_check(jaw.call() > 0.2, "a run makes him pant, %.2f open" % jaw.call())
	dog.free()


func _run(seconds: float, every := Callable()) -> void:
	for i in roundi(seconds * FPS):
		await get_tree().physics_frame
		if every.is_valid():
			every.call()


func _test_company() -> void:
	Session.start_solo(GnomeProfile.create("Moss", 0))
	Session.garden.market.bonds = {"zen": 2, "junior": 2}
	_world = World.new()
	add_child(_world)
	_world.enter()
	var dog := _world._junior
	var zen := _world._zen
	var gnome := _world.own_gnome()
	var gap := func() -> float: return Pet._flat(dog.position, gnome.position)
	await _run(0.5)
	_check(dog.visible and gap.call() < 3.5, "he is there from the start, %.1f away" % gap.call())
	_check(Pet._flat(dog.position, zen.position) > 0.8, "and not on top of Zen, %.2f away" % Pet._flat(dog.position, zen.position))

	Session.send_wave()
	await _run(0.3)
	_check(dog.model.pose == PetModel.Pose.BOW, "a wave close by is an invitation to play")
	await _run(4.0)

	# One stroke for hello, and a second one for his belly.
	dog._settle(PetModel.Pose.SIT, 60.0)
	Session.stroke_pet("junior")
	await _run(0.5)
	_check(dog.is_petted() and dog.model.bliss == 1.0 and not zen.is_petted(), "only Junior is petted")
	_check(dog.model.pose == PetModel.Pose.SIT, "he keeps his seat for the first stroke")
	await _run(3.5)
	Session.stroke_pet("junior")
	await _run(1.5)
	_check(dog.model.pose == PetModel.Pose.BELLY, "a second stroke rolls him over")
	var shook := [false]
	await _run(9.0, func() -> void: shook[0] = shook[0] or dog.model.pose == PetModel.Pose.SHAKE)
	_check(shook[0], "and he shakes himself when he gets up")

	# He has a belly while he waits somewhere, too.
	Session.command_companion("junior", "stay")
	await _run(1.0)
	Session.stroke_pet("junior")
	await _run(3.5)
	_check(dog.wants_belly_rub(), "he hopes for more after the first stroke")
	Session.stroke_pet("junior")
	await _run(1.5)
	_check(dog.model.pose == PetModel.Pose.BELLY, "a belly rub works while he stays")
	await _run(7.0)
	_check(dog.model.pose == PetModel.Pose.SIT, "and then he waits as before")
	Session.command_companion("junior", "follow")
	await _run(1.0)

	# He keeps up over open ground, and the two of them rest apart.
	# No scent may lead him off meanwhile.
	dog._scent_wait = INF
	var worst := [0.0, 0]
	var from := gnome.position
	for leg in 4:
		gnome.face(leg * PI / 2.0)
		for i in FPS * 4:
			gnome.walk(Vector2(0, -1), false, 1.0 / FPS)
			await get_tree().physics_frame
			worst[0] = maxf(worst[0], gap.call())
			if Session.garden.layout.bed_at(MapData.square_at(dog.position)):
				worst[1] += 1
	_check(worst[0] < 9.0, "he keeps up, %.1f behind at worst" % worst[0])
	_check(worst[1] == 0, "he keeps out of the bed")
	_check(from.distance_to(gnome.position) < 40.0, "the walk stayed in the garden")
	await _run(14.0)
	_check(gap.call() < dog.leash + 0.5, "he rests close by, %.1f away" % gap.call())
	_check(Pet._flat(dog.position, zen.position) > 0.6, "with room for Zen, %.2f away" % Pet._flat(dog.position, zen.position))

	await _run(130.0)
	_check(dog.model.pose == PetModel.Pose.SLEEP, "he falls asleep in the end, pose %d" % dog.model.pose)

	# Orders are his own.
	Session.command_companion("junior", "stay")
	var spot := dog.position
	gnome.stand_at(MapData.ROOM + Vector3(0, 0.05, 1.4))
	await _run(2.0)
	_check(dog.position.distance_to(spot) < 0.05 and zen.position.distance_to(gnome.position) < 3.5, "he waits outside while Zen comes in")
	Session.command_companion("junior", "away")
	await _run(0.2)
	_check(not dog.visible and zen.visible and not Session.pets.has("junior"), "put away just Junior")
	Session.command_companion("junior", "follow")
	await _run(0.5)
	_check(dog.visible and dog.position.distance_to(gnome.position) < 3.5, "and he comes back when called")
	_world.leave()
	await _run(0.1)
	_check(not dog.visible, "he is not in the menu")
	Session.leave()
