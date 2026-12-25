extends Node
## Zen the cat: his markings, every pose and pace, and how he keeps up with a gnome in the
## garden, through doors and around the beds. Run with tests/run.sh, at a fixed frame rate.

const FPS := 60
const DELTA := 1.0 / FPS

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
	_test_poses()
	_test_paces()
	await _test_company()
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)


func _test_coat() -> void:
	var arrays := GardenKit.mesh(ZenModel.MODEL).surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var paws := 0
	var bib := 0
	var stray := 0
	for i in points.size():
		if absf(tags[i].x - 60.0) > 0.1:
			continue
		var at := points[i]
		var is_white := tags[i].y > 0.0
		if at.y < 0.12:
			paws += 1
			_check(is_white, "the whole paw is white, at %s" % at)
		elif is_white and at.y > 0.45 and at.z < -0.2:
			bib += 1
		elif is_white and at.y > 0.26:
			stray += 1
		if at.y > 1.12 or at.z > 0.65:
			_check(not is_white, "his head and tail are black, at %s" % at)
	_check(paws > 200 and bib > 100, "white paws and a white chest: %d and %d points" % [paws, bib])
	_check(stray == 0, "no other white, saw %d points" % stray)


func _lowest(cat: ZenModel, bones: Array) -> float:
	var least := INF
	for bone: String in bones:
		for side: String in ["_l", "_r"]:
			least = minf(least, cat._places[bone + side].y)
	return least


func _test_poses() -> void:
	var cat := ZenModel.new()
	add_child(cat)
	for from in ZenModel.POSES.size():
		for to in ZenModel.POSES.size():
			cat.pose = from as ZenModel.Pose
			cat.snap()
			cat.pose = to as ZenModel.Pose
			for i in FPS:
				cat.animate(DELTA)
				for bone in cat._places:
					var at: Vector3 = cat._places[bone]
					if not at.is_finite() or at.y < 0.03 or at.length() > 2.6:
						_check(false, "%s stays put from pose %d to %d: %s" % [bone, from, to, at])
						break
	for pose in ZenModel.POSES.size():
		cat.pose = pose as ZenModel.Pose
		cat.snap()
		for limb: String in ["arm", "foot"]:
			for side: String in ["_l", "_r"]:
				var paw := ("wrist" if limb == "arm" else "foot") + side
				var gap: float = cat._places[paw].distance_to(cat._now[limb + side])
				_check(gap < 0.06, "%s reaches its place in pose %d, off by %.2f" % [paw, pose, gap])
	cat.free()


func _test_paces() -> void:
	var cat := ZenModel.new()
	add_child(cat)
	for speed: float in [0.5, 1.3, 2.5, 3.9, 5.0, 7.5]:
		cat.speed = speed
		for i in FPS:
			cat.animate(DELTA)
		var sunk := 0.0
		for i in FPS * 2:
			cat.animate(DELTA)
			sunk = maxf(sunk, 0.09 - _lowest(cat, ["foot", "wrist"]))
		_check(sunk < 0.03, "paws stay above ground at %.1f, sunk %.3f" % [speed, sunk])
	cat.free()


func _run(seconds: float, every := Callable()) -> void:
	for i in roundi(seconds * FPS):
		await get_tree().physics_frame
		if every.is_valid():
			every.call()


func _gap() -> float:
	return Zen._flat(_world._zen.position, _world.own_gnome().position)


func _test_company() -> void:
	Session.start_solo(GnomeProfile.create("Moss", 0, 0))
	_world = World.new()
	add_child(_world)
	_world.enter()
	var zen: Zen = _world._zen
	var gnome := _world.own_gnome()
	await _run(0.5)
	_check(zen.visible and _gap() < 3.0, "he is there from the start, %.1f away" % _gap())

	# Round three sides of the first bed. He may not cut across it.
	var bed := Session.garden.layout.beds()[0]
	var area := Session.garden.layout.area_of(bed)
	var low := MapData.area_middle(Rect2i(area.position, Vector2i.ONE))
	var high := MapData.area_middle(Rect2i(area.end - Vector2i.ONE, Vector2i.ONE))
	gnome.stand_at(_world._map.on_ground(Vector2(low.x - 1.6, high.z + 1.6)) + Vector3.UP * 0.05)
	var in_bed := [0]
	var watch := func() -> void:
		if Session.garden.layout.bed_at(MapData.square_at(zen.position)):
			in_bed[0] += 1
	await _run(8.0, watch)
	for corner: Vector2 in [Vector2(low.x - 1.6, low.z - 1.6), Vector2(high.x + 1.6, low.z - 1.6), Vector2(high.x + 1.6, high.z + 1.6)]:
		for i in FPS * 12:
			var way := corner - Vector2(gnome.position.x, gnome.position.z)
			if way.length() < 0.2:
				break
			gnome.face(atan2(-way.x, -way.y))
			gnome.walk(Vector2(0, -1), false, DELTA)
			await get_tree().physics_frame
			watch.call()
		_check(_gap() < 7.0, "he keeps up around the bed, %.1f behind" % _gap())
	await _run(8.0, watch)
	_check(in_bed[0] == 0, "he keeps out of the bed, in it for %d frames" % in_bed[0])
	_check(_gap() < Zen.LEASH + 0.5, "he rests close by, %.1f away" % _gap())
	_check(absf(zen.position.y - _world._map.height_at(zen.position.x, zen.position.z)) < 0.25, "his paws are on the ground")

	# He settles down when nothing happens.
	await _run(95.0)
	_check(zen.model.pose == ZenModel.Pose.SLEEP, "he falls asleep beside a gnome who stays, pose %d" % zen.model.pose)
	var slept_at := zen.position
	await _run(8.0)
	_check(zen.position.distance_to(slept_at) < 0.02, "and sleeps in one place")

	Session.pet_cat()
	await _run(1.0)
	_check(zen.model.pose == ZenModel.Pose.SLEEP and zen.model.bliss == 1.0, "petting does not wake him")
	_check(not _world.can_pet(), "one stroke at a time")
	await _run(4.0)
	_check(zen.model.bliss == 0.0, "a stroke ends")

	# Through the cottage door and out again.
	gnome.stand_at(MapData.ROOM + Vector3(0, 0.05, 1.4))
	await _run(1.0)
	_check(zen.position.distance_to(gnome.position) < 3.0, "he slips indoors too, %.1f away" % zen.position.distance_to(gnome.position))
	_check(absf(zen.position.y - MapData.ROOM.y) < 0.1, "and stands on the floor, off by %.2f" % (zen.position.y - MapData.ROOM.y))
	Session.set_in_bed(true)
	await _run(1.0)
	gnome.stand_at(_world._map.on_ground(_world._map.spawn) + Vector3.UP * 0.05)
	await _run(1.0)
	_check(_gap() < 3.0 and zen.position.y > -20.0, "and comes out again")

	for place in Place.all():
		if place.id == Place.here.id:
			continue
		Session._stand_in(place, Garden.new(), Weather.new(3, place.climate))
		Session._settle_in()
		await _run(1.0)
		_check(zen.visible and _gap() < 3.0, "he comes along to %s, %.1f away" % [place.id, _gap()])
	_world.leave()
	await _run(0.1)
	_check(not zen.visible, "he is not in the menu")
	Session.leave()
