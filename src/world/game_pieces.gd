class_name GamePieces
extends RefCounted
## Only the player looking at the board sees the aim. The counters, cards and rings
## follow the same host turns for everybody, including visitors arriving mid-throw.

var _id: int
var _idle: Minigame
var _parts: Array[MeshInstance3D] = []
var _faces: Array[Mesh] = []
var _cursor: MeshInstance3D
var _last_turn := -1
var _last_aim := -1
var _moving := false


func _init(parent: MovingDecor, id: int, kind: String) -> void:
	_id = id
	_idle = Minigame.new(kind)
	match kind:
		"seed_pairs":
			for seed in Minigame.SEEDS:
				_faces.append(GardenKit.mesh(load(MovingDecor.PART % ("seed_" + seed))))
			for i in 8:
				_parts.append(parent._add("seed_radish", Minigame.cell(kind, i)))
				_parts[i].rotation_order = EULER_ORDER_XYZ
			if not id:
				_idle.deck = PackedInt32Array([0, 2, 2, 1, 3, 0, 1, 3])
				_idle.marks = 0b00110110
		"bee_and_snail":
			for counter in ["counter_bee", "counter_snail"]:
				_faces.append(GardenKit.mesh(load(MovingDecor.PART % counter)))
			for i in 9:
				_parts.append(parent._add("counter_bee", Minigame.cell(kind, i)))
			_cursor = Paint.part(parent, Paint.tube(0.074, 0.07, 0.006), Color("f9d580"))
			if not id:
				_idle.marks = 0b001010001
				_idle.snails = 0b010000100
		"ring_toss":
			for i in 3:
				_parts.append(parent._add("toss_ring", Vector3((i - 1) * Minigame.PEG_GAP, 0.154, Minigame.PEG_Z)))
			_parts.append(parent._add("toss_ring", Vector3.ZERO))
			if not id:
				_idle.marks = 5


func update(delta: float) -> void:
	var game: Minigame = Session.games.get(_id, _idle)
	var aim := Session.aiming.y if _id and Session.aiming.x == _id else Minigame.NO_TARGET
	if not _moving and game.serial == _last_turn and aim == _last_aim:
		return
	_last_aim = aim
	_last_turn = game.serial
	_moving = game.busy()
	match game.kind:
		"seed_pairs":
			for i in 8:
				var tile := _parts[i]
				if not game.deck.is_empty():
					tile.mesh = _faces[game.deck[i]]
				var goal := PI if game.face_up(i) else 0.0
				var angle := goal
				if delta and not Settings.less_motion:
					angle = move_toward(tile.rotation.x, goal, delta * 13.0)
					if angle != goal:
						_moving = true
				tile.rotation.x = angle
				tile.position.y = Minigame.cell(game.kind, i).y + sin(angle) * 0.108 + (0.042 if aim == i else 0.0)
		"bee_and_snail":
			var line := game.line()
			for i in 9:
				var token := _parts[i]
				token.visible = ((game.marks | game.snails) & (1 << i)) != 0
				if token.visible:
					token.mesh = _faces[1 if game.snails & (1 << i) else 0]
					token.scale = Vector3.ONE * (1.15 if line & (1 << i) else 1.0)
			_cursor.visible = aim >= 0 and not game.complete() and game.can_play(aim)
			if _cursor.visible:
				_cursor.position = Minigame.cell(game.kind, aim)
		"ring_toss":
			_rings(game, aim)


func _rings(game: Minigame, aim: int) -> void:
	var flying := game.last >= 0 and game.seconds() < Minigame.ARC and not Settings.less_motion
	var hit := Minigame.peg(game.last)
	for i in 3:
		_parts[i].visible = game.marks & (1 << i) and not (flying and hit == i)
	var ring := _parts[3]
	ring.visible = flying or not game.complete()
	if flying:
		var t := clampf(game.seconds() / Minigame.ARC, 0.0, 1.0)
		var end := _parts[hit].position if hit >= 0 else Vector3(Minigame.landing(game.last), 0.15, Minigame.PEG_Z)
		# Slow the forward motion near the end so the hoop drops over the cap.
		var start := Vector3(Minigame.landing(game.last) * 0.4, 0.08, Minigame.THROW_Z)
		ring.position = start.lerp(end, t * (2.0 - t)) + Vector3.UP * 5.8 * t * (1.0 - t)
		ring.rotation.y = TAU * t
	else:
		ring.rotation.y = 0.0
		ring.position = Vector3(Minigame.landing(aim) * 0.4 if aim >= 0 else 0.0, 0.08, Minigame.THROW_Z)
