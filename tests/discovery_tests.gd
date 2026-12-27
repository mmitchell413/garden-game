extends Node
## Simulate spring and summer with and without a perch, plus both branches
## of every neighbor project through winter.
var checks := 0
var failures := 0
var totals := {}
var map := Place.here.map()


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAILED: ", what)


func _ready() -> void:
	_returning_garden()
	_projects(0)
	_projects(1)
	for seed_value in range(1, 65):
		for built in [false, true]:
			_seasons(seed_value, built)
	print("Totals ", totals)
	print("%d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


func _returning_garden() -> void:
	var raw := Garden.new().to_dictionary()
	raw.erase("outing")
	raw.erase("first_days")
	raw.today = 19
	raw.market.coins = 77
	var garden := Garden.from_dictionary(raw)
	var outing := garden.outing
	var market := garden.market
	var first := garden.first_days
	outing.choose(Weather.new(1).on(garden.current_day), 1, market, false, 19)
	_check(outing.day == 19 and outing.recent.size() == 1 and outing.id != "wings", "only today's available outing")
	_check(not first.enabled and market.coins == 77, "established garden keeps progress")
	outing.id = "frame"
	outing.variant = 0
	outing.interact(outing.token(), outing.FRAME, map, first, market, 12)
	_check(outing.scenes == 1 and outing.next_scene() == -1, "one miniature")
	market.fireflies = Market.ALL_LIGHTS
	outing.id = "lantern"
	outing.done = false
	outing.variant = 2
	_check(outing.interact(outing.token(), outing.FRAME, map, first, market, 19).is_empty(), "unlit frame")
	outing.interact(outing.token(), outing.FRAME, map, first, market, 21)
	var request := outing.display_token()
	outing.interact(request, outing.FRAME, map, first, market, 21)
	_check(outing.interact(request, outing.FRAME, map, first, market, 21).is_empty(), "stale display request")
	var saved := Garden.from_dictionary(garden.to_dictionary())
	_check(saved.outing.displayed == 0 and saved.outing.next_scene() == 2, "keeps chosen scene and skips locked one")


func _projects(option: int) -> void:
	var garden := Garden.new()
	var book := garden.project
	for day in range(1, 113):
		garden.current_day = day
		book.morning(day)
		if book.current == "":
			continue
		var key := book.current
		var p: Dictionary = book.PROJECTS[key]
		var stall: Vector2 = map.stalls[p.who]
		_check(book.clue(day) != "", "project clue")
		if not book.found:
			_check(day == p.from, "project opens on time " + key)
			_check(book.act(book.token(), Vector2.ZERO, map, day, 12).is_empty(), "reject distant pickup")
			book.act(book.token(), p.start, map, day, 12)
			_check(book.found == day and not book.busy(p.who, day), "allow a night before choosing")
			_check(book.act(book.token(option), stall, map, day, 12).is_empty(), "no early choice")
		elif not book.decided:
			_check(book.busy(p.who, day), "stall is ready")
			if key in ["sun", "song", "sail"]:
				_check(book.question() != p.ask, "spring choice recalled in summer")
			_check(book.act(book.token(option), Vector2.ZERO, map, day, 12).is_empty(), "must visit stall")
			book.act(book.token(option), stall, map, day, 12)
			_check(book.choice == option and book.action(day, 21) == "", "wait for project")
			_check(book.act(book.token(1 - option), stall, map, day, 12).is_empty(), "first choice stands")
		else:
			var token := "wave" if p.kind in ["house", "kite"] else book.token()
			if p.kind == "light":
				_check(book.act(token, p.end, map, day, 18).is_empty(), "wait for dark")
			_check(book.act(token, Vector2.ZERO, map, day, 21).is_empty(), "visit destination")
			var patch := book.act(token, p.end, map, day, 21)
			if p.kind == "chime":
				_check(patch.get("wind_song") == option and not patch.has("chime"), "independent of duet bell")
			_check(book.completed.get(key) == option and p.memory[option] in book.memories(p.who), "keeps choice")
			var guest := Garden.new()
			guest.apply_patch(patch)
			_check(guest.project.snapshot() == book.snapshot(), "replicated result")
			_check(book.act(token, p.end, map, day, 21).is_empty(), "single completion")
		var saved := Garden.from_dictionary(garden.to_dictionary())
		_check(saved.project.snapshot() == book.snapshot(), "project survives reload")
		garden = saved
		book = garden.project
	_check(book.completed.size() == book.PROJECTS.size(), "all four seasons")
	book.morning(122)
	_check(book.current == "", "completed projects stay finished")
	var late := Garden.new().project
	late.morning(10)
	_check(late.current == "meadow", "first find")
	late.morning(28)
	_check(late.current == "nest", "ignored projects leave room for new ones")
	var pending := late.current
	late.act(late.token(), late.point(), map, 28, 12)
	late.morning(35)
	_check(late.current == pending and late.found == 28, "unfinished spring project crosses seasons")


func _seasons(seed_value: int, built: bool) -> void:
	var weather := Weather.new(seed_value)
	var garden := Garden.new()
	var first := garden.first_days
	first.kit = built
	first.perch = "pond" if built else ""
	var market := garden.market
	var outing := garden.outing
	var sequence: Array[String] = []
	var areas: Array[String] = []
	var streak := 0
	var longest := 0
	var coins := market.coins
	for day in range(1, 57):
		garden.current_day = day
		var today := weather.on(day)
		var prior := outing.recent.duplicate()
		outing.choose(today, seed_value, market, built)
		if day < 8:
			_check(outing.id == "", "first week reserved")
			continue
		_check(not outing.id in prior, "three-day cooldown")
		_check(outing._eligible(outing.id, today, built, 6.0), "eligible")
		_check(day >= 29 or outing.id not in ["bath", "moths"], "summer only")
		_check(outing.clue(6.0, market, first.perch) != "", "morning clue")
		var area: String = outing.AREAS[outing.IDS.find(outing.id)]
		streak = streak + 1 if not areas.is_empty() and area == areas.back() else 1
		longest = maxi(longest, streak)
		areas.append(area)
		sequence.append("%s%d" % [outing.id, outing.variant])
		totals[outing.id] = totals.get(outing.id, 0) + 1
		var old := outing.snapshot()
		outing.choose(today, seed_value + 1, market, built, 19.0)
		_check(old == outing.snapshot(), "same day cannot reroll")
		var point := outing.point(map, first, market)
		var token := outing.token()
		_check(outing.interact(token, Vector2.ZERO, map, first, market, 12).is_empty(), "remote claim")
		match outing.id:
			"rings": outing.trail(point, map, market, 12)
			"frog": outing.wave(point, 12)
			"moths":
				_check(outing.wave(point, 12).is_empty(), "no daytime moths")
				outing.wave(point, 21)
			"wings":
				var insect := Market.WINGS.species(outing.variant, day)
				_check(garden.photograph(insect, false, 18, 1.0).is_empty(), "visitor has left")
				_check(garden.photograph(insect, false, 12, 3.1).is_empty() and not outing.done, "a distant photo cannot complete the outing")
				_check(garden.photograph(insect, false, 12, 2.0).has("outing"), "photograph the featured visitor")
				_check(garden.photograph(insect, false, 12, 1.0).is_empty(), "no repeat collection")
			"lantern":
				_check(outing.trail(point, map, market, 19).is_empty(), "before dark")
				if outing.parade(market):
					outing.trail(point, map, market, 21)
					_check(outing.stage == 1 and not outing.done, "second firefly stop")
					outing.trail(outing.point(map, first, market), map, market, 21)
				elif market.has_plan("moon_lamp"):
					outing.interact(token, point, map, first, market, 21)
				else:
					outing.trail(point, map, market, 21)
					garden.gather_light(point, map, 21)
			_:
				outing.interact(token, point, map, first, market, 12)
				if outing.stage:
					var resumed := Garden.from_dictionary(garden.to_dictionary())
					_check(resumed.outing.snapshot() == outing.snapshot(), "save halfway through " + outing.id)
					_check(outing.interact(token, point, map, first, market, 12).is_empty(), "stale stage")
					outing.interact(outing.token(), outing.point(map, first, market), map, first, market, 12)
		_check(outing.done, "complete " + outing.id)
		var loaded := Garden.from_dictionary(garden.to_dictionary())
		_check(loaded.outing.snapshot() == outing.snapshot(), "saved " + outing.id)
		_check(loaded.outing.interact(token, point, map, loaded.first_days, loaded.market, 21).is_empty(), "no duplicate after reload")
	_check(market.coins == coins, "no extra coins")
	_check(longest <= 2, "varied landmark groups")
	if seed_value < 4 or "--verbose-spring" in OS.get_cmdline_user_args():
		print("seasons %d %s %d %d %d " % [seed_value, str(built), outing.offers.size(), longest, outing.offers.get("packet", 0)], " ".join(sequence))
