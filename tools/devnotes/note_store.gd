extends RefCounted
## The files of a developer note. Each note is <id>.json in .devnotes/, which git and Godot both
## skip, with its pictures and a copy of the garden beside it.


static func default_root() -> String:
	return ProjectSettings.globalize_path("res://").path_join(".devnotes")


## The time now, made different from every note already there.
static func new_id(root: String) -> String:
	var base := Time.get_datetime_string_from_system(false, true).replace(" ", "_").replace(":", "-")
	var id := base
	var n := 2
	while FileAccess.file_exists(root.path_join(id + ".json")):
		id = "%s_%d" % [base, n]
		n += 1
	return id


## Writes to a spare file first, so nobody reads half of it.
static func write_text(path: String, text: String) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var spare := path + ".part"
	var file := FileAccess.open(spare, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	return DirAccess.rename_absolute(spare, path) == OK


## Returns where the note was saved, or nothing if it could not be.
static func save_note(root: String, note: Dictionary) -> String:
	var path := root.path_join(str(note["id"]) + ".json")
	return path if write_text(path, JSON.stringify(note, "\t")) else ""


static func save_image(root: String, file: String, image: Image) -> String:
	if image == null:
		return ""
	DirAccess.make_dir_recursive_absolute(root)
	return file if image.save_png(root.path_join(file)) == OK else ""
