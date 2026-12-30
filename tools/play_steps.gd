extends Node
## The steps that tools/playtest.sh lists, done with the same keys, mouse and buttons a person
## would use. The playtest and the dev bridge (tools/devnotes) share them.
##
## Times are counted in frames of a sixtieth of a second, so run Godot with --fixed-fps 60.

const FRAMES_PER_SECOND := 60.0
const PIXELS_PER_DEGREE := PI / 180.0 / Gnome.MOUSE_SCALE
## Slots are counted from the corner of the first bed.
const ARRIVE_DISTANCE := 0.35
## In the order Godot numbers them.
const PAD_BUTTONS: Array[String] = ["a", "b", "x", "y", "view", "guide", "menu", "left_stick", "right_stick", "lb", "rb", "up", "down", "left", "right"]
const PAD_AXES: Array[String] = ["left_x", "left_y", "right_x", "right_y", "lt", "rt"]

## The game's main scene, already in the tree.
var main: Node
## Where "shot" saves its pictures.
var folder := ""
## Whether losing the desktop focus should leave the game running.
var unattended := false


## Does one step, such as "walk_to 0 -11". False if there is no such step or it cannot be done now.
func run(step: String) -> bool:
	var words := step.split(" ", false)
	return not words.is_empty() and await _run(words[0], step.substr(words[0].length()).strip_edges(), words)


