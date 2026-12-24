extends RefCounted
## Builds the models for local_finds.gd, both for the garden and for the journal. Each stands on
## the ground at its own origin and is no more than a gnome's height.

const TUFT := preload("res://assets/models/scenery/tuft.glb")
const LEAF := Color("6fa04a")
const DARK_LEAF := Color("4c8450")
const GOLD := Color("ffc94f")
const CREAM := Color("fff3d6")
const STONE := Color("b7aa98")
const WATER := Color("5fb7c2")
const SAND := Color("ecd6a4")
const OAK := Color("8a5a38")
const INK := Color("3a2a30")


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	match id:
		"thrift":
			_cushion(root, DARK_LEAF, 0.42)
			for i in 11:
				var foot := _ring(i, 11, 0.3)
				_stem(root, foot, foot * 1.25 + Vector3.UP * (0.42 + 0.05 * (i % 3)), LEAF)
				_puff(root, foot * 1.25 + Vector3.UP * (0.45 + 0.05 * (i % 3)), 0.085, Color("f08bb4") if i % 3 else Color("f7b0cc"))
		"anemone":
			_pool(root)
			for spot: Vector3 in [Vector3(-0.12, 0.1, 0.06), Vector3(0.2, 0.1, -0.16)]:
				Paint.part(root, Paint.tube(0.12, 0.1, 0.12), Color("a8283a"), spot)
				for ring in 2:
					for i in 12:
						var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12.0 + ring * 0.26)
						_limb(root, spot + Vector3.UP * 0.06 + out * 0.05, spot + Vector3.UP * (0.13 + ring * 0.05) + out * (0.19 - ring * 0.07), 0.018, Color("dd4553"))
		"hermit_crab":
			_pool(root)
			var home := Node3D.new()
			root.add_child(home)
			home.position = Vector3(0.0, 0.18, 0.0)
			for i in 6:
				var turn := i * 0.95
				Paint.part(home, Paint.ball(0.17 - 0.024 * i), Color("e8b98c") if i % 2 else Color("f6dcb4"),
					Vector3(0.05 * i, 0.06 + 0.055 * i, 0.035 * sin(turn)), Vector3.ZERO, Vector3(1.0, 0.92, 1.0))
			_crab_legs(home, Color("d9683e"), 0.15)
			_claw(home, Vector3(-0.16, -0.03, 0.13), 0.075, Color("e2774a"))
			_claw(home, Vector3(-0.16, -0.03, -0.1), 0.05, Color("e2774a"))
			_stalk_eyes(home, Vector3(-0.17, 0.05, 0.02))
		"starfish":
			_pool(root)
			var star := Node3D.new()
			root.add_child(star)
			star.position.y = 0.12
			star.rotation.y = 0.4
			Paint.part(star, Paint.ball(0.1), Color("ef8a3c"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.55, 1.0))
			for i in 5:
				var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 5.0)
				for j in 6:
					Paint.part(star, Paint.ball(0.085 - 0.011 * j), Color("ef8a3c"), out * (0.06 + 0.05 * j), Vector3.ZERO, Vector3(1.0, 0.55, 1.0))
					if j % 2:
						Paint.part(star, Paint.ball(0.014), Color("ffd9a0"), out * (0.06 + 0.05 * j) + Vector3.UP * 0.045)
		"limpet":
			_rock(root, 0.42, STONE)
			for spot: Vector3 in [Vector3(0.02, 0.36, 0.08), Vector3(-0.22, 0.27, 0.14), Vector3(0.2, 0.29, -0.06)]:
				var size := 0.17 if spot.x == 0.02 else 0.1
				Paint.part(root, Paint.tube(size, 0.02, size * 0.95, 14), Color("e9c99a"), spot + Vector3.UP * size * 0.3)
				for i in 9:
					var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 9.0)
					_limb(root, spot + out * size + Vector3.UP * -size * 0.15, spot + out * 0.02 + Vector3.UP * size * 0.77, size * 0.055, Color("9d7450"))
		"mermaids_purse":
			_patch(root, SAND, 0.55)
			Paint.part(root, Paint.rounded(Vector3(0.34, 0.12, 0.24), 0.5), Color("4b3440"), Vector3(0, 0.13, 0), Vector3(-8, 25, 0))
			var purse := Node3D.new()
			root.add_child(purse)
			purse.position.y = 0.13
			purse.rotation.y = deg_to_rad(25.0)
			for x: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					_curl(purse, Vector3(x * 0.15, 0.0, z * 0.1), Vector3(x * 0.33, 0.07, z * 0.2), 0.022, Color("4b3440"))
			for i in 4:
				_curl(root, _ring(i, 4, 0.4) + Vector3.UP * 0.03, _ring(i, 4, 0.52) + Vector3(0.05, 0.1, 0.0), 0.02, Color("7a8b3e"))
		"pasqueflower":
			_cushion(root, Color("8aa86a"), 0.22)
			for i in 4:
				var foot := _ring(i, 4, 0.1)
				var top := foot * 2.2 + Vector3.UP * (0.42 + 0.09 * (i % 2))
				_stem(root, foot, top, Color("93a878"), 0.022)
				_bloom(root, top, 6, 0.15, Color("9a78d2"), GOLD, 0.75, foot.normalized())
		"compass_plant":
			_stem(root, Vector3.ZERO, Vector3(0.03, 1.05, 0.0), LEAF, 0.026)
			for i in 4:
				var at := Vector3(0.0, 0.52 + i * 0.17, 0.0)
				_stem(root, at, at + Vector3(0.14 if i % 2 else -0.14, 0.1, 0.0), LEAF)
				_bloom(root, at + Vector3(0.15 if i % 2 else -0.15, 0.12, 0.0), 12, 0.12, Color("ffd23e"), Color("c98a2b"), 0.1, Vector3.BACK)
			# The big cut leaves all stand edge on, in one line.
			for side: float in [-1.0, 1.0]:
				_limb(root, Vector3.ZERO, Vector3(0.0, 0.5, side * 0.34), 0.016, DARK_LEAF)
				for j in 5:
					Paint.part(root, Paint.ball(0.12 - 0.012 * j), LEAF, Vector3(0.0, 0.16 + 0.09 * j, side * (0.13 + 0.06 * j)),
						Vector3(side * 35.0, 0, 0), Vector3(0.12, 0.42, 1.25))
		"bee_nest":
			Paint.part(root, Paint.ball(0.5), Color("8d6a45"), Vector3(0, -0.12, 0), Vector3.ZERO, Vector3(1.0, 0.72, 0.9))
			for i in 9:
				GardenKit.part(root, TUFT, GardenKit.Finish.BOTANICAL, Color("9fc45e"), _ring(i, 9, 0.48), Vector3(0, i * 71, 0), Vector3.ONE * 0.5)
			Paint.part(root, Paint.ball(0.13), INK, Vector3(0, 0.13, 0.4), Vector3(28, 0, 0), Vector3(1.0, 1.0, 0.35))
			for spot: Vector3 in [Vector3(0.16, 0.36, 0.5), Vector3(-0.2, 0.5, 0.34)]:
				var bee := preload("res://src/world/visitors.gd").flier(root, true)
				bee.position = spot
				bee.rotation.y = 0.9 + spot.x * 4.0
				bee.scale = Vector3.ONE * 1.25
		"goldenrod_gall":
			for i in 5:
				var foot := _ring(i, 5, 0.09)
				var top := foot * 2.4 + Vector3.UP * (0.72 + 0.08 * (i % 3))
				_stem(root, foot, top, Color("a28a4c"), 0.016)
				for j in 5:
					_puff(root, top + Vector3(0.05 * sin(j * 2.1), -0.05 * j, 0.05 * cos(j * 2.1)), 0.045, Color("e8c777") if i % 2 else Color("d9ad54"))
				if i in [0, 3]:
					Paint.part(root, Paint.ball(0.085), Color("b98d54"), foot.lerp(top, 0.52), Vector3.ZERO, Vector3(1.0, 1.15, 1.0))
		"bluestem":
			for i in 34:
				var foot := _ring(i, 34, 0.05 + 0.1 * fposmod(i * 0.37, 1.0))
				var lean := foot * (1.6 + fposmod(i * 0.61, 1.0) * 1.5)
				_limb(root, foot, lean + Vector3.UP * (0.62 + 0.3 * fposmod(i * 0.43, 1.0)), 0.011, Color("c5673b") if i % 3 else Color("e09a5a"))
				if i % 4 == 0:
					_puff(root, lean + Vector3.UP * (0.66 + 0.3 * fposmod(i * 0.43, 1.0)), 0.03, CREAM)
		"vole_run":
			_patch(root, Color("a78a5c"), 0.3, Vector3(0.7, 1.0, 2.1))
			for i in 16:
				var side := -1.0 if i % 2 else 1.0
				var z := (i / 2 - 3.5) * 0.17
				GardenKit.part(root, TUFT, GardenKit.Finish.BOTANICAL, Color("c9b765"), Vector3(side * 0.24, 0, z),
					Vector3(0, i * 47, side * 24), Vector3.ONE * (0.62 + 0.07 * (i % 3)))
			_vole(root, Vector3(0.02, 0.1, 0.22))
		"wood_anemone":
			_cushion(root, DARK_LEAF, 0.4)
			for i in 7:
				var foot := _ring(i, 7, 0.27 * (0.5 + 0.5 * (i % 2)))
				var top := foot * 1.2 + Vector3.UP * (0.32 + 0.05 * (i % 3))
				_stem(root, foot, top, LEAF)
				_bloom(root, top, 7, 0.115, Color("ffffff") if i % 3 else Color("fbe6ee"), GOLD, 0.25, foot.normalized())
		"elf_cup":
			_branch(root)
			for i in 6:
				var at := Vector3((i - 2.5) * 0.16, 0.16 + 0.02 * (i % 2), 0.05 * (1 if i % 2 else -1))
				var size := 0.075 + 0.02 * (i % 3)
				Paint.part(root, Paint.tube(size * 0.35, size, size * 1.1, 16), Color("f4b9a2"), at + Vector3.UP * size * 0.5)
				Paint.part(root, Paint.ball(size * 0.94), Color("e02f35"), at + Vector3.UP * size * 1.02, Vector3.ZERO, Vector3(1.0, 0.16, 1.0))
		"chanterelle":
			_moss(root, 0.39)
			for i in 4:
				var foot := _ring(i, 4, 0.18)
				var size := 0.2 - 0.03 * (i % 3)
				var shape := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.22, 0.02), Vector2(0.26, 0.6), Vector2(0.55, 1.25),
					Vector2(1.0, 1.7), Vector2(0.92, 1.8), Vector2(0.4, 1.55), Vector2(0.0, 1.35)])
				for j in shape.size():
					shape[j] *= size
				Paint.part(root, Paint.lathe(shape), Color("f7ae31") if i % 2 else Color("ffc04a"), foot, Vector3(6 * sin(i), 0, 8 * cos(i)))
				for j in 12:
					var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * j / 12.0) * size
					_limb(root, foot + out * 0.3 + Vector3.UP * size * 0.65, foot + out * 0.9 + Vector3.UP * size * 1.6, size * 0.035, Color("d98a1f"))
		"fly_agaric":
			for i in 2:
				var at := Vector3(-0.1, 0, 0) if i == 0 else Vector3(0.28, 0, 0.12)
				var size := 1.0 if i == 0 else 0.55
				Paint.part(root, Paint.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.02), Vector2(0.115, 0.08), Vector2(0.06, 0.16), Vector2(0.05, 0.5), Vector2(0.0, 0.5)])),
					CREAM, at, Vector3.ZERO, Vector3.ONE * size)
				Paint.part(root, Paint.tube(0.11, 0.06, 0.05), CREAM, at + Vector3.UP * 0.35 * size, Vector3.ZERO, Vector3.ONE * size)
				Paint.part(root, Paint.ball(0.29), Color("dc2f2c"), at + Vector3.UP * 0.5 * size, Vector3.ZERO, Vector3(1.0, 0.55, 1.0) * size)
				for j in 13:
					var out := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4)
					var tilt := 0.25 + 1.0 * j / 13.0
					var spot := Vector3(out.x * sin(tilt), cos(tilt) * 0.55, out.z * sin(tilt)) * 0.29
					Paint.part(root, Paint.ball(0.03), Color.WHITE, at + (Vector3.UP * 0.5 + spot) * size, Vector3.ZERO, Vector3(1.0, 0.6, 1.0) * size)
		"turkey_tail":
			Paint.part(root, Paint.tube(0.29, 0.26, 1.35), OAK, Vector3(0, 0.22, 0), Vector3(0, 0, 90))
			for side: float in [-1.0, 1.0]:
				Paint.part(root, Paint.tube(0.21, 0.21, 0.02), Color("d9b27c"), Vector3(side * 0.67, 0.22, 0), Vector3(0, 0, 90))
			_moss(root, 0.2, Vector3(-0.35, 0.42, -0.08))
			for i in 7:
				var at := Vector3((i - 3) * 0.17, 0.2 + 0.12 * (i % 2), 0.29)
				for j in 4:
					Paint.part(root, Paint.tube(0.15 - 0.032 * j, 0.15 - 0.032 * j, 0.02 + 0.006 * j, 18),
						[CREAM, Color("b86f3f"), Color("5a7f95"), Color("7a4636")][j], at - Vector3(0, 0, 0.012 * j), Vector3(12, 0, 0))
		"red_eft":
			_moss(root, 0.48)
			var body: Array[Vector3] = [Vector3(-0.27, 0, 0.02), Vector3(-0.14, 0, 0.0), Vector3(0.0, 0, 0.03), Vector3(0.13, 0, 0.0), Vector3(0.24, 0, -0.07), Vector3(0.33, 0, -0.17), Vector3(0.38, 0, -0.28)]
			for i in body.size() - 1:
				_limb(root, body[i] + Vector3.UP * 0.16, body[i + 1] + Vector3.UP * 0.16, 0.055 - 0.007 * i, Color("f06a2a"))
			Paint.part(root, Paint.ball(0.075), Color("f06a2a"), Vector3(-0.32, 0.18, 0.03), Vector3.ZERO, Vector3(1.25, 0.75, 1.0))
			for side: float in [-1.0, 1.0]:
				Paint.part(root, Paint.ball(0.016), INK, Vector3(-0.36, 0.215, 0.03 + side * 0.045))
				for x: float in [-0.17, 0.1]:
					_limb(root, Vector3(x, 0.15, side * 0.03), Vector3(x - 0.05, 0.1, side * 0.15), 0.018, Color("e25d22"))
				for j in 4:
					Paint.part(root, Paint.ball(0.014), Color("c22f25"), Vector3(-0.18 + 0.09 * j, 0.205, side * 0.022))
		"owl_pellet":
			_patch(root, Color("8d7149"), 0.42)
			Paint.part(root, Paint.rounded(Vector3(0.42, 0.22, 0.24), 0.75), Color("85807c"), Vector3(0, 0.12, 0), Vector3(0, 20, 0))
			for i in 5:
				_limb(root, Vector3(-0.14 + 0.07 * i, 0.2, 0.1 - 0.04 * i), Vector3(-0.07 + 0.08 * i, 0.27 - 0.02 * (i % 2), 0.13 - 0.05 * i), 0.012, CREAM)
			Paint.part(root, Paint.ball(0.055), CREAM, Vector3(-0.22, 0.14, 0.1), Vector3.ZERO, Vector3(1.4, 0.8, 0.9))
			for side: float in [-1.0, 1.0]:
				Paint.part(root, Paint.ball(0.014), INK, Vector3(-0.25, 0.165, 0.1 + side * 0.035))
			for i in 3:
				_feather(root, _ring(i, 3, 0.4) + Vector3.UP * 0.05, 0.3, Color("a47c52"), Vector3(80, i * 120, 0))
		"gentian":
			_cushion(root, LEAF, 0.3)
			for i in 5:
				var foot := _ring(i, 5, 0.17)
				var top := foot * 1.15 + Vector3.UP * (0.28 + 0.04 * (i % 2))
				Paint.part(root, Paint.tube(0.022, 0.04, 0.2, 10), Color("3f63b5"), top - Vector3.UP * 0.1)
				_bloom(root, top, 5, 0.125, Color("2456dd"), Color.WHITE, 0.1, foot.normalized())
		"edelweiss":
			_rock(root, 0.24, Color("a6a29c"), Vector3(-0.2, 0, -0.18))
			for i in 4:
				var foot := _ring(i, 4, 0.13)
				var top := foot * 1.3 + Vector3.UP * (0.34 + 0.07 * (i % 2))
				_stem(root, foot, top, Color("a9b795"), 0.02)
				_bloom(root, top, 8, 0.16, Color("f7f5ec"), Color("e8d27a"), 0.05, foot.normalized(), 0.3)
				for j in 5:
					_puff(root, top + _ring(j, 5, 0.035) + Vector3.UP * 0.03, 0.024, Color("ecd87e"))
		"moss_campion":
			Paint.part(root, Paint.ball(0.45), DARK_LEAF, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(1.0, 0.6, 0.9))
			for i in 34:
				var tilt := 0.12 + 1.15 * sqrt(i / 34.0)
				var out := Vector3(sin(tilt) * cos(i * 2.4), cos(tilt) * 0.6, sin(tilt) * sin(i * 2.4) * 0.9) * 0.45
				_bloom(root, out - Vector3.UP * 0.015, 5, 0.05, Color("f06fa8") if i % 3 else Color("f8a4c8"), CREAM, 0.05, Vector3(out.x, 0, out.z).normalized() * tilt * 0.8)
		"haypile":
			_rock(root, 0.36, Color("a6a29c"), Vector3(-0.3, 0, -0.22))
			_rock(root, 0.28, Color("b5b0a8"), Vector3(0.34, 0, -0.2))
			for i in 46:
				var foot := _ring(i, 46, 0.3 * sqrt(fposmod(i * 0.37, 1.0)))
				var lean := Vector3(cos(i * 1.9), 0, sin(i * 1.9)) * 0.2
				var height := 0.06 + 0.26 * (1.0 - foot.length() / 0.32)
				_limb(root, foot + Vector3.UP * height - lean, foot + Vector3.UP * (height + 0.05) + lean, 0.012, [Color("d8c06a"), Color("a8b45a"), Color("c9a24e")][i % 3])
			for i in 5:
				_bloom(root, _ring(i, 5, 0.15) + Vector3.UP * 0.33, 6, 0.06, [Color("f08bb4"), Color("9a78d2"), Color("ffd23e")][i % 3], GOLD, 0.2, _ring(i, 5, 1.0))
			_pika(root, Vector3(0.05, 0.0, 0.42))
		"ptarmigan":
			_patch(root, Color("8c9a62"), 0.4)
			_feather(root, Vector3(0.0, 0.2, 0.0), 0.8, Color("ffffff"), Vector3(38, 24, 0))
			_feather(root, Vector3(0.2, 0.08, 0.16), 0.28, Color("f1f3f5"), Vector3(74, -60, 0))
		"flicker_feather":
			_patch(root, Color("a9a35c"), 0.4)
			_feather(root, Vector3(0.0, 0.2, 0.0), 0.72, Color("5b4a44"), Vector3(38, -24, 0))
			_limb(root, Vector3(0.17, -0.02, -0.26), Vector3(-0.15, 0.5, 0.27), 0.016, GOLD)
		"sea_lily":
			_rock(root, 0.3, Color("cdbf9f"))
			for stem: Array in [[Vector3(-0.2, 0.2, 0.17), Vector3(0.18, 0.23, 0.16), 9], [Vector3(-0.1, 0.24, -0.02), Vector3(0.12, 0.24, 0.0), 6]]:
				for i in stem[2]:
					Paint.part(root, Paint.tube(0.07, 0.07, 0.042, 14), Color("8f7b62").lightened(0.12 * (i % 2)),
						stem[0].lerp(stem[1], i / float(stem[2] - 1)), Vector3(0, -8, 88))
			for at: Vector3 in [Vector3(0.42, 0.03, 0.26), Vector3(-0.36, 0.03, 0.34)]:
				Paint.part(root, Paint.tube(0.08, 0.08, 0.05, 14), Color("9c876b"), at)
		"antler":
			_moss(root, 0.36)
			var beam := [Vector3(-0.42, 0.14, 0.12), Vector3(-0.2, 0.24, -0.02), Vector3(0.06, 0.36, -0.06), Vector3(0.3, 0.54, 0.0), Vector3(0.42, 0.76, 0.1)]
			for i in 4:
				_limb(root, beam[i], beam[i + 1], 0.045 - 0.006 * i, Color("a07a55"))
			Paint.part(root, Paint.ball(0.075), Color("8a6545"), beam[0], Vector3.ZERO, Vector3(0.7, 1.0, 1.0))
			for i in 4:
				_limb(root, beam[i], beam[i] + Vector3(-0.12, 0.3, 0.14), 0.03, Color("b8936a"))
				_limb(root, beam[i] + Vector3(-0.12, 0.3, 0.14), beam[i] + Vector3(-0.09, 0.44, 0.17), 0.019, CREAM)
		"yellow_brain":
			_branch(root)
			for i in 14:
				var at := Vector3(0.03, 0.18, 0.03) + _ring(i, 14, 0.17 * sqrt(fposmod(i * 0.41, 1.0)))
				Paint.part(root, Paint.ball(0.085), [Color("ffc02e"), Color("ffd257"), Color("f5a81f")][i % 3], at + Vector3.UP * 0.03 * (i % 3), Vector3(0, i * 47, 20), Vector3(1.2, 0.75, 0.5))
		"crystal":
			_rock(root, 0.22, STONE.darkened(0.08))
			for spike: Array in [[Vector3(0.0, 0.2, 0.0), 0.62, Vector3(4, 0, -6)], [Vector3(-0.15, 0.17, 0.06), 0.42, Vector3(10, 20, 24)],
					[Vector3(0.17, 0.16, 0.05), 0.46, Vector3(12, 10, -26)], [Vector3(0.04, 0.16, 0.18), 0.3, Vector3(34, 0, -8)]]:
				var point := Node3D.new()
				root.add_child(point)
				point.position = spike[0]
				point.rotation_degrees = spike[2]
				var tall: float = spike[1]
				Paint.part(point, Paint.tube(0.075, 0.075, tall * 0.75, 6), Color("d9eef5"), Vector3.UP * tall * 0.37)
				Paint.part(point, Paint.tube(0.075, 0.0, tall * 0.25, 6), Color("f4fcff"), Vector3.UP * tall * 0.87)
		"ammonite":
			Paint.part(root, Paint.rounded(Vector3(0.95, 0.8, 0.4), 0.5), Color("a7a39c"), Vector3(0.0, 0.3, 0.0), Vector3(-28, 0, 0))
			var shell := Node3D.new()
			root.add_child(shell)
			shell.position = Vector3(0.0, 0.36, 0.19)
			shell.rotation_degrees.x = -28.0
			for i in 34:
				var turn := i * 0.42
				var out := 0.03 + 0.0062 * i
				Paint.part(shell, Paint.ball(0.022 + 0.0014 * i), Color("a87f56") if i % 2 else Color("bd9468"), Vector3(cos(turn), sin(turn), 0.0) * out)
		"hare_tracks":
			_patch(root, Color("eef4f8"), 0.6, Vector3(0.8, 1.0, 1.35))
			for step in 2:
				var z := 0.36 - step * 0.62
				for side: float in [-1.0, 1.0]:
					Paint.part(root, Paint.ball(0.09), Color("a9bfd2"), Vector3(side * 0.14, 0.055, z - 0.16), Vector3.ZERO, Vector3(0.75, 0.2, 1.7))
				Paint.part(root, Paint.ball(0.055), Color("a9bfd2"), Vector3(0.03, 0.055, z + 0.05), Vector3.ZERO, Vector3(1.0, 0.25, 1.25))
				Paint.part(root, Paint.ball(0.055), Color("a9bfd2"), Vector3(-0.02, 0.055, z + 0.19), Vector3.ZERO, Vector3(1.0, 0.25, 1.25))
		"map_lichen":
			_rock(root, 0.5, Color("8f8b87"))
			for i in 9:
				var tilt := 0.12 + 0.95 * i / 9.0
				var out := Vector3(sin(tilt) * cos(i * 2.4), cos(tilt) * 0.72, sin(tilt) * sin(i * 2.4)) * 0.53
				var size := 0.14 - 0.008 * i
				var flat := Vector3(1.0, 0.22, 1.0)
				var turn := Vector3(rad_to_deg(tilt) * sin(i * 2.4), 0, -rad_to_deg(tilt) * cos(i * 2.4))
				Paint.part(root, Paint.ball(size * 1.12), INK, out * 0.99, turn, flat)
				Paint.part(root, Paint.ball(size), Color("c8d437"), out * 1.005, turn, flat)
				Paint.part(root, Paint.ball(size * 0.3), INK, out * 1.04, turn, flat)
		"pink_snow":
			_patch(root, Color("fbf4f6"), 0.62, Vector3(1.0, 1.6, 0.8))
			for i in 7:
				Paint.part(root, Paint.ball(0.17 - 0.012 * i), Color("f49aa9") if i % 2 else Color("f7b9c2"), _ring(i, 7, 0.3 * (0.4 + 0.6 * (i % 2))) + Vector3.UP * 0.12,
					Vector3.ZERO, Vector3(1.25, 0.16, 0.85))
			_rock(root, 0.2, Color("a6a29c"), Vector3(0.48, 0, 0.24))
		"vanilla_flower":
			_branch(root, true)
			for i in 6:
				var at := Vector3(0.1 * sin(i * 1.3), 0.18 + 0.15 * i, 0.1 * cos(i * 1.3))
				_limb(root, at, Vector3(0.1 * sin((i + 1) * 1.3), 0.33 + 0.15 * i, 0.1 * cos((i + 1) * 1.3)), 0.022, LEAF)
				Paint.part(root, Paint.ball(0.12), DARK_LEAF if i % 2 else LEAF, at + Vector3(0.14 if i % 2 else -0.14, 0.02, 0.03), Vector3(0, 0, 20 if i % 2 else -20), Vector3(1.2, 0.14, 0.5))
			_bloom(root, Vector3(0.02, 0.66, 0.2), 5, 0.17, Color("eef0b0"), Color("f7c948"), 0.5, Vector3.BACK * 1.2, 0.32)
			Paint.part(root, Paint.tube(0.035, 0.07, 0.13, 14), Color("fbe98a"), Vector3(0.02, 0.665, 0.27), Vector3(80, 0, 0))
			for i in 2:
				_limb(root, Vector3(0.1 + 0.05 * i, 0.44, 0.1), Vector3(0.13 + 0.06 * i, 0.2, 0.14), 0.014, Color("8fae4e"))
		"coconut":
			_patch(root, SAND, 0.5)
			Paint.part(root, Paint.ball(0.23), Color("9a6a40"), Vector3(0, 0.17, 0), Vector3(0, 0, 14), Vector3(1.2, 0.95, 1.0))
			for i in 3:
				_limb(root, Vector3(0.16, 0.27, 0), Vector3(0.24 + 0.1 * i, 0.72 - 0.07 * i, 0.1 * (i - 1)), 0.02, LEAF)
				Paint.part(root, Paint.ball(0.2), LEAF if i % 2 else Color("8fc05a"), Vector3(0.25 + 0.12 * i, 0.68 - 0.08 * i, 0.13 * (i - 1)), Vector3((i - 1) * 24, 0, 66 - 26 * i), Vector3(1.25, 0.12, 0.42))
		"mangrove":
			_patch(root, Color("8a7a5e"), 0.45)
			_patch(root, WATER, 0.36)
			for i in 3:
				var at := _ring(i, 3, 0.2)
				var size := 1.0 - 0.2 * i
				Paint.part(root, Paint.tube(0.035 * size, 0.022 * size, 0.55 * size, 10), Color("7f9c46"), at + Vector3.UP * 0.27 * size, Vector3(4 * i, 0, 6 - 5 * i))
				for side: float in [-1.0, 1.0]:
					Paint.part(root, Paint.ball(0.14 * size), Color("5da04f"), at + Vector3(side * 0.11 * size, 0.62 * size, 0), Vector3(0, i * 40, side * 34), Vector3(1.0, 0.16, 0.5))
		"fiddler_crab":
			_patch(root, SAND, 0.5)
			Paint.part(root, Paint.ball(0.09), INK, Vector3(0.32, 0.035, -0.16), Vector3.ZERO, Vector3(1.0, 0.3, 1.0))
			for i in 7:
				Paint.part(root, Paint.ball(0.035), Color("dcc08a"), Vector3(0.32, 0.05, -0.16) + _ring(i, 7, 0.17))
			var crab := Node3D.new()
			root.add_child(crab)
			crab.position = Vector3(-0.05, 0.16, 0.06)
			Paint.part(crab, Paint.rounded(Vector3(0.32, 0.16, 0.2), 0.7), Color("4f7fc4"))
			for side: float in [-1.0, 1.0]:
				for i in 3:
					var knee := Vector3(side * 0.24, 0.05, -0.07 + 0.07 * i)
					_limb(crab, Vector3(side * 0.13, 0.0, -0.05 + 0.05 * i), knee, 0.016, Color("e08b4a"))
					_limb(crab, knee, Vector3(side * 0.31, -0.13, -0.1 + 0.1 * i), 0.012, Color("e08b4a"))
			_stalk_eyes(crab, Vector3(0.0, 0.1, 0.09), Vector3.RIGHT)
			_limb(crab, Vector3(0.13, 0.03, 0.1), Vector3(0.27, 0.16, 0.13), 0.03, Color("f29a3f"))
			_claw(crab, Vector3(0.24, 0.3, 0.13), 0.13, Color("ffb04c"))
			_claw(crab, Vector3(-0.15, 0.02, 0.15), 0.04, Color("f29a3f"))
		"turtle_trail":
			_patch(root, SAND, 0.62, Vector3(0.8, 1.0, 1.45))
			for i in 6:
				var z := 0.68 - 0.26 * i
				Paint.part(root, Paint.ball(0.12), Color("cfae74"), Vector3(0, 0.05, z), Vector3.ZERO, Vector3(1.0, 0.18, 1.3))
				for side: float in [-1.0, 1.0]:
					Paint.part(root, Paint.ball(0.12), Color("cfae74"), Vector3(side * 0.3, 0.05, z), Vector3(0, side * 38, 0), Vector3(1.4, 0.2, 0.42))
			for i in 3:
				Paint.part(root, Paint.ball(0.06), Color("fffaf0"), Vector3(-0.07 + 0.09 * i, 0.09, -0.78 + 0.05 * (i % 2)))
		"heliconia":
			for i in 3:
				var turn := i * 125.0
				var out := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(turn))
				_limb(root, Vector3.ZERO, out * 0.12 + Vector3.UP * 0.5, 0.022, LEAF)
				Paint.part(root, Paint.ball(0.32), DARK_LEAF if i % 2 else LEAF, out * 0.3 + Vector3.UP * 0.7, Vector3(0, -turn, 58), Vector3(1.2, 0.08, 0.38))
			_limb(root, Vector3.ZERO, Vector3(0, 0.62, 0.12), 0.024, LEAF)
			_limb(root, Vector3(0, 0.62, 0.12), Vector3(0, 0.98, 0.16), 0.022, Color("d92f38"))
			for i in 5:
				var side := -1.0 if i % 2 else 1.0
				var at := Vector3(side * 0.09, 0.62 + 0.075 * i, 0.14 + 0.01 * i)
				Paint.part(root, Paint.tube(0.05, 0.0, 0.24 - 0.02 * i, 12), Color("e63a40"), at + Vector3(side * 0.06, 0.03, 0), Vector3(0, 0, -side * 62), Vector3(1.0, 1.0, 0.7))
				Paint.part(root, Paint.ball(0.024), Color("ffd23e"), at + Vector3(side * 0.03, 0.06, 0.02))
		"jellyfish":
			_pool(root)
			for spot: Vector3 in [Vector3(-0.08, 0.11, 0.05), Vector3(0.24, 0.1, -0.16)]:
				var size := 1.0 if spot.x < 0.0 else 0.6
				Paint.part(root, Paint.ball(0.2 * size), Color("b99a72"), spot, Vector3.ZERO, Vector3(1.0, 0.3, 1.0))
				for i in 16:
					var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * (0.05 + 0.11 * fposmod(i * 0.37, 1.0)) * size
					_puff(root, spot + out + Vector3.UP * (0.08 + 0.03 * (i % 3)) * size, 0.042 * size, [Color("8fb7a0"), Color("c7d8a8"), Color("7fa9c4")][i % 3])
	return root


