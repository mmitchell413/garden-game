class_name SetToys
extends RefCounted
## What can be played with in the decoration sets, and the small doors of the fairy garden. PlayProp
## hands these kinds over to here. The host decides every step, and what should last longer than a
## visit is kept with the piece itself, as "step".

const DOORS: Array[String] = ["toadstool_house", "acorn_house", "teapot_house", "birch_tower", "root_door", "skirting_door"]
const TOPIARIES: Array[String] = ["topiary_snail", "topiary_hare", "topiary_teapot", "topiary_spiral"]
const KINDS := ["plant_marker", "chalkboard", "hanging_sign", "hand_pump", "log_drum", "gourd_rattles", "reed_pipes", "fiddle_stand", "music_box", "pump_organ", "boat_bowl", "overflow_barrel",
	"ribbon_pole", "sprinkler_flower", "painting_easel", "potters_wheel", "finds_case", "clay_oven", "cookie_crock", "wishing_branch",
	"felt_moth", "toadstool_house", "acorn_house", "teapot_house", "birch_tower", "root_door", "skirting_door"]
## Played from the seat, and only from there.
const SEATED := ["pump_organ", "potters_wheel"]
## These stay as they were left, also after the garden has been closed.
const KEEPS: Array[String] = ["chalkboard", "hanging_sign", "hand_pump", "boat_bowl", "ribbon_pole", "sprinkler_flower", "painting_easel", "potters_wheel", "finds_case", "clay_oven", "wishing_branch"]
## They remember the night they were put down, because they change with time.
const GROWS: Array[String] = ["fairy_ring", "model_cottage", "topiary_snail", "topiary_hare", "topiary_teapot", "topiary_spiral", "box_hedge"]
## What changes about a piece without it having to be drawn again.
const VOLATILE: Array[String] = ["step", "left", "gift", "wished", "since", "told", "shows"]