func _run(verb: String, rest: String, words: PackedStringArray) -> bool:
	match verb:
		"forecast_seed":
			if Session.mode != Session.Mode.SOLO or Session.clock.day != 1 or rest.to_int() < 1:
				return false
			Session.weather = Weather.new(rest.to_int(), Place.here.climate)
			Session.garden_replaced.emit()
			await _frames(4)
		"outing":
			var outing := Session.garden.outing
			print("project ", Session.clock.day, " ", Session.garden.project.snapshot())
			print("outing ", Session.clock.day, " ", outing.id, " ", outing.variant, " ", outing.stage, " ", outing.done, " ", Session.outing_clue())
			if Place.here.id != Place.HOME:
				print("find at ", _find_spot(), "   ", Session.outing_clue())
		"coins":
			if not Session.is_host() or rest.to_int() < 1:
				return false
			Session.garden.market.coins = rest.to_int()
			Session.garden_replaced.emit()
		"build":
			if words.size() < 6 or PieceKind.find(words[1]) == null:
				return false
			var from := Vector2i(words[2].to_int(), words[3].to_int())
			var to := Vector2i(words[4].to_int(), words[5].to_int())
			var before := Session.garden.layout.next_id
			Session.build(words[1], from, to)
			await _frames(4)
			return Session.garden.layout.next_id > before
		"travel":
			if not Session.is_host() or Place.find(rest) == null:
				return false
			Session.garden.market.gardens[rest] = true
			Session.suggest_trip(rest)
			await _frames(330)
		"go_to_find":
			if Place.here.id == Place.HOME or _own() == null:
				return false
			var spot := _find_spot()
			_own().stand_at(Place.here.map().on_ground(spot - spot.normalized() * 2.2) + Vector3.UP * 0.1)
			await _look_at(Place.here.map().on_ground(spot) + Vector3.UP * 0.35)
		"nodes":
			for id in Session.garden.wilds.standing:
				print("node: ", Session.garden.wilds.standing[id])
		"node":
			if _own() == null or not await _stand_by_node(rest):
				return false
		"stand":
			if words.size() < 3 or _own() == null:
				return false
			_own().stand_at(Place.here.map().on_ground(Vector2(words[1].to_float(), words[2].to_float())) + Vector3.UP * 0.05)
			await _frames(20)
		"room":
			if words.size() < 3 or _own() == null:
				return false
			_own().stand_at(MapData.ROOM + Vector3(words[1].to_float(), 0.05, words[2].to_float()))
			await _frames(20)
		"fence":
			if words.size() < 5 or _own() == null:
				return false
			var map := Place.here.map()
			await _look_at(map.on_ground(Vector2(words[1].to_float(), words[2].to_float())))
			await _mouse_button(true)
			await _look_at(map.on_ground(Vector2(words[3].to_float(), words[4].to_float())))
			await _frames(3)
			await _mouse_button(false)
		"choose":
			var builder := _own().builder if _own() else null
			var kind := PieceKind.find(rest)
			if not builder or not builder.is_open or not kind:
				return false
			builder.group = Builder.groups.find(kind.group)
			if kind.is_paint():
				builder.color = kind.id
			else:
				builder._choices[builder.group] = kind.id
			builder.chose.emit()
			await _frames(4)
		"decorate", "furnish":
			# Whether or not anybody made it, for a picture.
			var kind := PieceKind.find(words[1]) if words.size() > 3 else null
			if not kind or not Session.is_host():
				return false
			var is_inside := words[0] == "furnish"
			var spot := Vector2(words[2].to_float(), words[3].to_float())
			var stand := Vector3(spot.x, 0.0, spot.y) if is_inside else Place.here.map().on_ground(spot)
			if words.size() > 5:
				stand.y += words[5].to_float()
			var turn := deg_to_rad(words[4].to_float()) if words.size() > 4 else 0.0
			var piece := DecorSpots.create(kind, stand, turn, is_inside)
			Session.garden.market.store(kind.id, 1)
			var problem := Session.garden.why_not_decorate([piece])
			if problem != "":
				print("%s: %s" % [rest, problem])
				Session.garden.market.store(kind.id, -1)
				return true
			Session.decorate(kind.id, stand, stand, turn, is_inside)
		"sit":
			# On the first piece of this kind, wherever it stands.
			for id in Session.garden.layout.pieces:
				if Session.garden.layout.pieces[id]["kind"] == rest:
					Session.sit(id, 0)
					await _frames(30)
					return true
			return false
		"play":
			# Uses a toy or an instrument, as if it was looked at from right beside it.
			for id in Session.garden.layout.pieces:
				if Session.garden.layout.pieces[id]["kind"] == words[1]:
					var piece: Dictionary = Session.garden.layout.pieces[id]
					Session.play_game(id, words[2].to_int() if words.size() > 2 else 0, BuildView.pose_of(piece).origin if piece.has("stand") else _own().position)
					await _frames(4)
					return true
			return false
		"piece":
			# Changes what is written down about the first piece of a kind, or all of them, such as its age.
			var is_found := false
			for id in Session.garden.layout.pieces:
				if words.size() > 3 and Session.garden.layout.pieces[id]["kind"] == words[1]:
					Session.garden.layout.pieces[id][words[2]] = str_to_var(words[3])
					is_found = true
					if words.size() == 4:
						break
			await _frames(40)
			return is_found
		"alone":
			# Asks every companion to stay out of the picture.
			for id: String in Market.COMPANIONS:
				Session.command_companion(id, "away")
			await _frames(4)
		"brew":
			# Every paint, or only the ones named.
			if not Session.is_host():
				return false
			for paint in PieceKind.paints():
				if (rest == "" or paint.id in words) and not paint.id in Session.garden.market.paints:
					Session.garden.market.paints.append(paint.id)
			await _frames(2)
		"paint":
			# The first piece of this kind that is not painted yet, or its whole fence.
			for id in Session.garden.layout.pieces:
				if words.size() > 2 and Session.garden.layout.pieces[id]["kind"] == words[1] and Session.garden.paint_on(id) == "":
					Session.paint(words[2], id, words.size() > 3)
					await _frames(30)
					return true
			return false
		"paper":
			# Hangs a wallpaper in the cottage at no cost, on one wall or on all of them.
			if not Session.is_host() or words.size() < 2 or not Wallpaper.find(words[1]):
				return false
			var coins := Session.garden.market.coins
			Session.garden.market.coins = 1000
			Session.hang_paper(words[1], words[2].to_int() if words.size() > 2 else Wallpaper.EVERY_WALL)
			Session.garden.market.coins = coins
			# Shown at once, without watching it unroll.
			Session.garden_replaced.emit()
			await _frames(4)
		"luck":
			if not Session.is_host():
				return false
			for id in Session.garden.plants:
				Session.garden.plants[id]["luck"] = clampf(rest.to_float(), 0.0, 1.0)
			Session.garden_replaced.emit()
			await _frames(4)
		"materials":
			if not Session.is_host():
				return false
			for material in RawMaterial.all():
				Session.garden.market.materials[material.id] = rest.to_int()
		"trophies":
			# Fills the journal with this many wild finds and one record pumpkin.
			if not Session.is_host():
				return false
			for id: String in preload("res://src/garden/local_finds.gd").FINDS.keys().slice(0, rest.to_int()):
				Session.garden.market.finds[id] = 1
			Session.garden.market.sizes["pumpkin"] = Species.find("pumpkin").biggest * 0.8
		"click":
			return await _click(rest)
		"type":
			for letter in rest:
				var event := InputEventKey.new()
				event.unicode = letter.unicode_at(0)
				await _press(event)
		"key":
			return await _tap(rest)
		"hold":
			if words.size() < 3 or not InputMap.has_action(words[1]):
				return false
			Input.action_press(words[1])
			await _frames(roundi(words[2].to_float() * FRAMES_PER_SECOND))
			Input.action_release(words[1])
		"pad":
			return await _press_pad(words)
		"use":
			await _use(maxf(rest.to_float(), 0.05))
		"aim":
			if words.size() < 3 or _own() == null:
				return false
			await _aim(Vector2(words[1].to_float(), words[2].to_float()))
		"plant":
			return words.size() == 5 and _plant(words[1], Vector2(words[2].to_float(), words[3].to_float()), words[4].to_float())
		"square":
			if words.size() < 3 or _own() == null:
				return false
			await _look_at(MapData.area_middle(Rect2i(words[1].to_int(), words[2].to_int(), 1, 1)))
		"drag":
			if words.size() < 5 or _own() == null:
				return false
			await _look_at(MapData.area_middle(Rect2i(words[1].to_int(), words[2].to_int(), 1, 1)))
			await _mouse_button(true)
			await _look_at(MapData.area_middle(Rect2i(words[3].to_int(), words[4].to_int(), 1, 1)))
			await _mouse_button(false)
		"tend":
			if words.size() < 2 or _own() == null or not await _tend(words):
				return false
		"look":
			if words.size() < 3:
				return false
			var event := InputEventMouseMotion.new()
			event.screen_relative = Vector2(words[1].to_float(), -words[2].to_float()) * PIXELS_PER_DEGREE
			event.relative = event.screen_relative
			Input.parse_input_event(event)
			await _frames(2)
		"face":
			if words.size() < 4 or _own() == null:
				return false
			await _look_at(Vector3(words[1].to_float(), words[2].to_float(), words[3].to_float()))
		"view":
			if words.size() < 7 or _own() == null:
				return false
			_view_from(words)
			await _frames(3)
		"neighbor":
			if words.size() < 2 or not NeighborDay.HOURS.has(words[1]):
				return false
			var where := NeighborDay.now(words[1])
			print("%s: %s" % [words[1], NeighborDay.At.keys()[where["at"]]])
			var folk := (_own().get_parent() as World).villagers.model_of(words[1])
			var face := folk.global_position + Vector3.UP * 0.75
			var from := face - folk.global_basis.z * 2.1 + folk.global_basis.x * 0.9 + Vector3.UP * 0.2
			_view_from(PackedStringArray(["view", str(from.x), str(from.y), str(from.z), str(face.x), str(face.y), str(face.z), "50"]))
			await _frames(1)
		"text_size":
			Settings.text_size = clampf(rest.to_float(), 1.0, 1.25)
			Settings.changed.emit()
			await _frames(2)
		"visit":
			# Walks up to a neighbor, wherever they are, such as "visit pip".
			if _own() == null or not NeighborDay.HOURS.has(rest):
				return false
			var there := NeighborDay.now(rest)
			var spot: Vector2 = Place.here.map().stalls[rest] if there["at"] == NeighborDay.At.STALL else there["spot"] + there["ahead"] * 1.4
			_own().stand_at(Place.here.map().on_ground(spot) + Vector3.UP * 0.1)
			await _look_at(Place.here.map().on_ground(there["spot"]) + Vector3.UP * 0.7)
			await _frames(20)
		"line":
			# Whoever you talk with says one of their lines from data/talk, counted from 0: "line 74".
			var card: TalkCard = main._hud._talk
			if not card.visible or rest.to_int() >= NeighborTalk.LINES[card.neighbor.id].data.size():
				return false
			var line: Dictionary = NeighborTalk.LINES[card.neighbor.id].data[rest.to_int()]
			card._facts = NeighborTalk.here_and_now(card.neighbor.id)
			card._tell(NeighborTalk.words(line["say"], card._facts, line), "", "", {"line": line})
			await _frames(2)
		"favor":
			# A neighbor would like something: "favor pip radish 3", and "favor pip radish 3 5" puts five in the basket.
			if not Session.is_host() or words.size() < 4 or not NeighborDay.HOURS.has(words[1]) or Species.find(words[2]) == null:
				return false
			Session.garden.market.requests[words[1]] = {"species": words[2], "count": words[3].to_int(), "coins": 24, "gift": "pea", "day": Session.clock.day}
			if words.size() > 4:
				Session.garden.market.add_produce(words[2], words[4].to_int(), 1.0)
			Session.garden_replaced.emit()
			await _frames(2)
		"ground":
			if words.size() < 3 or _own() == null:
				return false
			await _look_at(Place.here.map().on_ground(Vector2(words[1].to_float(), words[2].to_float())))
		"walk_to":
			if words.size() < 3 or _own() == null:
				return false
			await _walk_to(Vector2(words[1].to_float(), words[2].to_float()))
		"open":
			# Opens the gate to a part of the garden, such as "open wood".
			if not Session.is_host() or not Place.here.land.get("grounds", {}).has(rest):
				return false
			Session.garden.market.grounds["%s/%s" % [Place.here.id, rest]] = true
			Session.garden_replaced.emit()
			await _frames(4)
		"roamers":
			# Everybody who wanders here today, and where they are now.
			for index in main.world.wildlife.roamers:
				var roamer: Roamer = main.world.wildlife.roamers[index]
				print("roamer %s %d: %s" % [roamer.id, roamer.number, "%.1v" % roamer.body.global_position if roamer.is_here else "away"])
		"roamer":
			# Stands near one of them and looks at it. "roamer rabbit 4" keeps 4 steps away.
			# "roamer rabbit 4 walk" jumps on to when it next does that: rest, walk, fly, hop, climb,
			# or an act of its own, such as "dig".
			if _own() == null or not Fauna.KINDS.has(words[1]):
				return false
			var roamer := _roamer(words[1], words[3] if words.size() > 3 else "rest")
			if roamer == null:
				return false
			await _frames(6)
			var far := words[2].to_float() if words.size() > 2 else Fauna.photo_range(words[1]) * 0.6
			var center := roamer.center()
			var best := Vector3.INF
			for i in 24:
				var side := Vector2.from_angle(i * TAU / 24.0 + 0.7) * far
				var stand: Vector3 = Place.here.map().on_ground(Vector2(center.x, center.z) + side)
				if Place.here.map().is_dry(Vector2(stand.x, stand.z)) and main.world.wildlife.clear_view(stand + Vector3.UP * Gnome.EYE_HEIGHT, center, roamer.slack()):
					# Facing it, if that can be.
					if best == Vector3.INF or -roamer.body.global_basis.z.dot(center.direction_to(stand)) > -roamer.body.global_basis.z.dot(center.direction_to(best)):
						best = stand
			if best == Vector3.INF:
				return false
			_own().stand_at(best + Vector3.UP * 0.05)
			await _look_at(center)
			_look_at(roamer.center())
			await _frames(4)
		"zen", "junior", "pebble", "hazel", "puddle":
			# Keeps him in one pose, turned towards the gnome, and looks at him.
			var market := Session.garden.market
			if not market.has_companion(words[0]):
				market.befriend(words[0])
				await _frames(FRAMES_PER_SECOND)
			var pet: Pet = main.world._pet(words[0])
			if not pet or not pet.visible:
				return false
			var pose: int = PetModel.Pose.get(rest.to_upper(), -1)
			if rest != "" and not pet.model.poses.has(pose):
				return false
			if pose >= 0:
				pet._settle(pose as PetModel.Pose, 600.0)
				pet._turn_to = NAN
				pet.rotation.y = pet._towards(_own()) + 0.5
				await _frames(FRAMES_PER_SECOND)
			_look_at(pet.global_position + Vector3.UP * 0.6)
			await _frames(5)
		"friends":
			# How well the companions know everybody, from 1 to 5.
			Session.garden.market.clover_days = rest.to_int()
			for id: String in Market.NEW_STEPS:
				Session.garden.market.bonds[id] = rest.to_int()
			await _frames(5)
		"evening":
			# The festival evening of "evening autumn", at 7:30 PM or a later hour: "evening autumn 21".
			if words.size() < 2 or not FestivalEvening.ALL.has(words[1]):
				return false
			var festival := (GardenCalendar.SEASON_NAMES.find(words[1].capitalize())) * GardenCalendar.DAYS_PER_SEASON + GardenCalendar.FESTIVAL_START
			var market := Session.garden.market
			_go_to_day(festival, words[2].to_float() if words.size() > 2 else 19.5)
			await _frames(260)
			for neighbor in Neighbor.all():
				market.folk.met[neighbor.id] = true
			for crop: String in ["carrot", "radish", "pumpkin", "tomato"]:
				market.put_in_basket(Species.find(crop), 3, 1.0)
			market.measure(Species.find("carrot"), 100000.0)
			var map := Place.here.map()
			Session.celebrate("begin", map.botanical)
			var middle := FestivalEvening.middle(map, festival)
			var away: Vector2 = map.pond.direction_to(middle) if FestivalEvening.about(festival)["at"] == "pond" else middle.direction_to(map.paths[2][-2])
			var stand := map.on_ground(middle + away * (0.3 if FestivalEvening.about(festival)["at"] == "pond" else 1.9))
			_own().stand_at(stand + Vector3.UP * 0.05)
			await _look_at(map.on_ground(middle - away * 2.0) + Vector3.UP * 0.6)
			var from := map.on_ground(middle + away * 6.0 + away.orthogonal() * 2.0) + Vector3.UP * 2.4
			print("Stand back with view %.1f %.1f %.1f %.1f %.1f %.1f 55" % [from.x, from.y, from.z, middle.x, stand.y + 0.9, middle.y])
			await _frames(260)
		"winter":
			# A snowy afternoon in the cottage: "winter hearth" by a fire with the kettle on, "winter tea" once a
			# neighbor has come in, or "winter sill" at the window with the pots in "winter sill 5" nights.
			var market := Session.garden.market
			var day := 3 * GardenCalendar.DAYS_PER_SEASON + 1
			while Session.weather.on(day).kind != DayWeather.Kind.SNOW:
				day += 1
			_go_to_day(day, 16.0)
			await _frames(260)
			for neighbor in Neighbor.all():
				market.folk.met[neighbor.id] = true
			_own().stand_at(MapData.ROOM + Vector3(0.9, 0.05, -0.5))
			await _frames(20)
			if rest.begins_with("sill"):
				for i in 3:
					Session.homely("sow", str(i))
				for i in words[2].to_int() if words.size() > 2 else 0:
					for pot in 3:
						market.folk.sill[pot]["wet"] = true
					WinterEvening.pass_night(market.folk)
				Session.garden_changed.emit({"folk": {}})
				_own().stand_at(MapData.ROOM + Vector3(2.7, 0.05, 0.0))
				await _look_at(MapData.ROOM + WinterEvening.SILL + Vector3.UP * 0.1)
				return true
			var kind := PieceKind.find(WinterEvening.HEARTH)
			market.store(kind.id, 1)
			Session.decorate(kind.id, Vector3(2, 0, -2.4), Vector3(2, 0, -2.4), 0.0, true)
			for id in Session.garden.layout.pieces:
				if Session.garden.layout.pieces[id]["kind"] == kind.id:
					Session.homely("light", str(id))
					Session.homely("kettle", str(id))
					if rest == "tea":
						Session.clock.hour += WinterEvening.BOILS + 0.01
						Session.homely("pour", str(id))
			await _look_at(MapData.ROOM + Vector3(2.0, 0.4, -2.4))
			await _frames(60)
		"letter":
			# This letter has come, and you stand at the mailbox. See data/letters.json.
			var post := Session.garden.market.post
			if not post.LETTERS.has(rest):
				return false
			var letter: Dictionary = post.LETTERS[rest]
			post.letters.push_front({"id": rest, "day": Session.clock.day + post.letters.size(), "place": Place.here.id, "then": 0, "name": "carrot"})
			post.is_unread = true
			if rest == "catalog":
				WinterEvening.print_catalog(Session.garden.market, Session.clock.day)
			if letter.has("gift"):
				post.pending[letter.gift] = int(letter.count)
			Session.garden_replaced.emit()
			var mailbox := Place.here.map().mailbox
			_own().stand_at(Place.here.map().on_ground(mailbox + mailbox.direction_to(Place.here.map().spawn) * 1.2) + Vector3.UP * 0.05)
			await _look_at(Place.here.map().on_ground(mailbox) + Vector3.UP * 0.8)
			await _frames(5)
		"signal":
			# Stands at Wren's wind wheels by the bell, and the flag says "signal SMM", or nothing yet.
			var market := Session.garden.market
			market.stories["wren"] = 3
			market.folk.signal_asked = true
			market.folk.flag = rest if WindSignal.MESSAGES.has(rest) else ""
			market.folk.first_flag = market.folk.flag
			Session.garden_replaced.emit()
			var map := Place.here.map()
			var front := WindSignal.front(map)
			var bell := map.on_ground(map.botanical)
			var stand := bell + front * Vector3(-0.5, 0.0, 1.25)
			_own().stand_at(map.on_ground(Vector2(stand.x, stand.z)) + Vector3.UP * 0.05)
			print("Stand back at %.1v, and look at %.1v" % [bell + front * Vector3(0.3, 1.5, 5.0), bell + Vector3.UP])
			await _look_at(bell + front * (WindSignal.WHEELS[WindSignal.SUN] as Vector3) + Vector3.UP * 0.8)
			await _frames(5)
		"wait":
			await _frames(roundi(rest.to_float() * FRAMES_PER_SECOND))
		"hour":
			if not Session.is_host():
				return false
			Session.skip_hours(maxf(rest.to_float() - Session.clock.hour, 0.0))
			await _frames(150)
		"day":
			if not Session.is_host() or rest.to_int() < 1:
				return false
			_go_to_day(rest.to_int(), 8.0)
			await _frames(260)
		"find":
			if not Session.is_host() or not await _find_weather(rest):
				return false
		"shot":
			await _shoot(rest)
		"switch_away":
			unattended = false
			get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
			await _frames(10)
		"state":
			_print_state()
		"buttons":
			for button in _visible_buttons():
				print("button: \"%s\"%s" % [_button_name(button), " (disabled)" if button.disabled else ""])
		_:
			return false
	return true


