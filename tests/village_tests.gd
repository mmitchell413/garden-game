extends Node
## The neighbors' days: where they are, how they get there, and what they can do for you meanwhile.

var checks := 0
var failures := 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAILED: ", what)


## All of them, or only the ones named after "--", such as "winter".
func _ready() -> void:
	var tests := {"days": _test_days, "visits": _test_visits, "meeting": _test_meeting, "cards": _test_cards, "talk": _test_talk,
		"wheels": _test_wheels, "letters": _test_letters, "evenings": _test_evenings, "winter": _test_winter,
		"pad": _test_pad}
	var named := OS.get_cmdline_user_args()
	for test: String in tests:
		if named.is_empty() or test in named:
			await tests[test].call()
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
		_check(not talk._shop.is_visible_in_tree() and talk._next.has_focus(), "%s speaks before you choose" % id)
		talk.skip()
		if id == "pip":
			_equal(talk._topic, "favor", "Pip brings up the favor")
			_press(talk, "“Not just now.”")
			talk.skip()
		_check(talk._shop.is_visible_in_tree() and talk._shop.has_focus() and talk._bye.visible and talk._speech.text != "", "%s has a stall to show at the end" % id)
		talk.close()
	Session.clock.hour = 22.0
	talk.open("pip")
	talk.skip()
	_equal(talk._topic, "", "nobody asks for the same thing twice")
	_check(not talk._shop.visible and talk._bye.has_focus(), "no stall to show at home")
	_press(talk, "“About the radishes...”")
	talk.skip()
	_check(talk._note.text.contains("You have 4. In return: 30 coins"), "but a favor can be done there")
	var coins := market.coins
	Session.told.connect(talk.say)
	_press(talk, "Hand over two radishes")
	_check(market.coins == coins + 30 and market.friendship("pip") == 1, "and it is paid for")
	_equal(talk._pages[0], Neighbor.find("pip").pick_thanks(0), "with thanks")
	talk.skip()
	_check(talk._bye.visible and not talk._speech.text.is_empty(), "and then anything can come next")
	_press(talk, "“Tell me a story?”")
	talk.skip()
	_check(talk._topic == "story" and _button(talk, "How can I help?").has_focus(), "a story by the fire")
	talk.step_back()
	_check(talk.visible and talk._topic == "", "back to the other things")
	talk.step_back()
	_check(not talk.visible and not Session.is_talking, "goodbye")
	# Somebody else brings it while you are asked.
	market.requests["burdock"] = {"species": "radish", "count": 1, "coins": 9, "gift": ""}
	talk.open("burdock")
	talk.skip()
	_equal(talk._topic, "favor", "Burdock asks")
	market.requests.erase("burdock")
	Session.garden_changed.emit({"market": {}})
	talk.skip()
	_check(talk._topic == "" and talk._speech.text.contains("somebody"), "a friend was first")
	talk.close()
	_test_openings(talk)
	_test_pages(talk)
	Session.told.disconnect(talk.say)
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


## Whatever is waiting is brought up once a day, and then there is time for a chat.
func _test_openings(talk: TalkCard) -> void:
	var market := Session.garden.market
	var project := Session.garden.project
	Session.clock.day = 17
	Session.clock.hour = 12.0
	market.folk.met["wren"] = true
	market.stories["wren"] = TalkCard.STORIES.RESTORED
	project.current = "breeze"
	project.found = 16
	var began: Array[String] = []
	for i in 5:
		talk.open("wren")
		began.append(talk._topic)
		talk.skip()
		talk.close()
	_equal(began, ["project", "wheels", "", "", ""] as Array[String], "each once, and then a chat")
	talk.open("wren")
	talk.skip()
	_press(talk, "“About that tangled spool...”")
	talk.skip()
	_check(talk._buttons()[-1].has_focus(), "no project by tapping on")
	var kept := talk._buttons()
	Session.garden_changed.emit({"market": {}})
	Controls.changed.emit()
	_equal(talk._buttons(), kept, "a change elsewhere leaves the buttons in place")
	project.current = ""
	project.found = 0
	talk.close()
	# A line with replies: they stay while you look around, and go with the subject.
	market.folk.met["bramble"] = true
	talk.open("bramble")
	var line: Dictionary = NeighborTalk.LINES["bramble"].data.filter(func(one: Dictionary) -> bool: return one["say"].begins_with("A mouse"))[0]
	talk._tell(line["say"], "", "", {"line": line})
	talk.skip()
	_check(talk._buttons()[0].has_focus() and talk._buttons()[0].text == "“What will you do now?”", "a question waits for an answer")
	talk._open_more(1)
	talk._go_back()
	_equal(talk._buttons()[0].text, "“What will you do now?”", "it is still there after a look around")
	talk._open_story()
	talk.skip()
	_press(talk, "“Another time.”")
	talk.skip()
	_check(talk._buttons().all(func(button: Button) -> bool: return not button.text.contains("mouse")), "nobody answers an old question")
	# A friend's find is not yours.
	var words := talk._speech.text
	Session.garden_changed.emit({"first_days": {}, "find": "pot", "discovery": "A pot"})
	_equal(talk._speech.text, words, "Bramble thanks whoever came for it")
	talk.close()
	# A friend hands it over a moment before you do.
	market.requests["bramble"] = {"species": "radish", "count": 1, "coins": 9, "gift": ""}
	talk.open("bramble")
	talk._tell("Radish?", "favor")
	talk.skip()
	talk._is_giving = true
	market.requests.erase("bramble")
	Session.garden_changed.emit({"market": {}})
	talk._process(TalkCard.THANKS_SECONDS + 0.1)
	_check(not talk._is_giving and talk._pages[0] == TalkCard.FRIEND_FIRST, "and you hear about it")
	talk.close()