## Where each can be used: one box for every choice, in the space of the piece.
const TARGETS: Dictionary[String, Array] = {
	"log_drum": [AABB(Vector3(-0.36, 0.36, -0.12), Vector3(0.24, 0.2, 0.085)), AABB(Vector3(-0.12, 0.36, -0.12), Vector3(0.36, 0.2, 0.085)),
		AABB(Vector3(-0.36, 0.36, -0.035), Vector3(0.45, 0.2, 0.07)), AABB(Vector3(0.09, 0.36, -0.035), Vector3(0.27, 0.2, 0.07)),
		AABB(Vector3(-0.36, 0.36, 0.035), Vector3(0.33, 0.2, 0.17)), AABB(Vector3(-0.03, 0.36, 0.035), Vector3(0.39, 0.2, 0.17))],
	"gourd_rattles": [AABB(Vector3(-0.24, 0.62, -0.16), Vector3(0.25, 0.56, 0.32)), AABB(Vector3(0.01, 0.7, -0.16), Vector3(0.24, 0.5, 0.32)),
		AABB(Vector3(0.25, 0.58, -0.16), Vector3(0.26, 0.56, 0.32))],
	"reed_pipes": [AABB(Vector3(-0.4, 0.4, -0.1), Vector3(0.155, 0.85, 0.2)), AABB(Vector3(-0.245, 0.4, -0.1), Vector3(0.098, 0.85, 0.2)),
		AABB(Vector3(-0.147, 0.4, -0.1), Vector3(0.098, 0.85, 0.2)), AABB(Vector3(-0.049, 0.4, -0.1), Vector3(0.098, 0.85, 0.2)),
		AABB(Vector3(0.049, 0.4, -0.1), Vector3(0.098, 0.85, 0.2)), AABB(Vector3(0.147, 0.4, -0.1), Vector3(0.098, 0.85, 0.2)),
		AABB(Vector3(0.245, 0.4, -0.1), Vector3(0.155, 0.85, 0.2))],
	"fiddle_stand": [AABB(Vector3(-0.22, 0.1, -0.22), Vector3(0.46, 0.96, 0.4))],
	"music_box": [AABB(Vector3(-0.18, 0, -0.18), Vector3(0.36, 0.36, 0.32))],
	"pump_organ": [AABB(Vector3(-0.62, 0.3, -0.54), Vector3(1.24, 1.05, 0.62))],
	"boat_bowl": [AABB(Vector3(-0.27, 0, -0.27), Vector3(0.54, 0.3, 0.54))],
	"overflow_barrel": [AABB(Vector3(-0.33, 0, -0.33), Vector3(0.66, 1.1, 0.82))],
	"ribbon_pole": [AABB(Vector3(-0.3, 0, -0.3), Vector3(0.6, 2.4, 0.6))],
	"sprinkler_flower": [AABB(Vector3(-0.32, 0, -0.35), Vector3(0.64, 1.36, 0.72))],
	"plant_marker": [AABB(Vector3(-0.17, 0.1, -0.06), Vector3(0.34, 0.5, 0.12))],
	"chalkboard": [AABB(Vector3(-0.3, 0.1, -0.24), Vector3(0.6, 1.0, 0.44))],
	"hanging_sign": [AABB(Vector3(-0.14, 0.86, -0.08), Vector3(0.54, 0.6, 0.16))],
	"painting_easel": [AABB(Vector3(-0.43, 0.3, -0.2), Vector3(0.86, 1.2, 0.3))],
	"potters_wheel": [AABB(Vector3(-0.36, 0.3, -0.5), Vector3(0.72, 0.7, 0.7))],
	"finds_case": [AABB(Vector3(-0.57, 0.1, -0.18), Vector3(1.14, 1.25, 0.38))],
	"clay_oven": [AABB(Vector3(-0.5, 0.1, -0.4), Vector3(1.0, 1.0, 0.9))],
	"hand_pump": [AABB(Vector3(-0.98, 0, -0.3), Vector3(1.84, 1.4, 0.6))],
	"cookie_crock": [AABB(Vector3(-0.17, 0, -0.17), Vector3(0.34, 0.42, 0.34))],
	"wishing_branch": [AABB(Vector3(-0.34, 0, -0.34), Vector3(0.68, 1.32, 0.68))],
	"felt_moth": [AABB(Vector3(-0.2, 0.55, 0.15), Vector3(0.4, 0.75, 0.5)), AABB(Vector3(-0.16, 0, -0.24), Vector3(0.32, 1.3, 0.3))],
	"toadstool_house": [AABB(Vector3(-0.42, 0, -0.42), Vector3(0.84, 1.0, 0.86))],
	"acorn_house": [AABB(Vector3(-0.34, 0, -0.34), Vector3(0.68, 0.96, 0.8))],
	"teapot_house": [AABB(Vector3(-0.5, 0, -0.38), Vector3(0.96, 0.75, 0.9))],
	"birch_tower": [AABB(Vector3(-0.36, 0, -0.38), Vector3(0.74, 1.5, 0.8))],
	"root_door": [AABB(Vector3(-0.38, 0, -0.17), Vector3(0.76, 1.0, 0.4))],
	"skirting_door": [AABB(Vector3(-0.14, 0, -0.05), Vector3(0.28, 0.36, 0.12))],
}

## Seconds that each cue takes. The rest take SHORT.
const SHORT := 0.3
const LONGER: Dictionary[String, float] = {"chalkboard": 0.5, "hanging_sign": 0.5, "hand_pump": 2.7, "overflow_barrel": 14.0, "ribbon_pole": 5.0, "sprinkler_flower": 0.6, "potters_wheel": 3.4,
	"painting_easel": 0.6, "finds_case": 0.5, "clay_oven": 0.8, "cookie_crock": 1.7, "wishing_branch": 1.0, "boat_bowl": 0.9,
	"felt_moth": 0.4, "toadstool_house": 1.2, "acorn_house": 1.2, "teapot_house": 1.2, "birch_tower": 1.2, "root_door": 1.2, "skirting_door": 1.2}
const MOST_BOATS := 3
const MOST_WISHES := 12
## A pond is near when its edge is this close to the bowl.
const POND_REACH := 5.0
const POTS := 3
const SIGN_PICTURES := 8
## The weather, and six drawings.
const CHALKINGS := 7
## Pumping this often fills the trough. After that it runs over.
const TROUGH_FULL := 3