static func _ring(i: int, count: int, radius: float) -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, TAU * i / count + 0.35) * radius


## A straight rod between two points.
static func _limb(root: Node3D, from: Vector3, to: Vector3, thick: float, color: Color) -> void:
	var rod := Paint.part(root, Paint.tube(thick, thick * 0.8, from.distance_to(to) + thick, 8), color, (from + to) / 2.0)
	var up := from.direction_to(to)
	if absf(up.y) < 0.999:
		rod.basis = Basis(Vector3.UP.cross(up).normalized(), Vector3.UP.angle_to(up))


static func _stem(root: Node3D, from: Vector3, to: Vector3, color: Color, thick := 0.015) -> void:
	_limb(root, from, to, thick, color)


## Rises towards its tip, like a tendril.
static func _curl(root: Node3D, from: Vector3, to: Vector3, thick: float, color: Color) -> void:
	var middle := Vector3(lerpf(from.x, to.x, 0.7), from.y, lerpf(from.z, to.z, 0.7))
	_limb(root, from, middle, thick, color)
	_limb(root, middle, to, thick * 0.75, color)


static func _puff(root: Node3D, at: Vector3, size: float, color: Color) -> void:
	Paint.part(root, Paint.ball(size), color, at)


## An open flower. "cup" folds the petals up and "lean" tips the whole flower that way.
static func _bloom(root: Node3D, at: Vector3, petals: int, size: float, color: Color, heart: Color, cup: float, lean: Vector3, width := 0.42) -> void:
	var flower := Node3D.new()
	root.add_child(flower)
	flower.position = at
	if lean.length() > 0.01:
		flower.basis = Basis(Vector3.UP.cross(lean).normalized(), 0.45 * lean.length())
	for i in petals:
		var spin := Node3D.new()
		flower.add_child(spin)
		spin.rotation = Vector3(0.0, TAU * i / petals, cup)
		Paint.part(spin, Paint.ball(size * 0.5), color.lightened(0.08 * (i % 2)), Vector3(size * 0.55, 0, 0), Vector3.ZERO, Vector3(1.0, 0.16, width * 2.0))
	Paint.part(flower, Paint.ball(size * 0.24), heart, Vector3.UP * size * 0.08, Vector3.ZERO, Vector3(1.0, 0.7, 1.0))