## At most three lines at a time, whatever is said, and nothing gets lost.
func _test_pages(talk: TalkCard) -> void:
	var font := talk._speech.get_theme_font("font")
	for width: float in [talk._speech.custom_minimum_size.x, 560.0]:
		var everything: Array[String] = [WindSignal.PLAN, "word ".repeat(200).strip_edges()]
		for who: String in NeighborTalk.LINES:
			for line: Dictionary in NeighborTalk.LINES[who].data:
				everything.append(line["say"])
				everything.append_array(line.get("replies", {}).values())
			everything.append_array(TalkCard.STORIES.TALES[who].values())
			for tale: Array in WinterEvening.WORDS["tales"][who]:
				everything.append("\n\n".join(tale))
		for text in everything:
			var pages := TalkCard.pages_of(text, font, TalkCard.FONT_SIZE, width)
			_check(" ".join(pages) == text.replace("\n\n", " "), "every word of: " + text)
			for page in pages:
				_check(TalkCard._fits(page, font, TalkCard.FONT_SIZE, width), "three lines: " + page)
	talk.open("bramble")
	talk.skip()
	for text: String in everything_long():
		talk._tell(text)
		for page in talk._pages.size():
			talk._finish_page()
			_check(talk._speech.get_line_count() <= TalkCard.LINES, "the box shows three lines, not %d: %s" % [talk._speech.get_line_count(), talk._speech.text])
			talk.advance()
	talk.close()


func everything_long() -> Array:
	return NeighborTalk.LINES["bramble"].data.map(func(line: Dictionary) -> String: return line["say"]) + WinterEvening.WORDS["tales"]["pip"].map(func(tale: Array) -> String: return "\n\n".join(tale))


## A year of a hello a day, and of three a day: how soon does anybody repeat themselves?
func _test_talk() -> void:
	Session.start_solo(GnomeProfile.create("Fern", 0))
	var market := Session.garden.market
	var folk := market.folk
	var keys := {}
	for who: String in NeighborTalk.LINES:
		for line: Dictionary in NeighborTalk.LINES[who].data:
			var key := NeighborTalk.key_of(who, line)
			_check(not keys.has(key), "every line has a key of its own")
			keys[key] = true
			for page: String in line["say"].split("\n\n") + PackedStringArray(line.get("replies", {}).values()):
				_check(page != "" and page.length() <= 190 and not page.contains("—"), "short and plain: " + page)
			_check(line.get("replies", {}).size() <= 2, "two answers at most: " + line["say"])
			for need: String in line:
				_check(need in ["say", "replies", "season", "sky", "at", "from", "to", "bond", "festival", "picked", "medal", "grows", "bare", "pal", "hat", "snow", "frost", "days", "nod", "flag", "letter"], "knows what %s is" % need)
	market.put_in_basket(Species.find("radish"), 2, 1.0)
	var hours := [9.0, 13.0, 20.5]
	for per_day in [1, 3]:
		folk.heard.clear()
		var again := 0
		var talks := 0
		var nods := 0
		var said := {}
		for day in range(1, 225):
			Session.clock.day = day
			market.nights = day
			market.favors["pip"] = day / 40
			for who: String in NeighborTalk.LINES:
				for i: int in per_day:
					Session.clock.hour = hours[i if per_day > 1 else day % 3]
					var facts := NeighborTalk.here_and_now(who)
					var line := NeighborTalk.pick(who, facts, folk)
					_check(not line.is_empty() and NeighborTalk.fits(line, facts), "%s has something to say on day %d" % [who, day])
					var key := NeighborTalk.key_of(who, line)
					var words := NeighborTalk.words(line["say"], facts, line)
					_check(not words.contains("{"), "no gaps in: " + words)
					talks += 1
					nods += int(line.has("nod"))
					again += int(not line.has("nod") and day - said.get(key, -99) <= Folk.REST)
					said[key] = day
					folk.note(who, key, market.nights)
		print("%d a day: %d talks, %d said again within two weeks, %d in passing, %d different lines" % [per_day, talks, again, nods, said.size()])
		_check(again == 0, "nobody repeats themselves within two weeks")
	var copy := Folk.new()
	copy.restore(folk.to_dictionary())
	_check(copy.to_dictionary() == folk.to_dictionary(), "it lasts in a save")
	_check(Garden.from_dictionary(Session.garden.to_dictionary()).market.folk.heard.size() == folk.heard.size(), "with the garden")
	var talk := TalkCard.new()
	add_child(talk)
	folk.met.clear()
	talk.open("wren")
	_check(talk._speech.text == Neighbor.find("wren").hello and folk.met.has("wren"), "a hello the first time")
	talk.close()
	talk.open("wren")
	_check(talk._speech.text != Neighbor.find("wren").hello and folk.heard.size() > 0, "and something else after that")
	talk.free()
	Session.leave(false)


