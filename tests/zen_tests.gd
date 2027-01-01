extends Node
## Zen the cat and what he shares with Junior: his markings, every pose and pace, and how he keeps up with a gnome in the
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
	for kind: GDScript in [ZenModel, JuniorModel]:
		_test_poses(kind.new())
		_test_paces(kind.new())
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


func _lowest(cat: PetModel, bones: Array) -> float:
	var least := INF
	for bone: String in bones:
		for side: String in ["_l", "_r"]:
			least = minf(least, cat._places[bone + side].y)
	return least


func _test_poses(cat: PetModel) -> void:
	add_child(cat)
	for from: PetModel.Pose in cat.poses:
		for to: PetModel.Pose in cat.poses:
			cat.pose = from
			cat.snap()
			cat.pose = to
			for i in FPS:
				cat.animate(DELTA)
				for bone in cat._places:
					var at: Vector3 = cat._places[bone]
					if not at.is_finite() or at.y < 0.03 or at.length() > 2.8:
						_check(false, "%s stays put from pose %d to %d: %s" % [bone, from, to, at])
						break
	for pose: PetModel.Pose in cat.poses:
		cat.pose = pose
		cat.snap()
		for limb: String in ["arm", "foot"]:
			for side: String in ["_l", "_r"]:
				var paw := ("wrist" if limb == "arm" else "foot") + side
				var gap: float = cat._places[paw].distance_to(cat._now[limb + side])
				_check(gap < 0.06, "%s reaches its place in pose %d, off by %.2f" % [paw, pose, gap])
	cat.free()


func _test_paces(cat: PetModel) -> void:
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
	Session.start_solo(GnomeProfile.create("Moss", 0))
	Session.garden.market.bonds["zen"] = 1
	_world = World.new()
	add_child(_world)
	_world.enter()
	var zen: Zen = _world._zen
	var gnome := _world.own_gnome()
	await _run(0.5)
	_check(zen.visible and _gap() < 3.0, "he follows once recruited, %.1f away" % _gap())

	# Round three sides of the first bed. He may not cut across it.
	var bed := Session.garden.layout.beds()[0]
	var area := Session.garden.layout.area_of(bed)
	var low := MapData.area_middle(Rect2i(area.position, Vector2i.ONE))
	var high := MapData.area_middle(Rect2i(area.end - Vector2i.ONE, Vector2i.ONE))
	var corner_at := low - Vector3(1, 0, 1) * MapData.SQUARE * 0.5
	_check(not zen.can_walk(corner_at + Vector3(-0.03, 0, 0.032), corner_at + Vector3(0.08, 0, -0.078), _world._map),
		"Zen avoids a sliver of a bed corner between steps")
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
	_check(_gap() < zen.leash + 0.5, "he rests close by, %.1f away" % _gap())
	_check(absf(zen.position.y - _world._map.height_at(zen.position.x, zen.position.z)) < 0.25, "his paws are on the ground")

	# He settles down when nothing happens.
	await _run(95.0)
	_check(zen.model.pose == PetModel.Pose.SLEEP, "he falls asleep beside a gnome who stays, pose %d" % zen.model.pose)
	var slept_at := zen.position
	await _run(8.0)
	_check(zen.position.distance_to(slept_at) < 0.02, "and sleeps in one place")

	Session.stroke_pet("zen")
	await _run(1.0)
	_check(zen.model.pose == PetModel.Pose.SLEEP and zen.model.bliss == 1.0, "petting does not wake him")
	_check(not (_world.pet_in_reach() == "zen"), "one stroke at a time")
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

	await _test_orders(gnome, zen)

	for place in Place.all():
		if place.id == Place.here.id:
			continue
		var destination := Garden.new()
		destination.market = Session.garden.market
		Session._stand_in(place, destination, Weather.new(3, place.climate))
		Session._settle_in()
		await _run(1.0)
		_check(zen.visible and _gap() < 3.0, "he comes along to %s, %.1f away" % [place.id, _gap()])
	_world.leave()
	await _run(0.1)
	_check(not zen.visible, "he is not in the menu")
	Session.leave()


