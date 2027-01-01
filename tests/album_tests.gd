extends Node
## Two copies of the game share their album even in different gardens.

const ALBUM := preload("res://src/garden/photo_album.gd")
const SAVE_LOCK := preload("res://src/core/save_lock.gd")

var _checks := 0
var _failures := 0
var _path := "user://album-test-%d-%d.dat" % [OS.get_process_id(), Time.get_ticks_usec()]
var _image := Image.create_empty(72, 48, false, Image.FORMAT_RGB8)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAILED: ", what)


func _ready() -> void:
	_test_lock()
	_test_windows()
	_test_simultaneous()
	_test_unreadable()
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)


func _test_lock() -> void:
	var first := SAVE_LOCK.new()
	var second := SAVE_LOCK.new()
	_check(first.acquire(_path), "the first writer holds the slot")
	_check(not second.acquire(_path) and first.held(), "a busy writer cannot be displaced")
	first.release()
	var marker := (_path + ".writing").path_join("owner-1-0-0")
	_check(DirAccess.make_dir_recursive_absolute(marker) == OK, "simulate an interrupted save")
	_check(second.acquire(_path) and second.held(), "an abandoned marker does not block future edits")
	second.release()
	_check(not DirAccess.dir_exists_absolute(_path + ".writing"), "the marker is released")


func _open() -> ALBUM:
	var album := ALBUM.new()
	album.path = _path
	album.read()
	return album


func _test_windows() -> void:
	var a := _open()
	var b := _open()
	_check(a.keep(_image, 1, "hollow", "Clover") and a.frame(0), "frame a portrait")
	var clover := a.name_at(0)
	_check(b.keep(_image, 2, "prairie", "Zen"), "another window appends to the same album")
	_check(b.pictures.size() == 2 and b.name_at(b.favorite) == clover, "both prints and the frame survive")
	_check(b.frame(0) and not a.frame(-1), "a stale unframe cannot unpin a newer choice")
	var zen := b.name_at(0)
	_check(a.name_at(a.favorite) == zen, "the newer choice is shown")
	var book := PhotoBook.new()
	add_child(book)
	book.use(a, null)
	book.open()
	book._show_photo(1)
	_check(b.keep(_image, 3, "mossy", "Junior"), "the first print moves while it is displayed")
	book._frame()
	_check(a.name_at(a.favorite) == clover and a.name_at(book._page) == clover, "framing follows the open print")
	book._remove()
	_check(b.keep(_image, 4, "lagoon", ""), "another picture arrives while confirming delete")
	book._remove()
	_check(a.index_of(clover) == -1 and a.name_at(book._page) == zen, "delete targets the confirmed file")
	_check(a.favorite == -1 and a.pictures.size() == 3, "only the deleted portrait is unframed")
	_check(not b.frame(b.index_of(clover)), "a deleted photo cannot be framed")
	var c := _open()
	_check(a.remove(a.index_of(zen)) and not c.remove(c.index_of(zen)), "repeated delete cannot remove a neighbor")
	_check(b.keep(_image, 5, "hollow", "Robin"), "a stale album can take a new picture")
	book.open()
	_check(a.pictures.size() == 3 and a.index_of(zen) == -1 and a.index_of(clover) == -1, "reopening sees every edit without reviving deleted prints")
	book.free()


func _test_simultaneous() -> void:
	var a := _open()
	var b := _open()
	var before := a.pictures.size()
	var start := Semaphore.new()
	var other := Thread.new()
	var image: Image = _image.duplicate()
	var error := other.start(func() -> bool:
		start.wait()
		return b.keep(image, 6, "hollow", "Frog"))
	_check(error == OK, "start a second writer")
	if error != OK:
		return
	start.post()
	var saved := a.keep(_image, 7, "prairie", "Bee")
	var also_saved: bool = other.wait_to_finish()
	_check(saved and also_saved, "concurrent saves both succeed")
	var c := _open()
	_check(c.pictures.size() == before + 2 and c.name_at(0) != c.name_at(1), "both files are in the index")
	_check(c.texture(0) != null and c.texture(1) != null, "both photographs can be opened")


func _test_unreadable() -> void:
	var a := _open()
	var index := a.folder().path_join(a.LIST)
	var files := DirAccess.get_files_at(a.folder())
	var file := FileAccess.open(index, FileAccess.WRITE)
	file.store_var({"pictures": "damaged"})
	file.close()
	var bytes := FileAccess.get_file_as_bytes(index)
	_check(not a.keep(_image, 8, "hollow", "") and not a.readable, "a stale writer refuses a damaged index")
	_check(FileAccess.get_file_as_bytes(index) == bytes and DirAccess.get_files_at(a.folder()) == files, "no overwritten album or orphan image")
	for name in files:
		DirAccess.remove_absolute(a.folder().path_join(name))
	_check(DirAccess.remove_absolute(a.folder()) == OK, "the test folder contains no pending writers")