func _test_wheels() -> void:
	Session.start_solo(GnomeProfile.create("Fern", 0))
	var market := Session.garden.market
	var folk := market.folk
	var map := Place.here.map()
	var bell := map.botanical
	_equal(WindSignal.MESSAGES.size(), 8, "eight ways to turn two wheels three times")
	Session.send_signal(WindSignal.ASKED, bell)
	_check(not folk.signal_asked, "not before her story is told")
	for neighbor in Neighbor.all():
		folk.met[neighbor.id] = true
	market.stories["wren"] = TalkCard.STORIES.RESTORED
	var talk := TalkCard.new()
	add_child(talk)
	talk.open("wren")
	_check(talk._speech.text == WindSignal.INVITE, "then she asks")
	talk.skip()
	_press(talk, "teach them")
	talk.skip()
	_press(talk, "Sweet dreams")
	_check(folk.signal_asked and talk._speech.text == WindSignal.CLUES["SMM"], "and passes on the clue")
	talk.close()
	Session.send_signal("SMM", bell + Vector2(30, 0))
	Session.send_signal("SMX", bell)
	_equal(folk.flag, "", "nobody flies a flag from afar, or a wrong one")
	var before := market.friendship("wren")
	for pattern: String in WindSignal.MESSAGES:
		Session.send_signal(pattern, bell)
		_equal(folk.flag, pattern, WindSignal.title(pattern) + " flies")
		talk.open("wren")
		_equal(talk._speech.text, WindSignal.MESSAGES[pattern][1], "and gets an answer")
		talk.close()
		talk.open("wren")
		_check(talk._speech.text != WindSignal.MESSAGES[pattern][1], "once")
		talk.close()
	_equal(folk.first_flag, WindSignal.MESSAGES.keys()[0], "the first is remembered")
	_equal(market.friendship("wren"), before + 1, "and makes her a better friend, once")
	var copy := Folk.new()
	copy.restore(folk.to_dictionary())
	_check(copy.to_dictionary() == folk.to_dictionary(), "the flag lasts in a save")
	for place in Place.all():
		var ground := place.map()
		for mark: String in WindSignal.WHEELS:
			_check(WindSignal.wheel_at(ground, mark).distance_to(ground.botanical) < WindSignal.REACH, "the wheels stand by the bell in " + place.id)
	talk.free()
	Session.leave(false)


func _press(talk: TalkCard, words: String) -> void:
	for button: Button in talk._options.find_children("*", "Button", true, false):
		if button.text.contains(words) and not button.is_queued_for_deletion():
			button.pressed.emit()
			return
	_check(false, "a reply with " + words)


func _button(talk: TalkCard, words: String) -> Button:
	for button in talk._buttons():
		if button.text.contains(words):
			return button
	return Button.new()


func _equal(actual: Variant, expected: Variant, what: String) -> void:
	_check(is_same(actual, expected) or actual == expected, "%s (%s, not %s)" % [what, actual, expected])