## Half steps from the note of the sample, for each thing that can be struck or blown.
const DRUM: Array[int] = [7, 0, -2, 5, 3, 10]
const PIPES: Array[int] = [-5, -3, 0, 2, 4, 7, 9]
const BARS: Array[int] = [12, 9, 7, 4, 2, 0, -3, -5]
## Tunes, as pairs of half steps and beats, one after another. A step of REST is silent.
const REST := -99
const TUNES: Dictionary[String, Array] = {
	"fiddle_stand": [
		[0.2, [0, 1, 4, 1, 7, 1, 4, 1, 7, 1, 12, 1, 9, 2, 7, 1, 4, 1, 5, 1, 4, 1, 2, 2, 4, 1, 2, 1, 0, 1, 4, 1, 7, 1, 4, 1, 9, 1, 7, 1, 4, 1, 2, 1, 0, 3]],
		[0.34, [-5, 1, 0, 2, 2, 1, 3, 2, 5, 1, 7, 2, 8, 1, 7, 3, 5, 2, 3, 1, 2, 2, 3, 1, 0, 4]],
		[0.24, [7, 1, 7, 1, 9, 1, 7, 1, 4, 2, 0, 2, 5, 1, 5, 1, 7, 1, 5, 1, 2, 2, -5, 2, 0, 1, 2, 1, 4, 1, 5, 1, 7, 1, 4, 1, 2, 1, 4, 1, 0, 3]],
	],
	"music_box": [
		[0.36, [0, 1, 0, 1, 7, 1, 7, 1, 9, 1, 9, 1, 7, 2, 5, 1, 5, 1, 4, 1, 4, 1, 2, 1, 2, 1, 0, 3]],
		[0.3, [4, 2, 7, 1, 12, 2, 11, 1, 9, 2, 5, 1, 7, 3, 4, 2, 5, 1, 7, 2, 4, 1, 2, 2, 7, 1, 0, 4]],
	],
	"pump_organ": [
		[0.4, [4, 1, 4, 1, 5, 1, 7, 1, 7, 1, 5, 1, 4, 1, 2, 1, 0, 1, 0, 1, 2, 1, 4, 1, 4, 1.5, 2, 0.5, 2, 2]],
		[0.4, [0, 1, 0, 1, 0, 1, 2, 1, 4, 2, 2, 2, 0, 1, 4, 1, 2, 1, 2, 1, 0, 3]],
		[0.46, [7, 2, 4, 1, 5, 2, 2, 1, 4, 2, 0, 1, 2, 3, -1, 2, 2, 1, 0, 4]],
	],
}


static func step_of(id: int, piece: Dictionary) -> int:
	if Session.games.has(id) and Session.games[id].prop:
		return Session.games[id].prop.step
	return kept_step(piece)


static func kept_step(piece: Dictionary) -> int:
	return maxi(piece["step"], 0) if piece.get("step") is int else 0


## What a piece remembers goes along when it is packed up, and comes back with it.
static func pack(garden: Garden, piece: Dictionary) -> void:
	if piece["kind"] in GROWS or piece["kind"] == "wishing_branch" or piece.has("paint") or piece.get("shows", "") != "" or (piece["kind"] in ["chalkboard", "hanging_sign"] and kept_step(piece)):
		var kept: Array = garden.market.packed.get(piece["kind"], [])
		kept.append({"age": maxi(garden.market.nights - int(piece.get("since", garden.market.nights)), 0), "step": kept_step(piece)})
		if piece.has("paint"):
			kept[-1]["paint"] = piece["paint"]
		if piece.get("shows", "") != "":
			kept[-1]["shows"] = piece["shows"]
		garden.market.packed[piece["kind"]] = kept


static func unpack(garden: Garden, piece: Dictionary) -> void:
	var before := {"age": 0, "step": 0}
	if garden.market.packed.has(piece["kind"]):
		before = garden.market.packed[piece["kind"]].pop_back()
		if garden.market.packed[piece["kind"]].is_empty():
			garden.market.packed.erase(piece["kind"])
	if piece["kind"] in GROWS:
		piece["since"] = garden.market.nights - before["age"]
	if before.has("paint") and not piece.has("paint"):
		piece["paint"] = before["paint"]
	if before.has("shows"):
		piece["shows"] = before["shows"]
	if before["step"]:
		piece["step"] = before["step"]


