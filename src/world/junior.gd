class_name Junior
extends Pet
## Junior, the golden retriever: always glad, always sniffing at something, and rarely far away.

## A second stroke within this many seconds turns him onto his back.
const BELLY_WAIT := 9.0
const BELLY_SECONDS := 6.5
const SHAKE_SECONDS := 1.6
const BOW_SECONDS := 2.2
## He pants aloud after running this long, and not again for a while.
const LONG_RUN := 4.0
const PANT_WAIT := 50.0
const SHAKE_WAIT := 80.0

var _dog := JuniorModel.new()
var _glad := 0.0
var _last_stroke := INF
var _pose_before := PetModel.Pose.STAND
var _ran := 0.0
var _pant_wait := 0.0
var _shake_wait := 0.0


func _init() -> void:
	id = "junior"
	model = _dog
	# His back comes up to a gnome's shoulder.
	size = 1.08
	leash = 3.4
	half_length = 0.42
	lie_after = 34.0
	sleep_after = 75.0
	side = 1.0
	too_close = 1.2


func rest() -> void:
	super()
	_glad = 0.0
	_last_stroke = INF


func call_over(who: int) -> void:
	super(who)
	if visible:
		_glad = 4.0


func _answer() -> void:
	Sounds.play_at("woof", global_position + Vector3.UP, -7.0)
	if Session.is_host() and _mode == Mode.REST and _friend_at.is_finite() and _flat(position, _friend_at) < leash:
		_settle(PetModel.Pose.BOW, BOW_SECONDS)


func stroke(who: int) -> void:
	super(who)
	# Trust first, then the belly.
	if Session.is_host() and _mode == Mode.REST and wants_belly_rub():
		_settle(PetModel.Pose.BELLY, BELLY_SECONDS)
	_last_stroke = 0.0


## Every computer keeps count, so everybody reads the same words.
func wants_belly_rub() -> bool:
	return _last_stroke < BELLY_WAIT and model.pose != PetModel.Pose.SLEEP


func _enjoy() -> void:
	_glad = PET_SECONDS + 1.0
	Sounds.play_at("pant", global_position + Vector3.UP * 0.9, -5.0)


func _find_something(gnome: Gnome, map: MapData) -> void:
	var luck := _dice.randf()
	if model.pose == PetModel.Pose.BELLY:
		_settle(PetModel.Pose.SHAKE, SHAKE_SECONDS)
	elif model.pose != PetModel.Pose.SHAKE and _shake_wait <= 0.0 and not _is_indoors(position) and luck < (0.3 if _is_raining() else 0.04):
		_settle(PetModel.Pose.SHAKE, SHAKE_SECONDS)
	elif luck < 0.4 or model.pose == PetModel.Pose.SHAKE:
		_settle(PetModel.Pose.SIT, _dice.randf_range(6.0, 12.0))
	elif luck < 0.52:
		_settle(PetModel.Pose.LIE, _dice.randf_range(8.0, 14.0))
	elif luck < 0.76 and model.pose != PetModel.Pose.SNIFF:
		_settle(PetModel.Pose.SNIFF, _dice.randf_range(3.0, 5.5))
	else:
		_stroll(gnome, map)


## After a good run he sometimes asks for more.
func _arrive(gnome: Gnome, map: MapData) -> void:
	if _speed > 3.0 and _dice.randf() < 0.3:
		_settle(PetModel.Pose.BOW, BOW_SECONDS)
		_turn_to = _towards(gnome)
	else:
		_stroll(gnome, map)


## He comes in out of the rain, and everybody knows what happens next.
func _turn_up(gnome: Gnome, map: MapData) -> void:
	super(gnome, map)
	if _is_indoors(position) and _is_raining():
		_settle(PetModel.Pose.SHAKE, SHAKE_SECONDS)


static func _is_raining() -> bool:
	return Session.today().is_wet() and Session.today().strength_at(Session.clock.hour) > 0.0


func _express(delta: float) -> void:
	_glad = maxf(_glad - delta, 0.0)
	_last_stroke += delta
	_dog.delight = 1.0 if _glad > 0.0 else 0.35 if _speed > 2.0 else 0.0
	_pant_wait = maxf(_pant_wait - delta, 0.0)
	_shake_wait = maxf(_shake_wait - delta, 0.0)
	if _speed > 3.0:
		_ran += delta
	elif _speed < 1.5:
		if _ran > LONG_RUN and _pant_wait <= 0.0:
			_pant_wait = PANT_WAIT
			Sounds.play_at("pant", global_position + Vector3.UP * 0.9, -8.0)
		_ran = 0.0
	if model.pose == _pose_before:
		return
	_pose_before = model.pose
	match model.pose:
		PetModel.Pose.SLEEP:
			Sounds.play_at("sigh", global_position + Vector3.UP * 0.4, -5.0)
		PetModel.Pose.SNIFF:
			Sounds.play_at("sniff", global_position + Vector3.UP * 0.3, -6.0)
		PetModel.Pose.SHAKE:
			_shake_wait = SHAKE_WAIT
			Sounds.play_at("shake", global_position + Vector3.UP * 0.8, -6.0)