## A low mound of small leaves.
static func _cushion(root: Node3D, color: Color, radius: float) -> void:
	for i in 15:
		var at := _ring(i, 15, radius * sqrt(fposmod(i * 0.41, 1.0)))
		Paint.part(root, Paint.ball(radius * 0.36), color.lightened(0.05 * (i % 3)), at + Vector3.UP * 0.02, Vector3(0, i * 53, 0), Vector3(1.0, 0.55, 0.7))


static func _moss(root: Node3D, radius: float, at := Vector3.ZERO) -> void:
	for i in 13:
		Paint.part(root, Paint.ball(radius * 0.42), [Color("8a9a3a"), Color("a3b04a"), Color("76893a")][i % 3],
			at + _ring(i, 13, radius * sqrt(fposmod(i * 0.41, 1.0))), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))


static func _patch(root: Node3D, color: Color, radius: float, stretch := Vector3.ONE) -> void:
	Paint.part(root, Paint.ball(radius), color, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.1, 1.0) * stretch)


static func _rock(root: Node3D, radius: float, color: Color, at := Vector3.ZERO) -> void:
	Paint.part(root, Paint.rounded(Vector3(2.1, 1.5, 1.9) * radius, 0.72), color, at, Vector3(0, at.x * 130.0 + 20.0, 0))


