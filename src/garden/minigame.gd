class_name Minigame
extends RefCounted
## Shared tabletop games and willow rings. Only the host deals the tiles and accepts moves.
## A move number keeps two simultaneous presses from taking both sides of a turn.

const KINDS := ["seed_pairs", "bee_and_snail", "ring_toss"] + PlayProp.KINDS
const SEATED := ["seed_pairs", "bee_and_snail", "wooden_scales", "matchbox_cart"] + SetToys.SEATED
const TARGETS := {"seed_pairs": 8, "bee_and_snail": 9, "ring_toss": 25}
const LINES := [7, 56, 448, 73, 146, 292, 273, 84]
const SEEDS := ["radish", "carrot", "peas", "daisy"]
const ARC := 0.95
const REVEAL := 1.65
const PEG_GAP := 0.584
const PEG_Z := -0.64
const THROW_Z := 0.93
const NO_TARGET := -1

var kind: String
var prop: PlayProp
var serial := 0
var started := 0
var last := -1
## Bits for matched tiles, landed rings or the bees. Snails use a separate mask.
var marks := 0
var snails := 0
var bees_turn := true
var deck := PackedInt32Array()
var first := -1
var second := -1


func _init(which: String) -> void:
	kind = which
	if kind in PlayProp.KINDS:
		prop = PlayProp.new(kind)


static func cell(kind_id: String, i: int) -> Vector3:
	if kind_id == "seed_pairs":
		return Vector3((i % 4 - 1.5) * 0.236, 0.104, (floori(i / 4.0) - 0.5) * 0.247)
	return Vector3((i % 3 - 1) * 0.188, 0.066, (floori(i / 3.0) - 1) * 0.176)


static func in_reach(kind_id: String, feet: Vector3, extra := 0.0) -> bool:
	if kind_id == "ring_toss":
		return absf(feet.x) <= 1.1 + extra and absf(feet.y) < 0.9 + extra and feet.z >= 0.83 - extra and feet.z < 2.8 + extra
	return absf(feet.y) <= 1.56 + extra and Vector2(feet.x, feet.z).length() < 2.45 + extra


static func target(kind_id: String, eyes: Vector3, forward: Vector3, feet: Vector3) -> int:
	if not in_reach(kind_id, feet):
		return NO_TARGET
	if kind_id in PlayProp.KINDS:
		return PlayProp.target(kind_id, eyes, forward)
	if kind_id == "ring_toss":
		if forward.z >= -0.01:
			return NO_TARGET
		var aim := eyes + (eyes.z - PEG_Z) * forward / -forward.z
		if absf(aim.x) > 0.91 or aim.y < -0.3 or aim.y > 1.75:
			return NO_TARGET
		return roundi(aim.x * 8.0 / PEG_GAP) + 12
	if forward.y >= -0.01 or eyes.y <= cell(kind_id, 0).y:
		return NO_TARGET
	var point := eyes + forward * ((cell(kind_id, 0).y - eyes.y) / forward.y)
	if kind_id == "seed_pairs":
		return _index(point, 0.236, 0.247, 4, 2)
	return _index(point, 0.188, 0.176, 3, 3)


static func _index(at: Vector3, w: float, d: float, cols: int, rows: int) -> int:
	var x := floori(at.x / w + cols * 0.5)
	var z := floori(at.z / d + rows * 0.5)
	return x + cols * z if x >= 0 and x < cols and z >= 0 and z < rows else NO_TARGET


static func landing(index: int) -> float:
	return (index - 12) * PEG_GAP / 8.0


static func peg(index: int) -> int:
	for i in 3:
		if absf(landing(index) - (i - 1) * PEG_GAP) < 0.094:
			return i
	return -1


func seconds() -> float:
	return (Time.get_ticks_msec() - started) * 0.001


func busy() -> bool:
	if last < 0:
		return false
	if prop:
		return seconds() < prop.duration(last)
	if kind == "ring_toss":
		return seconds() < ARC + 0.26
	if kind == "seed_pairs" and second >= 0:
		return seconds() < REVEAL
	return seconds() < 0.29