## A year of mail in a busy garden, with every question answered.
func _test_letters() -> void:
	Session.start_solo(GnomeProfile.create("Fern", 0))
	var market := Session.garden.market
	var post := market.post
	var weather := Weather.new(7)
	var times := {}
	var soonest := 999
	var gifts := 0
	for day in range(2, 115):
		market.nights = day - 1
		match day:
			10: market.put_in_basket(Species.find("radish"), 2, 1.0)
			15: market.befriend("zen")
			20: market.names["own/rose/1"] = "Morning Kettle"
			30: market.measure(Species.find("carrot"), 100000.0)
			40: market.folk.first_flag = "SMM"
		post.deliver(weather.on(day), Place.HOME, market.nights, market)
		var entry := post.letters[0]
		var letter: Dictionary = post.LETTERS[entry.id]
		if times.has(entry.id):
			soonest = mini(soonest, day - times[entry.id])
			_check(not post.is_keepsake(entry.id), "it comes once: " + entry.id)
		times[entry.id] = day
		gifts += int(letter.has("gift"))
		var text := post.body(entry)
		_check(not text.contains("{") and not text.contains("—") and text.length() < 520, "reads well: " + text)
		if letter.has("replies"):
			_check(post.answer(day, day % 2) and not post.answer(day, 0), "one answer each")
	print("%d letters in a year and a day, %d with gifts, a repeat after %d days at the soonest" % [times.size(), gifts, soonest])
	_check(soonest > 7, "no repeats within a week")
	for id in ["first_harvest", "met_zen", "named", "gold", "wheels", "one_year", "teasel_6", "dot_6"]:
		_check(times.has(id), "%s arrives" % id)
	var kept := post.keepsakes()
	_check(kept.filter(func(entry: Dictionary) -> bool: return entry.id.begins_with("teasel")).size() == 6, "a whole thread is kept")
	for entry in kept:
		if entry.id == "teasel_2":
			var answer: int = kept.filter(func(past: Dictionary) -> bool: return past.id == "teasel_1")[0].reply
			_check(post.body(entry).begins_with(post.LETTERS.teasel_2.then[answer]), "and it remembers what you said")
		if entry.id == "named":
			_check(post.body(entry).contains("Morning Kettle"), "the flower by its name")
	var everyday := post.letters.filter(func(entry: Dictionary) -> bool: return not post.is_keepsake(entry.id))
	_check(post.keep(everyday[0].day) and post.keepsakes().has(everyday[0]), "any letter can be kept")
	var again := Market.from_dictionary(market.to_dictionary()).post
	_check(again.to_dictionary() == post.to_dictionary(), "all of it lasts in a save")
	var old := market.to_dictionary()
	old.post.erase("sent")
	old.post.letters = [{"id": "pie", "day": 113, "place": Place.HOME}]
	again = Market.from_dictionary(old).post
	again.deliver(weather.on(114), Place.HOME, 113, Market.from_dictionary(old))
	_check(not post.LETTERS[again.letters[0].id].has("event"), "no old news in an older garden")
	Session.leave(false)