## Clear water in a ring of stones.
static func _pool(root: Node3D) -> void:
	_patch(root, SAND, 0.5)
	_patch(root, WATER, 0.45, Vector3(1.0, 1.35, 1.0))
	for i in 11:
		var size := 0.13 + 0.035 * (i % 3)
		Paint.part(root, Paint.rounded(Vector3(size * 1.9, size * 1.3, size * 1.5), 0.7), STONE.darkened(0.07 * (i % 3)), _ring(i, 11, 0.49) + Vector3.UP * 0.03, Vector3(0, i * 37, 0))
	for i in 3:
		_curl(root, _ring(i, 3, 0.4) + Vector3.UP * 0.05, _ring(i, 3, 0.5) + Vector3(0.05, 0.26, 0.03), 0.02, Color("7a8b3e"))


static func _branch(root: Node3D, upright := false) -> void:
	if upright:
		_limb(root, Vector3.ZERO, Vector3(0, 1.0, 0), 0.055, OAK)
		return
	_limb(root, Vector3(-0.55, 0.08, 0), Vector3(0.55, 0.11, 0.03), 0.085, OAK)
	_limb(root, Vector3(0.2, 0.1, 0), Vector3(0.42, 0.2, -0.3), 0.045, OAK)
	_moss(root, 0.2, Vector3(-0.3, 0.0, 0.16))


