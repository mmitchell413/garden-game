extends Node
## Player preferences, saved on this computer only. Autoloaded as Settings.

signal changed

const PATH := "user://settings.cfg"
const SECTION := "settings"

var gnome_name := GnomeProfile.DEFAULT_NAME
var hat := 0
## Everything else about how the gnome looks, as GnomeProfile keeps it.
var look := {}
var mouse_sensitivity := 1.0
var invert_look := false
var field_of_view := 75.0
var third_person := true
var show_minimap := true
var head_bob := true
var grass_density := 1.0
var last_address := ""
var prefer_visiting := false
## For hosting: whether friends may build, or only tend plants.
var guests_may_build := true
var guests_may_trade := true
var main_volume := 0.8
var effects_volume := 0.8
var nature_volume := 0.7
var music_volume := 0.6
var quiet_in_background := true
var full_screen := false
var light_detail := false
## Share of the usual size of every word on screen.
var text_size := 1.0
## Leaves out what sways and swings, for anyone it makes queasy.
var less_motion := false
## Words over the garden sit on paper instead of straight on the view.
var words_on_paper := false
## One press starts what would otherwise need the button held down.
var tap_to_hold := false
var skip_toggle := false
var stick_speed := 1.0
var show_guide := true
## Action -> physical key, or a mouse button as a negative number. Only what was changed.
var keys := {}


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) != OK:
		return
	if file.has_section_key(SECTION, "coat"):
		# Coats came in six colors, by number, before there were other clothes.
		var dyes := Garment.dyes("top").keys()
		look["top_dye"] = dyes[clampi(int(file.get_value(SECTION, "coat")), 0, 5)]
	for key in _keys():
		var value: Variant = file.get_value(SECTION, key, get(key))
		if typeof(value) == typeof(get(key)):
			set(key, value)


func save() -> void:
	var file := ConfigFile.new()
	for key in _keys():
		file.set_value(SECTION, key, get(key))
	var error := file.save(PATH)
	if error != OK:
		push_warning("Could not save settings: %s" % error_string(error))
	changed.emit()


func profile() -> Dictionary:
	return GnomeProfile.create(gnome_name, hat, look)


## Keeps what changed about how a gnome looks for next time. The hat is kept apart, because a
## host may lend a visitor another one.
func remember_look(changes: Dictionary) -> void:
	look.merge(changes, true)
	look.erase("name")
	look.erase("hat")
	save()


func _keys() -> Array[String]:
	return [
		"gnome_name", "hat", "look", "mouse_sensitivity", "invert_look",
		"field_of_view", "third_person", "show_minimap", "head_bob", "grass_density", "last_address", "prefer_visiting", "guests_may_build",
		"guests_may_trade", "main_volume", "effects_volume", "nature_volume", "music_volume",
		"quiet_in_background", "full_screen", "light_detail", "text_size", "less_motion", "words_on_paper",
		"tap_to_hold", "skip_toggle", "stick_speed", "show_guide", "keys",
	]