func _test_evenings() -> void:
	for species in Species.all():
		_check(FestivalView.picked(species).get_aabb().size.length() > 0.02, "%s can lie on a table" % species.id)
	Session.start_solo(GnomeProfile.create("Fern", 0))
	var market := Session.garden.market
	var folk := market.folk
	var map := Place.here.map()
	for neighbor in Neighbor.all():
		folk.met[neighbor.id] = true
	for i in 4:
		var season: String = GardenCalendar.SEASON_NAMES[i].to_lower()
		var kind: Dictionary = FestivalEvening.ALL[season]
		var day := i * 28 + 7
		_check(not FestivalEvening.can_begin(folk, i * 28 + 4, 19.0) and not FestivalEvening.can_begin(folk, i * 28 + 10, 19.0), "only during the festival")
		Session.clock.day = day
		Session.clock.hour = 12.0
		Session.celebrate("begin", map.botanical)
		_check(not FestivalEvening.is_on(folk, Place.here, day), "not at noon")
		Session.clock.hour = 18.5
		_check(FestivalEvening.invitation(folk, day) != "", "the calendar says how to begin")
		Session.celebrate("begin", map.botanical + Vector2(20, 0))
		_check(not FestivalEvening.is_on(folk, Place.here, day), "not from afar")
		Session.celebrate("begin", map.botanical)
		_check(FestivalEvening.is_on(folk, Place.here, day), "the bell begins the " + kind["title"])
		_check(FestivalEvening.invitation(folk, day + 1) == "" and not FestivalEvening.can_begin(folk, day + 1, 19.0), "once in a festival")
		var middle := FestivalEvening.middle(map, day)
		for who: String in NeighborDay.HOURS:
			_equal(NeighborDay.now(who)["at"], NeighborDay.At.FEAST, who + " is there")
			for count in 6:
				_check(not FestivalEvening.line(folk, who, day, 1, count).contains("{"), "a line before")
		market.put_in_basket(Species.find("radish"), 1, 1.0)
		market.put_in_basket(Species.find("carrot"), 2, 1.0)
		var stored := market.count_of("carrot")
		var whats: Array = kind["choices"].map(func(choice: Array) -> String: return choice[0]) if kind["asks"] == "words" else ["carrot", "radish", "tomato", "nothing"]
		Session.celebrate("nonsense", middle)
		Session.celebrate(whats[0], middle + Vector2(30, 0))
		_equal(folk.evening.entries.size(), 0, "nothing comes from nowhere")
		for what: String in whats:
			Session.celebrate(what, middle)
		_equal(folk.evening.entries.size(), mini(int(kind["most"]), 2 if kind["asks"] == "basket" else 1), "as many as fit at the " + kind["title"])
		_equal(market.count_of("carrot"), stored - int(season == "spring"), "the show gives things back, and supper is eaten")
		for who: String in NeighborDay.HOURS:
			for count in 6:
				var line := FestivalEvening.line(folk, who, day, 1, count)
				_check(not line.contains("{") and line.length() < 200, "a line after: " + line)
		var copy := Folk.new()
		copy.restore(folk.to_dictionary())
		_check(copy.to_dictionary() == folk.to_dictionary(), "the evening lasts in a save")
		var card := FestivalCard.new()
		add_child(card)
		card.open()
		card.close()
		card.free()
		for place in Place.all():
			folk.evening.place = place.id
			for who: String in NeighborDay.HOURS:
				var stands: Dictionary = NeighborDay.of(who, place, day, 20.0, 1, Session.weather)
				var ground := place.map()
				_check(ground.is_dry(stands["spot"]) and (stands["spot"] as Vector2).distance_to(FestivalEvening.middle(ground, day)) < 6.5, "%s stands on dry ground in %s" % [who, place.id])
				_equal(NeighborDay.of(who, place, day, 23.9, 1, Session.weather)["at"], NeighborDay.At.HOME, "home before midnight")
				_equal(NeighborDay.of(who, place, day + 1, 12.0, 1, Session.weather)["at"] in [NeighborDay.At.STALL, NeighborDay.At.GARDEN], true, "and back the next day")
		market.post.sent["met_zen"] = 0
		market.post.deliver(Session.weather.on(day + 1), Place.HOME, day, market)
		if i > 0:
			_check(market.post.LETTERS[market.post.letters[0].id].get("event", "").begins_with("evening") or not market.post.sent.is_empty(), "somebody writes about it")
	Session.leave(false)