## The first of its kind to do this today from now on, with the clock moved on to that moment.
func _roamer(id: String, doing: String) -> Roamer:
	var best: Roamer
	var hour := INF
	for roamer: Roamer in main.world.wildlife.roamers.values():
		if roamer.id != id:
			continue
		for leg in roamer.legs:
			var middle := DayClock.DAY_START_HOUR + minf((leg.from + leg.to) / 2.0, leg.from + 3.0) / roamer._seconds
			if middle >= Session.clock.hour and middle < hour and doing in [String(leg.act) if leg.go == Roamer.Go.REST or leg.act == &"swim" else "", (Roamer.Go.keys()[leg.go] as String).to_lower()]:
				hour = middle
				best = roamer
	if best:
		Session.clock.hour = hour
	return best


func _find_spot() -> Vector2:
	var nights := Session.garden.market.nights
	return Market.LOCAL.spot(Place.here, Market.LOCAL.on(Place.here.id, Session.clock.day, nights), nights)


## Turns to look straight at a spot, in squares from the corner of the first bed.
func _aim(spot: Vector2) -> void:
	spot += Vector2(Layout.FIRST_BED.position)
	await _look_at(MapData.spot_position(spot, GardenView.soil_height(spot)))


## Puts a plant in the first bed, already this share of the way to its harvest, or left
## unpicked past its best for a share of 2. Shares in between leave it for a part of that time.
func _plant(species_id: String, spot: Vector2, share: float) -> bool:
	var garden := Session.garden
	spot += Vector2(Layout.FIRST_BED.position)
	garden.market.seeds[species_id] = maxi(garden.market.seeds.get(species_id, 0), 1)
	garden.use(Garden.Tool.SHOVEL, spot)
	garden.use(Garden.Tool.TROWEL, spot, species_id)
	var id := garden.plant_at(spot)
	if not id:
		return false
	garden.plants[id]["growth"] = garden.species_of(id).days * minf(share, 1.0)
	garden.plants[id]["ripe_nights"] = roundi((garden.species_of(id).keeps_days + 1) * maxf(share - 1.0, 0.0))
	Session.garden_replaced.emit()
	return true