## Nights since it was put down.
static func age_of(piece: Dictionary) -> int:
	return maxi(Session.garden.market.nights - int(piece["since"]), 0) if piece.get("since") is int else 0


## How far away what is looked at is, with the choice in Y, or X below 0 when nothing is.
static func aimed(kind: String, eyes: Vector3, forward: Vector3) -> Vector2:
	var best := Vector2(-1.0, -1.0)
	var boxes: Array = TARGETS[kind]
	for i in boxes.size():
		var hit: Variant = (boxes[i] as AABB).intersects_ray(eyes, forward)
		if hit != null and (best.x < 0.0 or eyes.distance_to(hit) < best.x):
			best = Vector2(eyes.distance_to(hit), i)
	return best


static func target(kind: String, eyes: Vector3, forward: Vector3) -> int:
	return int(aimed(kind, eyes, forward).y)


static func duration(kind: String, step: int) -> float:
	return tune_seconds(kind, step) if TUNES.has(kind) else LONGER.get(kind, SHORT)


static func tune_seconds(kind: String, step: int) -> float:
	var tune: Array = TUNES[kind][posmod(step - 1, TUNES[kind].size())]
	var beats := 0.0
	for i in range(1, tune[1].size(), 2):
		beats += tune[1][i]
	return beats * tune[0] + 0.3


static func accepts(kind: String, cue: int) -> bool:
	return cue >= 0 and cue < TARGETS[kind].size()


static func advance(kind: String, step: int, cue: int) -> int:
	match kind:
		"log_drum", "gourd_rattles", "reed_pipes", "felt_moth":
			return cue
		"fiddle_stand", "music_box", "pump_organ":
			return step % TUNES[kind].size() + 1
		"hand_pump":
			return mini(step + 1, TROUGH_FULL + 1)
		"boat_bowl":
			return (step + 1) % (MOST_BOATS + 1)
		"wishing_branch":
			return (step + 1) % (MOST_WISHES + 1)
		"ribbon_pole", "sprinkler_flower", "clay_oven":
			return 1 - mini(step, 1)
		"potters_wheel":
			return (step + 1) % POTS
		"painting_easel", "finds_case":
			return step + 1
		"chalkboard":
			return (step + 1) % CHALKINGS
		"hanging_sign":
			return (step + 1) % SIGN_PICTURES
	return 0


## Why it can't be used right now, or "". Shown in place of the prompt.
static func why_not(garden: Garden, id: int) -> String:
	var piece := garden.layout.pieces[id]
	match piece["kind"]:
		"hand_pump":
			if WaterDecor.is_frozen():
				return "Frozen solid. It will run again when the snow melts."
		"boat_bowl":
			if water_near(garden, piece).is_empty():
				return "Move the bowl closer to a pond to sail these"
		"plant_marker":
			if piece.get("shows", "") == "" and SignDecor.next_plant(garden, piece) == "":
				return "Plant something, and its picture can go on here" if garden.plants.is_empty() else "Grow something else too, and you can choose what this shows"
		"wishing_branch":
			if piece.get("wished", -1) == garden.market.nights and kept_step(piece) <= MOST_WISHES:
				return "Today's wish is tied on. Come back tomorrow for another."
		"finds_case":
			if garden.market.finds.is_empty():
				return "Wild finds from your journal go in here"
			if garden.market.finds.size() <= SHOWN_FINDS:
				return "All your wild finds are here. The next one goes in by itself."
	return ""


const SHOWN_FINDS := 12