func _test_winter() -> void:
	Session.start_solo(GnomeProfile.create("Fern", 0))
	var garden := Session.garden
	var market := garden.market
	var folk := market.folk
	var me := Session.own_id()
	var winter := 3 * GardenCalendar.DAYS_PER_SEASON
	var snow := winter + 1
	while Session.weather.on(snow).kind != DayWeather.Kind.SNOW:
		snow += 1
	_check(snow < winter + GardenCalendar.DAYS_PER_SEASON, "it snows in the first winter")
	Session.clock.day = snow
	Session.clock.hour = 15.0
	market.store(WinterEvening.HEARTH, 1)
	Session.decorate(WinterEvening.HEARTH, Vector3(2, 0, -2.4), Vector3(2, 0, -2.4), 0.0, true)
	var hearth := -1
	for id in garden.layout.pieces:
		if garden.layout.pieces[id]["kind"] == WinterEvening.HEARTH:
			hearth = id
	_check(hearth >= 0, "the hearth stands")
	var which := str(hearth)
	Session.homely("kettle", which)
	_check(folk.fire.is_empty(), "no kettle over a cold hearth")
	Session.homely("light", which)
	_check(WinterEvening.burns(garden, Place.here.id, hearth, snow, 15.0), "lit in the afternoon")
	_check(not WinterEvening.burns(garden, Place.here.id, hearth, snow + 1, 15.0), "out the next day")
	_check(WinterEvening.warm_spots(garden, hearth).size() == WinterEvening.WARM.size(), "room for three to curl up")
	Session.homely("kettle", which)
	_equal(folk.fire["guest"], "", "strangers don't come for tea")
	_equal(WinterEvening.step(garden, Place.here.id, hearth, snow, 15.1, me), "wait", "it takes a while to boil")
	for who: String in NeighborDay.HOURS:
		folk.met[who] = true
	# Every neighbor in turn, and every tale.
	for round_number in 4 * 3:
		folk.fire = {}
		Session.clock.hour = 15.0
		Session.homely("light", which)
		Session.homely("kettle", which)
		var who: String = folk.fire["guest"]
		_check(who != "" and WinterEvening.guest(folk, Place.here.id, snow, 15.1) == "", "somebody sees the smoke")
		_equal(NeighborDay.now(who)["at"] == NeighborDay.At.TEA, false, "and takes a moment to get here")
		Session.homely("pour", which)
		_check(folk.fire["cups"].is_empty(), "no tea from a cold kettle")
		Session.clock.hour = 16.0
		_equal(NeighborDay.now(who)["at"], NeighborDay.At.TEA, who + " is in for tea")
		_check(not NeighborDay.is_at_stall(who), "and not at the stall")
		var pose := WinterEvening.guest_pose(folk, garden.layout)
		_check(NeighborDay.near(pose.origin + Vector3(0, 0, 1)) == who and NeighborDay.can_meet(who, Vector2(pose.origin.x, pose.origin.z), Place.here.map()), "close enough to talk")
		_equal(NeighborDay.near(MapData.ROOM + Vector3(-3, 0, 2)), "", "but not across the room")
		Session.homely("pour", which)
		Session.homely("pour", which)
		_equal(folk.fire["cups"], [me], "one mug each")
		var before := market.friendship(who)
		var talk := TalkCard.new()
		add_child(talk)
		talk.open(who)
		var told: int = folk.tales.get(who, 0)
		talk.skip()
		_press(talk, "“Tell me a story.”")
		while not talk.is_done():
			_equal(folk.tales.get(who, 0), told, "not told before the end")
			talk.advance()
		talk.close()
		talk.free()
		_equal(market.friendship(who), before + 1, "a tale brings you closer")
		Session.homely("tale")
		_equal(market.friendship(who), before + 1, "once in an evening")
		Session.clock.hour = 22.0
		_equal(NeighborDay.now(who)["at"], NeighborDay.At.HOME, "home by bedtime")
	for who: String in NeighborDay.HOURS:
		_equal(folk.tales.get(who, 0), 3, who + " has told all three")
	# A second chair is for the guest, and nobody else sits on it.
	for x: float in [0.0, 1.0]:
		market.store("rocking_chair", 1)
		Session.decorate("rocking_chair", Vector3(x, 0, -0.6), Vector3(x, 0, -0.6), 0.0, true)
	folk.fire = {}
	Session.clock.hour = 15.0
	Session.homely("light", which)
	Session.homely("kettle", which)
	_check(WinterEvening.guest_sits(folk, garden.layout), "the guest gets a chair")
	var seat: Vector2i = folk.fire["seat"]
	Session.sit(seat.x, seat.y)
	_check(not Session.seated.has(me), "and keeps it")
	# While somebody is in for tea, the hearth and their chair stay put.
	for hour: float in [15.1, 16.0]:
		Session.clock.hour = hour
		for piece: int in [hearth, seat.x]:
			Session.take_back(piece)
			_check(garden.layout.pieces.has(piece), "%d stays at %.1f" % [piece, hour])
			var stood: Vector3 = garden.layout.pieces[piece]["stand"]
			Session.arrange(piece, stood + Vector3(-1, 0, 0.4), 0.0)
			_equal(garden.layout.pieces[piece]["stand"], stood, "and where it was")
	# A second hearth brings no second guest, and doesn't send the first one home.
	var who_came: String = folk.fire["guest"]
	market.store(WinterEvening.HEARTH, 1)
	Session.decorate(WinterEvening.HEARTH, Vector3(0.2, 0, -2.4), Vector3(0.2, 0, -2.4), 0.0, true)
	var second: int = garden.layout.pieces.keys().max()
	_equal(garden.layout.pieces[second]["kind"], WinterEvening.HEARTH, "a second hearth")
	_equal(WinterEvening.step(garden, Place.here.id, second, snow, 16.0, me), "", "one tea fire is plenty")
	Session.homely("light", str(second))
	_equal(WinterEvening.guest(folk, Place.here.id, snow, 16.0), who_came, "still in for tea")
	Session.clock.hour = 21.6
	Session.take_back(hearth)
	_check(not garden.layout.pieces.has(hearth), "free to move once they have gone")
	Session.clock.hour = 16.0
	Session.homely("light", str(second))
	Session.homely("kettle", str(second))
	_equal(folk.fire["id"], second, "tea at the other hearth")
	_equal(folk.fire["guest"], "", "one guest in a day")
	# The festival bell calls a guest away from the fire.
	Session.clock.day = winter + 5
	folk.fire = {"id": second, "day": winter + 5, "place": Place.here.id, "kettle": 16.0, "cups": [], "guest": "pip", "came": true, "seat": Session.NO_SEAT, "stand": Vector3.ZERO, "yaw": 0.0, "tale": false}
	Session.clock.hour = 17.5
	_equal(NeighborDay.now("pip")["at"], NeighborDay.At.TEA, "in for tea on a festival day")
	folk.evening = {"day": winter + 5, "place": Place.here.id, "hour": 17.6, "entries": []}
	Session.clock.hour = 17.7
	_equal(NeighborDay.now("pip")["at"], NeighborDay.At.FEAST, "and out with everyone after the bell")
	_equal(WinterEvening.who_sees(folk, winter + 5, 18.0, Session.weather), "", "nobody comes for tea then")
	folk.evening = {}
	Session.clock.day = snow
	# The windowsill.
	_check(WinterEvening.sill_is_out(folk, snow) and not WinterEvening.sill_is_out(folk, 40), "pots in winter")
	for pot in 3:
		Session.homely("sow", str(pot))
		_check(folk.sill[pot]["wet"], "sown with a drink")
	_equal(WinterEvening.chore(folk, 0, snow), "", "nothing more to do today")
	for night in 30:
		for pot in 3:
			_check(ResourceLoader.exists(FiresideView.MODELS % WinterEvening.model_of(folk.sill[pot])), "a model for night %d of pot %d" % [night, pot])
		WinterEvening.pass_night(folk)
		if night == 0:
			WinterEvening.pass_night(folk)
			_equal(folk.sill[0]["grown"], 1, "a dry pot waits")
		for pot in 3:
			Session.homely("water", str(pot))
	var had := market.count_of("lettuce")
	var clippings := market.compost
	for pot in 3:
		Session.homely(["pick", "pick", "clear"][pot], str(pot))
	_equal(market.count_of("lettuce"), had + 1, "lettuce from the windowsill")
	_equal(market.count_of("parsley"), 1, "and a herb")
	_equal(market.compost, clippings + 1, "and the old bulb is good for something")
	_equal(WinterEvening.plant_for(folk, 1), "chives", "the other herb next")
	Session.homely("sow", "9")
	Session.homely("circle", "radish")
	Session.homely("nonsense", "nonsense")
	# The catalog.
	folk.catalog = {}
	var post := market.post
	post.deliver(Session.weather.on(winter + 9), Place.HOME, 200, market)
	_check(folk.catalog.is_empty(), "not before the middle of winter")
	_equal(post.deliver(Session.weather.on(winter + 12), Place.HOME, 201, market), "Pip", "then Pip writes")
	_equal(post.letters[0].id, "catalog", "with the catalog")
	Session.clock.day = winter + 12
	var on: Array = folk.catalog["on"]
	_check(on.size() >= 4, "a page to choose from")
	for id: String in on:
		Session.homely("circle", id)
	_equal(folk.catalog["circles"].size(), WinterEvening.CIRCLES, "three circles")
	Session.homely("circle", on[0])
	_equal(folk.catalog["circles"].size(), WinterEvening.CIRCLES - 1, "and an eraser")
	Session.homely("circle", on[3])
	var chosen: Array = folk.catalog["circles"].duplicate()
	var card := MailCard.new()
	add_child(card)
	card.open()
	card.close()
	card.free()
	var copy := Folk.new()
	copy.restore(folk.to_dictionary())
	_check(copy.to_dictionary() == folk.to_dictionary(), "the winter lasts in a save")
	post.pending.clear()
	post.deliver(Session.weather.on(winter + 29), Place.HOME, 220, market)
	_equal(post.letters[0].id, "catalog_seeds", "the first post of spring")
	_check(not post.body(post.letters[0]).contains("{"), "names the seeds")
	var saved := post.to_dictionary()
	post.restore(saved)
	for id: String in chosen:
		_equal(post.pending.get(id), WinterEvening.GIFT_SEEDS, id + " is in the envelope")
	post.deliver(Session.weather.on(winter + 30), Place.HOME, 221, market)
	_check(post.letters[0].id != "catalog_seeds", "only once")
	Session.leave(false)