func _look_at(point: Vector3) -> void:
	var eyes := _own().belt.global_position
	var offset := point - eyes
	_own().face(atan2(-offset.x, -offset.z))
	_own().pitch = atan2(offset.y, Vector2(offset.x, offset.z).length())
	await _frames(4)


func _use(seconds: float) -> void:
	await _mouse_button(true)
	await _frames(roundi(seconds * FRAMES_PER_SECOND))
	await _mouse_button(false)
	await _frames(18)


func _mouse_button(is_down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = is_down
	Input.parse_input_event(event)
	await _frames(2)


## Walks to each spot and clicks it with the tool in hand: tend X Y X Y ...
func _tend(words: PackedStringArray) -> bool:
	for i in range(1, words.size() - 1, 2):
		var spot := Vector2(words[i].to_float(), words[i + 1].to_float())
		if not Session.garden.has_spot(spot + Vector2(Layout.FIRST_BED.position)):
			return false
		var at := MapData.spot_position(spot + Vector2(Layout.FIRST_BED.position))
		if Vector2(at.x - _own().position.x, at.z - _own().position.z).length() > 2.2:
			await _walk_to(Vector2(at.x, at.z + 1.6))
		await _aim(spot)
		await _use(0.05)
	return true


## Jumps to a date without playing the days between.
func _go_to_day(day: int, hour: float) -> void:
	Session.clock.day = day
	Session.clock.hour = hour
	Session.garden.rained = 0.0
	Session.garden_replaced.emit()
	Session.day_started.emit(day, [] as Array[String])


func _find_weather(text: String) -> bool:
	for day in range(Session.clock.day, Session.clock.day + GardenCalendar.DAYS_PER_YEAR):
		var weather := Session.weather.on(day)
		if weather.name_text().to_lower() == text.to_lower():
			_go_to_day(day, (weather.starts + weather.ends) / 2.0 if weather.ends > 0.0 else 12.0)
			await _frames(260)
			return true
	return false


func _own() -> Gnome:
	return main.world.own_gnome() if Session.is_active() else null


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _press(event: InputEvent) -> void:
	for down: bool in [true, false]:
		var half := event.duplicate()
		half.pressed = down
		Input.parse_input_event(half)
		await _frames(2)


func _tap(action: String) -> bool:
	if not InputMap.has_action(action):
		return false
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			await _press(event)
			return true
	return false


## "pad a" presses a button, and "pad left_y -1 2" pushes a stick or trigger for two seconds.
func _press_pad(words: PackedStringArray) -> bool:
	if words.size() < 2:
		return false
	var button := PAD_BUTTONS.find(words[1])
	if button >= 0:
		for is_down: bool in [true, false]:
			var press := InputEventJoypadButton.new()
			press.button_index = button as JoyButton
			press.device = Controls.SCRIPTED_PAD
			press.pressed = is_down
			Input.parse_input_event(press)
			await _frames(roundi(words[2].to_float() * FRAMES_PER_SECOND) if is_down and words.size() > 2 else 4)
		return true
	var axis := PAD_AXES.find(words[1])
	if axis < 0 or words.size() < 4:
		return false
	for value: float in [words[2].to_float(), 0.0]:
		var push := InputEventJoypadMotion.new()
		push.device = Controls.SCRIPTED_PAD
		push.axis = axis as JoyAxis
		push.axis_value = value
		Input.parse_input_event(push)
		await _frames(roundi(words[3].to_float() * FRAMES_PER_SECOND) if value else 2)
	return true


func _click(text: String) -> bool:
	for button in _visible_buttons():
		if _button_name(button) == text and not button.disabled:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.position = button.get_global_transform_with_canvas() * (button.size / 2.0)
			event.global_position = event.position
			var at := InputEventMouseMotion.new()
			at.position = event.position
			at.global_position = event.position
			get_viewport().push_input(at, true)
			for down: bool in [true, false]:
				var half: InputEventMouseButton = event.duplicate()
				half.pressed = down
				get_viewport().push_input(half, true)
				await _frames(3)
			return true
	return false


func _visible_buttons() -> Array[BaseButton]:
	var found: Array[BaseButton] = []
	for node in main.find_children("*", "BaseButton", true, false):
		if node.is_visible_in_tree():
			found.append(node)
	return found


func _button_name(button: BaseButton) -> String:
	var text: String = button.get("text")
	return text if text != "" else button.tooltip_text


func _walk_to(target: Vector2) -> void:
	var own := _own()
	Input.action_press("move_forward")
	var best := INF
	var stuck_frames := 0
	while stuck_frames < 60:
		var offset := target - Vector2(own.position.x, own.position.z)
		if offset.length() < ARRIVE_DISTANCE:
			break
		own.face(atan2(-offset.x, -offset.y))
		stuck_frames = 0 if offset.length() < best - 0.005 else stuck_frames + 1
		best = minf(best, offset.length())
		await _frames(1)
	Input.action_release("move_forward")
	await _frames(20)
	if stuck_frames >= 60:
		print("stuck %.1f units from (%.1f, %.1f)" % [best, target.x, target.y])


func _shoot(shot_name: String) -> void:
	var was_drawing := RenderingServer.render_loop_enabled
	RenderingServer.render_loop_enabled = true
	await _frames(1)
	await RenderingServer.frame_post_draw
	var path := folder.path_join("%s.jpg" % shot_name.validate_filename())
	var error := get_viewport().get_texture().get_image().save_jpg(path, 0.9)
	RenderingServer.render_loop_enabled = was_drawing
	print("shot: %s" % (path if error == OK else error_string(error)))


func _print_state() -> void:
	var report := {
		"mode": Session.Mode.keys()[Session.mode],
		"date": GardenCalendar.label(Session.clock.day),
		"time": Session.clock.time_label(),
		"weather": "%s, high %d, low %d, snow %.2f" % [Session.today().name_text(), Session.today().high, Session.today().low, Session.snow_depth()],
		"players": Session.roster.values().map(func(player: Dictionary) -> String: return player["name"]),
		"paused": get_tree().paused,
		"mouse_captured": Input.mouse_mode == Input.MOUSE_MODE_CAPTURED,
		"gameplay_input": Controls.mouse_mode == Input.MOUSE_MODE_CAPTURED,
	}
	var market := Session.garden.market
	report["coins"] = market.coins
	report["first_days"] = Session.garden.first_days.snapshot()
	report["trail"] = [Session.trail_leader, Session.trail_step]
	report["seeds"] = market.seeds
	report["asked_for"] = market.requests
	report["basket"] = Session.garden.stores
	report["plants"] = Session.garden.plants.size()
	report["built"] = Session.garden.layout.pieces.values().map(
		func(piece: Dictionary) -> String: return "%s %s %s" % [piece["kind"], piece.get("at", piece.get("stand")), piece.get("size", "indoors" if piece.get("inside") else "free")])
	report["sprinklers_running"] = Session.garden.layout.running_sprinklers().size()
	if _own():
		report["tool"] = Garden.TOOL_NAMES[_own().belt.tool]
		report["prompt"] = _own().belt.offer.get("text", "")
		report["position"] = _own().position.snappedf(0.01)
		report["on_floor"] = _own().is_on_floor()
	print("state: ", report)


## Stands a step from today's first node of a kind, on the side towards the garden.
func _stand_by_node(kind: String) -> bool:
	for id in Session.garden.wilds.standing:
		var node := Session.garden.wilds.standing[id]
		if node["kind"] != kind:
			continue
		var at: Vector2 = node["at"]
		var map := Place.here.map()
		_own().stand_at(map.on_ground(at - at.normalized() * 1.9) + Vector3.UP * 0.05)
		await _frames(20)
		_look_at(map.on_ground(at) + Vector3.UP * 0.2)
		await _frames(20)
		return true
	return false


## A camera of its own, without the gnome or anything on screen in front of it.
func _view_from(words: PackedStringArray) -> void:
	var camera := main.get_node_or_null(^"PictureCamera") as Camera3D
	if not camera:
		camera = Camera3D.new()
		camera.name = "PictureCamera"
		main.add_child(camera)
	var at := Vector3(words[1].to_float(), words[2].to_float(), words[3].to_float())
	var to := Vector3(words[4].to_float(), words[5].to_float(), words[6].to_float())
	var origin := MapData.ROOM if _own().position.y < MapData.ROOM.y + 5.0 else Vector3.ZERO
	camera.fov = words[7].to_float() if words.size() > 7 else 60.0
	camera.look_at_from_position(origin + at, origin + to)
	camera.make_current()
	# Somebody who sits down belongs in the picture.
	_own().visible = Session.seated.has(Session.own_id())
	if _own().visible:
		_own()._model.set_shadow_only(false)
	main._hud.hide()