static func _feather(root: Node3D, at: Vector3, length: float, color: Color, turn: Vector3) -> void:
	var plume := Node3D.new()
	root.add_child(plume)
	plume.position = at
	plume.rotation_degrees = turn
	Paint.part(plume, Paint.tube(length * 0.02, length * 0.01, length * 1.15, 8), Color("e6dcc8"))
	for side: float in [-1.0, 1.0]:
		Paint.part(plume, Paint.ball(length * 0.5), color.darkened(0.05 if side > 0.0 else 0.0), Vector3(side * length * 0.075, length * 0.08, 0), Vector3(0, 0, -side * 5), Vector3(0.32, 0.92, 0.09))


static func _claw(root: Node3D, at: Vector3, size: float, color: Color) -> void:
	Paint.part(root, Paint.ball(size), color, at, Vector3.ZERO, Vector3(0.95, 1.1, 0.6))
	for side: float in [-1.0, 1.0]:
		Paint.part(root, Paint.tube(size * 0.4, size * 0.06, size * 1.5, 10), color.lightened(0.12), at + Vector3(side * size * 0.45, size * 1.35, 0), Vector3(0, 0, side * 14))


static func _crab_legs(root: Node3D, color: Color, reach: float) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 2:
			_limb(root, Vector3(-0.1 + 0.05 * i, -0.04, side * 0.06), Vector3(-0.17 + 0.13 * i, -0.11, side * (0.06 + reach)), 0.016, color)