## A controller gets to every button of every card, and left and right stay in the row.
func _test_pad() -> void:
	Session.start_solo(GnomeProfile.create("Fern", 0))
	var market := Session.garden.market
	market.coins = 5000
	market.add_produce("radish", 9, 1.0)
	market.add_produce("pea", 9, 1.0)
	for id: String in NeighborDay.HOURS:
		market.folk.met[id] = true
		market.requests[id] = {"species": "radish", "count": 2, "coins": 30, "gift": ""}
	market.stories["wren"] = TalkCard.STORIES.RESTORED
	Session.clock.hour = 12.0
	var talk := TalkCard.new()
	add_child(talk)
	for day: int in [1, 3, 7]:
		Session.clock.day = day
		for id: String in NeighborDay.HOURS:
			talk.open(id)
			await _walk_card(talk, "%s speaking on day %d" % [id, day])
			talk.skip()
			await _walk_card(talk, "%s on day %d" % [id, day])
			if day == 7 and id == "wren":
				_press(talk, "teach them")
				talk.skip()
				await _walk_card(talk, "choosing a flag")
			if day == 7 and id == "bramble":
				talk._open_tea()
				talk.skip()
				await _walk_card(talk, "tea with Bramble")
			talk._open_story()
			talk.skip()
			await _walk_card(talk, id + "'s story")
			talk.close()
	talk.free()
	var stall := StallCard.new()
	add_child(stall)
	for id: String in NeighborDay.HOURS:
		stall.open(id)
		await _walk_card(stall, id + "'s stall")
		stall.close()
	stall.free()
	var travel := TravelCard.new()
	add_child(travel)
	travel.open()
	await _walk_card(travel, "the Mole Road")
	travel._asked = "prairie"
	travel._price = Place.find("prairie").cost
	travel._balance = market.coins
	travel.refresh()
	await _walk_card(travel, "opening a garden", 2)
	travel.close()
	travel.free()
	var mail := MailCard.new()
	add_child(mail)
	for id: String in ["pie", "teasel_1"]:
		market.post.letters.push_front({"id": id, "day": 1 + market.post.letters.size(), "place": Place.HOME, "then": 0, "name": "carrot"})
	market.post.pending["coins"] = 5
	mail.open()
	await _walk_card(mail, "the mailbox")
	mail.close()
	mail.free()
	var festival := FestivalCard.new()
	add_child(festival)
	for season in 4:
		Session.clock.day = _festival_day(season)
		festival.open()
		await _walk_card(festival, "the festival evening of season %d" % season)
		festival.close()
	festival.free()
	var flag := SignalCard.new()
	add_child(flag)
	flag.open("SMS")
	await _walk_card(flag, "the wind wheels")
	flag.close()
	flag.free()
	var naming := NameCard.new()
	add_child(naming)
	naming.open(Variety.find(OwnBloom.write("dahlia", Color.RED, Color.WHITE, "pompom")))
	await _walk_card(naming, "naming a flower")
	naming.close()
	naming.free()
	Session.leave(false)


