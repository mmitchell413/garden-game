class_name Zen
extends Pet
## Zen, the tuxedo cat: unhurried, tidy, and asleep before anybody else.


func _init() -> void:
	id = "zen"
	model = ZenModel.new()
	# His shoulder comes up to a gnome's, as a small cat's would.
	size = 0.84


func _answer() -> void:
	Sounds.play_at("meow", global_position + Vector3.UP, -8.0)


func _enjoy() -> void:
	Sounds.play_at("purr", global_position + Vector3.UP * 0.8, -5.0)


func _find_something(gnome: Gnome, map: MapData) -> void:
	var luck := _dice.randf()
	if luck < 0.3 or model.pose == PetModel.Pose.STAND:
		_settle(PetModel.Pose.SIT, _dice.randf_range(6.0, 12.0))
	elif luck < 0.55:
		_settle(PetModel.Pose.GROOM, _dice.randf_range(4.0, 7.0))
	elif luck < 0.7:
		_settle(PetModel.Pose.LIE, _dice.randf_range(8.0, 14.0))
	else:
		_stroll(gnome, map)
