extends Node
## Player preferences, saved on this computer only. Autoloaded as Settings.

signal changed

const PATH := "user://settings.cfg"
const SECTION := "settings"

var gnome_name := GnomeProfile.DEFAULT_NAME
var hat := 0
var coat := 0
var mouse_sensitivity := 1.0
var invert_look := false
var field_of_view := 75.0
var head_bob := true
var grass_density := 1.0
var last_address := ""
## For hosting: whether friends may build, or only tend plants.
var guests_may_build := true
var guests_may_trade := true


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) != OK:
		return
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
	return GnomeProfile.create(gnome_name, hat, coat)


func _keys() -> Array[String]:
	return [
		"gnome_name", "hat", "coat", "mouse_sensitivity", "invert_look",
		"field_of_view", "head_bob", "grass_density", "last_address", "guests_may_build",
		"guests_may_trade",
	]