func _festival_day(season: int) -> int:
	for day in range(1, GardenCalendar.DAYS_PER_YEAR + 1):
		if GardenCalendar.season_of(day) == season and GardenCalendar.festival_open(day):
			return day
	return 1


## Goes everywhere the D-pad leads from where the card opens. With a limit, only that many
## buttons have to be in reach, for a question that closes when you leave it.
func _walk_card(card: Control, what: String, least := 0) -> void:
	for i in 3:
		await get_tree().process_frame
	var ways := {JOY_BUTTON_DPAD_UP: "up", JOY_BUTTON_DPAD_DOWN: "down", JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right"}
	var start := get_viewport().gui_get_focus_owner()
	_check(start != null and card.is_ancestor_of(start), what + " has a button to start from")
	if not start:
		return
	var reached: Array[Control] = [start]
	var at := 0
	while at < reached.size():
		var from := reached[at]
		at += 1
		for button: JoyButton in ways:
			if not is_instance_valid(from) or not from.is_inside_tree():
				continue
			from.grab_focus()
			if from is LineEdit and button in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
				from.unedit()
			var here := from.get_global_rect()
			for is_down: bool in [true, false]:
				var press := InputEventJoypadButton.new()
				press.device = Controls.SCRIPTED_PAD
				press.button_index = button
				press.pressed = is_down
				get_viewport().push_input(press)
			var to := get_viewport().gui_get_focus_owner()
			_check(to != null and card.is_ancestor_of(to), "%s keeps the focus going %s" % [what, ways[button]])
			if not to:
				continue
			if button in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
				var there := to.get_global_rect()
				_check(here.position.y < there.end.y and there.position.y < here.end.y, "%s: %s of %s stays in the row, not %s" % [what, ways[button], from.get("text"), to.get("text")])
			if to not in reached:
				reached.append(to)
	if least:
		_check(reached.size() >= least, "%s offers %d answers" % [what, least])
		return
	for button: BaseButton in card.find_children("*", "BaseButton", true, false):
		if button.is_visible_in_tree() and not button.disabled:
			_check(button in reached, "%s: %s is in reach" % [what, button.get("text")])