func line() -> int:
	for row: int in LINES:
		if marks & row == row or snails & row == row:
			return row
	return 0


func complete() -> bool:
	if prop:
		return false
	if kind == "ring_toss":
		return marks == 7
	if kind == "seed_pairs":
		return marks == 255
	return line() != 0 or (marks | snails) == 511


func face_up(i: int) -> bool:
	return (marks & (1 << i)) != 0 or ((i == first or i == second) and (second < 0 or busy()))


func can_play(i: int) -> bool:
	if prop:
		return not busy() and prop.accepts(i)
	if busy() or i < 0 or i >= TARGETS[kind]:
		return false
	if complete():
		return true
	match kind:
		"seed_pairs":
			return not face_up(i)
		"bee_and_snail":
			return ((marks | snails) & (1 << i)) == 0
		"ring_toss":
			var hit := peg(i)
			return hit < 0 or not (marks & (1 << hit))
	return true


func play(i: int) -> bool:
	if not can_play(i):
		return false
	started = Time.get_ticks_msec()
	serial += 1
	if complete():
		last = -1
		first = -1
		second = -1
		marks = 0
		snails = 0
		bees_turn = true
		deck.clear()
		return true
	last = i
	if prop:
		prop.advance(i)
		return true
	match kind:
		"ring_toss":
			var hit := peg(i)
			if hit != -1:
				marks |= 1 << hit
		"seed_pairs":
			if deck.is_empty():
				var shuffled := [0, 0, 1, 1, 2, 2, 3, 3]
				shuffled.shuffle()
				deck = PackedInt32Array(shuffled)
			if first == -1 or second != -1:
				first = i
				second = -1
			elif deck[first] == deck[i]:
				marks |= (1 << first) | (1 << i)
				first = -1
			else:
				second = i
		"bee_and_snail":
			if bees_turn:
				marks |= 1 << i
			else:
				snails |= 1 << i
			bees_turn = not bees_turn
	return true


func prompt(i: int) -> String:
	if prop:
		if busy() and kind == "snail_theatre":
			if last == 1:
				return "Curtains closed" if prop.step else "Curtains open"
			return "The snail takes a bow" if last == 0 else "The bee takes flight"
		return "" if busy() else prop.prompt(i)
	if busy():
		if second >= 0:
			return "Two different seeds. Have another go."
		if kind == "ring_toss":
			if seconds() < ARC:
				return "Watch the ring…"
			return "Over the peg!" if peg(last) >= 0 else "Just missed!"
		return ""
	if complete():
		var result := "All four pairs!" if kind == "seed_pairs" else "All three pegs!"
		if kind == "bee_and_snail":
			result = "A draw" if line() == 0 else ("Bees win!" if marks & line() else "Snails win!")
		return result + "\n{interact}   Play again"
	if kind == "ring_toss":
		if not can_play(i):
			return "That peg has a ring. Try another."
		return "{interact}   Toss the ring   ·   Look left or right to aim"
	if kind == "seed_pairs":
		if face_up(i):
			return SEEDS[deck[i]].capitalize() + "   ·   Choose another tile"
		return "{interact}   Turn over a tile" if first < 0 or second >= 0 else "{interact}   Find the matching seed"
	if not can_play(i):
		return "Choose an empty square"
	return "{interact}   Place a bee" if bees_turn else "{interact}   Place a snail"


func snapshot() -> Dictionary:
	return {"kind": kind, "serial": serial, "elapsed": seconds(), "last": last, "marks": marks,
		"snails": snails, "bees_turn": bees_turn, "deck": deck, "first": first, "second": second,
		"step": prop.step if prop else 0}


static func from_host(state: Dictionary) -> Minigame:
	var game := Minigame.new(state.kind)
	game.serial = state.serial
	game.started = Time.get_ticks_msec() - roundi(state.elapsed * 1000)
	game.last = state.last
	game.marks = state.marks
	game.snails = state.snails
	game.bees_turn = state.bees_turn
	game.deck = state.deck
	game.first = state.first
	game.second = state.second
	if game.prop:
		game.prop.step = state.step
	return game