static func _stalk_eyes(root: Node3D, at: Vector3, across := Vector3.BACK) -> void:
	for side: float in [-1.0, 1.0]:
		var top := at + across * side * 0.045 + Vector3.UP * 0.1
		_limb(root, at + across * side * 0.03, top, 0.01, Color("f0c08a"))
		Paint.part(root, Paint.ball(0.022), INK, top)


static func _vole(root: Node3D, at: Vector3) -> void:
	var fur := Color("a5774c")
	Paint.part(root, Paint.ball(0.13), fur, at, Vector3.ZERO, Vector3(0.85, 0.85, 1.25))
	Paint.part(root, Paint.ball(0.085), fur.lightened(0.06), at + Vector3(0, 0.02, 0.15))
	Paint.part(root, Paint.ball(0.016), Color("e09a94"), at + Vector3(0, 0.02, 0.235))
	for side: float in [-1.0, 1.0]:
		Paint.part(root, Paint.ball(0.032), fur.darkened(0.12), at + Vector3(side * 0.06, 0.09, 0.12))
		Paint.part(root, Paint.ball(0.014), INK, at + Vector3(side * 0.045, 0.05, 0.21))


static func _pika(root: Node3D, at: Vector3) -> void:
	var fur := Color("b08d68")
	Paint.part(root, Paint.ball(0.15), fur, at + Vector3(0, 0.13, 0), Vector3.ZERO, Vector3(1.0, 0.95, 1.15))
	Paint.part(root, Paint.ball(0.105), fur.lightened(0.08), at + Vector3(0, 0.21, 0.13))
	Paint.part(root, Paint.ball(0.017), INK, at + Vector3(0, 0.21, 0.235))
	for side: float in [-1.0, 1.0]:
		Paint.part(root, Paint.ball(0.055), fur.darkened(0.1), at + Vector3(side * 0.085, 0.31, 0.1), Vector3.ZERO, Vector3(1.0, 1.0, 0.45))
		Paint.part(root, Paint.ball(0.017), INK, at + Vector3(side * 0.055, 0.24, 0.215))
	_limb(root, at + Vector3(-0.12, 0.17, 0.24), at + Vector3(0.12, 0.19, 0.24), 0.009, LEAF)
	_bloom(root, at + Vector3(0.16, 0.2, 0.24), 5, 0.05, Color("ffd23e"), OAK, 0.2, Vector3.RIGHT)
