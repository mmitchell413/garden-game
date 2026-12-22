class_name Music
extends AudioStreamPlayer
## Plays one tune, then leaves a few minutes of garden sounds before the next.

const FADE_SECONDS := 3.0
const LEAST_GAP := 110.0
const MOST_GAP := 220.0
## The first tune waits a moment, so the garden is heard first.
const FIRST_GAP := 12.0
## Moods that put an end to any other tune.
const ABRUPT: Array[String] = ["title", "night"]
const HUSHED := -40.0

## The tune that suits the moment. It starts at the next chance.
var mood := ""

var _playing := ""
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
	if _playing == "" and new_mood != "title" and not was_title:
		return
	_wait = 0.5 if new_mood == "title" else FIRST_GAP
	if _playing == "" or _playing == new_mood:
		return
	if not (new_mood in ABRUPT or _playing in ABRUPT):
		# A walk past the market does not cut a tune short.
		return
	_playing = ""
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "volume_db", HUSHED, FADE_SECONDS)
	_fade.tween_callback(stop)


func _process(delta: float) -> void:
	if playing or mood == "" or DisplayServer.get_name() == "headless":
		return
	_wait -= delta
	if _wait > 0.0:
		return
	stream = Sounds.find("tune_" + mood)
	if stream == null:
		_wait = LEAST_GAP
		return
	_playing = mood
	volume_db = 0.0
	play()