## The words for looking at it. "can_paint" is whether this player has photos of their own.
static func prompt(garden: Garden, id: int, step: int, cue: int, can_paint := true) -> String:
	var piece := garden.layout.pieces[id]
	var kind: String = piece["kind"]
	var no := why_not(garden, id)
	if no != "":
		return no.strip_edges()
	var use := "{interact}   "
	if kind in DOORS:
		if piece.get("gift", false):
			return use + "Open the tiny parcel"
		var flower := FairyCorner.flower_to_leave(garden)
		return use + ("Leave a flower on the doorstep" if flower != "" else "Knock on the tiny door")
	match kind:
		"log_drum":
			return use + "Tap this tongue"
		"gourd_rattles":
			return use + "Push the gourd"
		"reed_pipes":
			return use + "Blow across the pipe"
		"fiddle_stand":
			return use + "Play the fiddle"
		"music_box":
			return use + "Turn the crank"
		"pump_organ":
			return use + "Play the organ"
		"boat_bowl":
			return use + ("Gather the boats" if step >= MOST_BOATS else "Set a boat afloat" if step == 0 else "Set another boat afloat")
		"hand_pump":
			return use + "Work the pump"
		"overflow_barrel":
			return use + "Open the tap"
		"ribbon_pole":
			return use + ("Unwind the ribbons" if step else "Set the ribbons dancing")
		"sprinkler_flower":
			return use + ("Turn the water off" if step else "Turn the water on")
		"plant_marker":
			var next := SignDecor.next_plant(garden, piece)
			return use + ("Show whatever grows beside it" if next == "" else "Show %s" % Species.find(next).title)
		"chalkboard":
			return use + ("Wipe it, and chalk up the weather" if step == CHALKINGS - 1 else "Chalk up something else")
		"hanging_sign":
			return use + "Turn to another picture"
		"painting_easel":
			return use + "Paint another photo" if can_paint else "Take a photo, and it can be painted here"
		"potters_wheel":
			return use + ["Shape a bowl", "Draw it up into a vase", "Start with a new lump"][clampi(step, 0, 2)]
		"finds_case":
			return use + "Look at more finds"
		"clay_oven":
			return use + ("Let the fire die down" if step else "Light the oven")
		"cookie_crock":
			return use + "Have a cookie"
		"wishing_branch":
			return use + ("Let the wishes fly, and begin again" if step >= MOST_WISHES else "Tie on a wish")
		"felt_moth":
			return use + "Flick the moth"
	return ""


## What the host changes in the garden once a cue has been accepted.
static func follow_up(garden: Garden, id: int, step: int) -> Dictionary:
	var piece := garden.layout.pieces[id]
	var patch := {}
	if piece["kind"] in DOORS:
		patch = FairyCorner.call_at(garden, id)
	elif piece["kind"] == "plant_marker":
		piece["shows"] = SignDecor.next_plant(garden, piece)
	elif piece["kind"] in KEEPS:
		piece["step"] = step
		if piece["kind"] == "wishing_branch":
			piece["wished"] = garden.market.nights
			if step == MOST_WISHES:
				patch["say"] = "The branch is full of wishes. Tomorrow you can let them fly."
			elif step == 0:
				# One of twelve is a good share.
				patch["say"] = "Off they go. One has come true already: %s" % FairyCorner.unwrap(garden)
				patch["market"] = garden.market.to_dictionary()
	else:
		return {}
	patch["pieces"] = {id: piece.duplicate()}
	return patch


## The closest water that paper boats can sail on: its middle, and with W how far they drift.
## Empty when there is none.
static func water_near(garden: Garden, piece: Dictionary) -> PackedVector4Array:
	var at := DecorSpots.flat(piece["stand"])
	var map := Place.here.map()
	var best := PackedVector4Array()
	var nearest := POND_REACH
	for id in garden.layout.pieces:
		if garden.layout.kind_of(id).is_pond:
			var foot := DecorSpots.foot_of_area(garden.layout.area_of(id))
			if foot.distance_to(at) < nearest:
				nearest = foot.distance_to(at)
				best = PackedVector4Array([Vector4(foot.middle.x, 0.31, foot.middle.y, minf(foot.half.x, foot.half.y) - 0.22)])
	if map.pond_radius > 0.0 and map.pond_distance(at) < nearest:
		var spot := map.pond + map.pond.direction_to(at) * maxf(map.pond_radius - 1.5, 0.0)
		best = PackedVector4Array([Vector4(spot.x, MapData.WATER_LEVEL, spot.y, 0.75)])
	return best
