class_name Music
extends AudioStreamPlayer
## Plays one tune, then leaves a few minutes of garden sounds before the next.
##
## A mood is "title", "night", "market" or the id of a garden. Its tune is assets/sounds/tune_<mood>,
## or several with _1, _2 and so on after the name, which take turns.

const FADE_SECONDS := 3.0
const LEAST_GAP := 110.0
const MOST_GAP := 220.0
## The first tune waits a moment, so the garden is heard first.
const FIRST_GAP := 12.0
## Moods that put an end to any other tune.
const ABRUPT: Array[String] = ["title", "night"]
## Moods that are not a garden of their own.
const ANYWHERE: Array[String] = ["title", "night", "market"]
const HUSHED := -40.0

## The tune that suits the moment. It starts at the next chance.
var mood := ""

var _playing := ""
## The garden whose tunes were wanted last.
var _garden := ""
## The version of each tune that played last.
var _turns: Dictionary[String, int] = {}
var _wait := 1.0
var _fade: Tween


func _ready() -> void:
	bus = "Music"
	finished.connect(func() -> void:
		_playing = ""
		_wait = randf_range(LEAST_GAP, MOST_GAP))


## Moves to another mood. A tune that no longer fits fades away.
func suit(new_mood: String) -> void:
	if new_mood == mood:
		return
	var was_title := mood == "title"
	mood = new_mood
	var is_new_garden := new_mood not in ANYWHERE and new_mood != _garden
	if is_new_garden:
		_garden = new_mood
	if _playing == "" and new_mood != "title" and not was_title:
		# Another garden soon greets its visitors with a tune of its own.
		if is_new_garden:
			_wait = minf(_wait, FIRST_GAP)
		return
	_wait = 0.5 if new_mood == "title" else FIRST_GAP
	if _playing == "" or _playing == new_mood:
		return
	if not cuts_short(_playing, new_mood):
		return
	_playing = ""
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "volume_db", HUSHED, FADE_SECONDS)
	_fade.tween_callback(stop)


## Whether a tune has to stop for a new mood. A walk past the market does not end one, but a trip
## to another garden does.
static func cuts_short(tune: String, new_mood: String) -> bool:
	if tune in ABRUPT or new_mood in ABRUPT:
		return true
	return tune != "market" and new_mood != "market" and tune != new_mood


## The tune for a mood. Where there are several, each has its turn before the first comes back.
func next_tune(for_mood: String) -> AudioStream:
	var tune := "tune_" + for_mood
	var count := Sounds.versions(tune)
	if count == 0:
		return Sounds.find(tune)
	# Start anywhere, so an evening does not always open with the same one.
	var last: int = _turns.get(for_mood, randi_range(1, count))
	var turn := last % count + 1
	_turns[for_mood] = turn
	return Sounds.find("%s_%d" % [tune, turn])


func _process(delta: float) -> void:
	if playing or mood == "" or DisplayServer.get_name() == "headless":
		return
	_wait -= delta
	if _wait > 0.0:
		return
	stream = next_tune(mood)
	if stream == null:
		_wait = LEAST_GAP
		return
	_playing = mood
	volume_db = 0.0
	play()
