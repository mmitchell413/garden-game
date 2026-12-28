extends Node
## The neighbors' days: where they are, how they get there, and what they can do for you meanwhile.

var checks := 0
var failures := 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAILED: ", what)


func _ready() -> void:
	_test_days()
	_test_visits()
	_test_meeting()
	_test_cards()
	print("%d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


## Nobody jumps, walks over the lawn or misses a working day, in any garden.
func _test_days() -> void:
	for place in Place.all():
		var weather := Weather.new(4, place.climate)
		for id: String in NeighborDay.HOURS:
			for day in [3, 9, 12, 15]:
				var before := {}
				var hour := DayClock.DAY_START_HOUR
				while hour < DayClock.DAY_END_HOUR:
					var now := NeighborDay.of(id, place, day, hour, 1, weather)
					if before:
						var gap: float = before["spot"].distance_to(now["spot"])
						_check(gap < 1.8, "%s in %s goes %.1f steps in a moment at %.2f" % [id, place.id, gap, hour])
					if now["at"] == NeighborDay.At.ROAD and now["goal"] == NeighborDay.At.HOME:
						_check(MapData.garden_distance(now["spot"]) > 0.5, "%s keeps off the lawn in %s" % [id, place.id])
					before = now
					hour += 0.02
				_check(NeighborDay.of(id, place, day, 12.0, 1, weather)["at"] == NeighborDay.At.STALL, "%s is at work at noon" % id)
				_check(NeighborDay.of(id, place, day, 22.0, 1, weather)["at"] == NeighborDay.At.HOME, "%s is home at ten" % id)
				_check(NeighborDay.of(id, place, day, 8.0, 1, weather)["at"] == NeighborDay.At.STALL, "%s is there when a new game begins" % id)
			var home := NeighborDay.way(place, id, "home")
			_check(home[-1].distance_to(place.map().porch(id)) < 0.6, "%s walks to their own porch in %s" % [id, place.id])
			_check(home[0].distance_to(place.map().stalls[id]) < 2.3, "and from their own stall")


func _test_visits() -> void:
	var weather := Weather.new(11)
	var met := {}
	for day in range(1, 225):
		var who := NeighborDay.visitor(day, weather)
		if who == "":
			continue
		met[who] = met.get(who, 0) + 1
		_check(day >= NeighborDay.FIRST_VISIT and not weather.on(day).is_wet(), "visits are for dry days later on")
		var now := NeighborDay.of(who, Place.here, day, 15.0, 1, weather)
		_check(now["at"] == NeighborDay.At.GARDEN and MapData.garden_distance(now["spot"]) < 0.0, "%s stands inside the gate" % who)
	_check(met.size() == 4 and met.values().min() >= 5, "everyone drops by: %s" % met)


func _test_meeting() -> void:
	Session.start_solo(GnomeProfile.create("Fern", 0))
	Session.clock.day = 3
	var map := Place.here.map()
	for id in map.stalls:
		Session.clock.hour = 12.0
		var stand := map.on_ground(map.stalls[id])
		_check(NeighborDay.near(stand) == id and NeighborDay.is_at_stall(id), "%s talks across the counter" % id)
		Session.clock.hour = 22.0
		_check(NeighborDay.near(stand) == "" and map.neighbor_near(map.stalls[id]) == id, "only the box at night")
		var room := MapData.room_origin(id)
		_check(NeighborDay.near(room + NeighborDay.home_pose(id).origin + Vector3(-0.6, 0, -0.8)) == id, "%s is in at night" % id)
		_check(NeighborDay.can_meet(id, Vector2(room.x, room.z), map) and NeighborDay.can_meet(id, map.stalls[id], map), "the host agrees")
		_check(not NeighborDay.can_meet(id, Vector2(40, -40), map), "but not from anywhere")
		_check(NeighborDay.rests(id) == (id != "bramble"), "%s rests in the evening" % id)
		var kept := NeighborDay.seat_place(id, NeighborDay.SEATS[id].size() - 1)
		Session.sit(kept.x, kept.y)
		_check(Session.seated.get(Session.own_id()) == kept and not NeighborDay.rests(id), "a guest who has the bench keeps it")
		Session.stand_up()
		Session.sit(kept.x, 9)
		_check(not Session.seated.has(Session.own_id()), "no seat that is not there")
		Session.clock.hour = NeighborDay.HOURS[id][1] + 0.1
		var where := NeighborDay.now(id)
		_check(where["at"] == NeighborDay.At.ROAD and NeighborDay.near(map.on_ground(where["spot"])) == id, "%s can be met on the way" % id)
	Session.leave(false)


func _test_cards() -> void:
	Session.start_solo(GnomeProfile.create("Fern", 0))
	Session.clock.day = 3
	Session.clock.hour = 12.0
	var market := Session.garden.market
	market.add_produce("radish", 4, 1.0)
	market.requests["pip"] = {"species": "radish", "count": 2, "coins": 30, "gift": ""}
	var talk := TalkCard.new()
	add_child(talk)
	for id: String in NeighborDay.HOURS:
		talk.open(id)
		_check(talk._shop.visible and talk._shop.has_focus() and talk._speech.text != "", "%s has a stall to show" % id)
		talk.close()
	Session.clock.hour = 22.0
	talk.open("pip")
	_check(not talk._shop.visible and talk._bye.has_focus(), "no stall to show at home")
	_check(talk._wish.visible and not talk._give.disabled, "but a favor can be done there")
	var coins := market.coins
	talk._give.pressed.emit()
	_check(market.coins == coins + 30 and market.friendship("pip") == 1 and not talk._wish.visible, "and it is paid for")
	talk._toggle_story()
	_check(talk._telling and talk._chapter.has_focus(), "a story by the fire")
	talk.step_back()
	talk.step_back()
	_check(not talk.visible and not Session.is_talking, "goodbye")
	talk.free()
	var stall := StallCard.new()
	add_child(stall)
	stall.open("bramble", true)
	_check(stall._title.text == "Honesty box" and stall._speech.text.ends_with("Bramble"), "a note in place of Bramble")
	coins = market.coins
	Session.trade("sell", "radish", 1)
	_check(market.coins > coins, "the honesty box pays")
	stall.close()
	stall.free()
	Session.leave(false)
