extends RefCounted
## One thing in the gallery: how to build it, what it can do and what can be changed about it.

const Exhibit := preload("res://tools/gallery/exhibit.gd")

var group := ""
var title := ""
## A model file, an id or a short remark, shown when it is chosen.
var note := ""
## Returns the finished Node3D, standing at its own origin.
var make: Callable
## Each is [label, func(node)].
var actions: Array[Array] = []
## Each is [label, lowest, highest, value now, func(node, value)].
var sliders: Array[Array] = []
## Each is [label, names, index now, func(node, index)].
var choices: Array[Array] = []
## Called every frame with (node, seconds), for what the game moves from code.
var tick := Callable()
## Room to move in, for what flies or sprays. Counted from the middle.
var reach := 0.0
## Smaller things are shown enlarged to about this size. 0 always keeps the real one.
var least := 0.4

## Set once it stands in the gallery.
var holder: Node3D
var node: Node3D
var box := AABB()


static func of(in_group: String, name: String, about: String, maker: Callable) -> Exhibit:
	var made := Exhibit.new()
	made.group = in_group
	made.title = name
	made.note = about
	made.make = maker
	return made


func can(label: String, action: Callable) -> Exhibit:
	actions.append([label, action])
	return self


func slide(label: String, lowest: float, highest: float, now: float, change: Callable) -> Exhibit:
	sliders.append([label, lowest, highest, now, change])
	return self


func pick(label: String, names: Array, now: int, change: Callable) -> Exhibit:
	choices.append([label, names, now, change])
	return self


func moves(each_frame: Callable, needs := 0.0) -> Exhibit:
	tick = each_frame
	reach = needs
	return self


func sized(smallest: float) -> Exhibit:
	least = smallest
	return self


func matches(text: String) -> bool:
	return text == "" or text in ("%s %s %s" % [title, group, note]).to_lower()