func _test_orders(gnome: Gnome, zen: Zen) -> void:
	var bird := _world._clover
	var menu := GardenMenu.new()
	add_child(menu)
	menu.open("journal", "wildlife")
	await _run(0.1)
	menu._journal._show_visitor("clover")
	var tile: Button = menu._journal._grid.get_child(0)
	_check(not tile.text.contains("Clover") and tile.icon != ToolIcons.visitor("clover", 42), "unmet Clover has a silhouette and no name")
	_check(not menu._journal._name.text.contains("Clover") and not menu._journal._facts.text.contains("Clover") and not menu._journal._companions.visible, "the preview gives only a clue until she joins")
	menu._journal._show_visitor("zen")
	_check(menu._journal._name.text == "Zen", "a companion already met keeps his name")
	_check(menu._journal._companions.is_visible_in_tree(), "the wildlife journal links to companion controls")
	menu._journal._companions.pressed.emit()
	menu._enter_page()
	var cat := menu._companions._cards[0]
	var clover := menu._companions._cards[2]
	_check(menu.page == "companions" and menu._companions._friends.get_child(0).has_focus() and cat.is_visible_in_tree(), "the first friend is reachable from the rail")
	cat.command.grab_focus()
	_check(cat.command.has_focus(), "and so are its orders")
	_check(not clover.command.visible and not clover.away.visible, "meet Clover before giving her orders")
	_check(clover.tile.text == "???" and clover.title.text == "???" and clover.portrait.texture != ToolIcons.visitor("clover", 118), "the companion page keeps her identity hidden too")
	Session.command_companion("clover", "away")
	Session.command_companion("robin", "away")
	Session.command_companion("zen", "unknown")
	_check(Session.garden.market.companions.is_empty(), "unmet animals, visitors and unknown orders are ignored")

	Session.garden.market.tend_with_clover()
	Session.garden_changed.emit({"market": Session.garden.market.to_dictionary()})
	await _run(0.2)
	_check(clover.command.visible and bird.visible, "Clover joins the open page after gardening")
	_check(clover.tile.text == "Clover" and clover.title.text == "Clover" and clover.portrait.texture == ToolIcons.visitor("clover", 118), "the open card reveals her name and portrait immediately")
	cat.command.pressed.emit()
	var wait_at := zen.position
	_check(cat.command.text == "Follow me" and cat.command.has_focus(), "a second press will resume following")
	gnome.stand_at(gnome.position + Vector3(5.5, 0, 0))
	await _run(0.1)
	var perch := bird.landing()
	_check(bird.position.distance_to(perch) > 0.1, "Clover is on her way to another perch")
	Session._move_trail(Session.own_id(), 1)
	clover.command.pressed.emit()
	_check(Session.trail_leader == 0, "staying releases a guided walk")
	Session.discover("lead", Session.garden.first_days.ROUTE[0])
	_check(Session.trail_leader == 0, "a waiting bird does not start guiding again")
	Session.send_wave()
	Session.tool_used.emit(Session.own_id(), Garden.Tool.CAN, Vector2.ZERO)
	gnome.stand_at(MapData.ROOM + Vector3(0, 0.05, 1.4))
	await _run(3.0)
	_check(zen.visible and Zen._flat(zen.position, wait_at) < 0.01, "waving and walking inside leave Zen in place")
	_check(bird.visible and bird.position.is_equal_approx(perch), "Clover finishes landing and waits through gardening")
	gnome.stand_at(zen.position + Vector3.BACK)
	gnome.face(0.0)
	await _run(0.1)
	_check((_world.pet_in_reach() == "zen"), "a waiting cat can still be petted")
	Session.stroke_pet("zen")
	await _run(0.2)
	_check(zen.is_petted() and cat.command.text == "Follow me", "petting keeps the stay order")

	var market := Session.garden.market
	var saved := market.to_dictionary()
	var old := saved.duplicate(true)
	old.erase("companions")
	_check(Market.from_dictionary(old).companions.is_empty(), "older saves keep both companions following")
	var bad := saved.duplicate(true)
	bad.companions.zen.spot = Vector3.INF
	bad.companions.clover.place = "missing"
	_check(Market.from_dictionary(bad).companions.is_empty(), "invalid spots do not strand either companion")
	market.gardens["prairie"] = true
	for destination: String in ["prairie", Place.HOME]:
		Session.suggest_trip(destination)
		Session._process(Session.TRIP_CURTAIN + 0.1)
		await _run(0.5)
		if destination == "prairie":
			_check(not bird.visible and not zen.visible and not Session.pets.has("zen"), "neither animal follows along the Mole Road")
	_check(zen.visible and Zen._flat(zen.position, wait_at) < 0.01 and bird.visible and bird.position.is_equal_approx(perch),
		"both wait in the original garden")
	gnome.stand_at(MapData.ROOM + Vector3(0, 0.05, 1.4))
	cat.command.pressed.emit()
	await _run(0.5)
	_check(zen.position.distance_to(gnome.position) < 3.0 and bird.position.is_equal_approx(perch),
		"Follow me brings just Zen indoors")
	cat.away.grab_focus()
	cat.away.pressed.emit()
	await _run(0.2)
	_check(cat.command.has_focus() and not zen.visible and not (_world.pet_in_reach() == "zen") and not Session.pets.has("zen") and bird.visible,
		"only Zen takes a break, with focus on calling him back")
	_check(cat.command.text == "Call Zen back" and cat.command.accessibility_name == cat.command.text,
		"the return action names the companion for sighted and screen reader users")
	var path := "user://companions-%d.save" % OS.get_process_id()
	_check(Session.save_copy(path) == OK, "save both companion orders")
	var copy := GardenStore.open(path)
	_check(not copy.is_empty() and copy.garden.market.companions == market.companions, "away and stay both survive reloading")
	DirAccess.remove_absolute(path)
	clover.away.pressed.emit()
	Session.send_wave()
	await _run(0.2)
	_check(not bird.visible and not zen.visible, "an ordinary wave leaves both put away")
	cat.command.pressed.emit()
	await _run(0.5)
	_check(zen.visible and _gap() < 3.0 and not bird.visible, "call just Zen back")
	clover.command.pressed.emit()
	await _run(0.3)
	_check(zen.visible and bird.visible and market.companions.is_empty(), "both can follow again")
	menu.close()
	menu.free()
