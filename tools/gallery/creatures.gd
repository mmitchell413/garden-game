extends RefCounted
## Gnomes, their tools, and everything that flies, hops or swims.

const Exhibit := preload("res://tools/gallery/exhibit.gd")
const FLIGHT := preload("res://src/world/butterfly_flight.gd")
const VISITORS := preload("res://src/world/visitors.gd")
const CLOVER := preload("res://src/world/clover.gd")
const GUIDE := preload("res://src/garden/field_guide.gd")
const HIVE := preload("res://src/world/hive_view.gd")
const ROD := preload("res://src/world/fishing_rod.gd")
## A bearded, a braided and a bunned gnome take turns showing things off.
const HEADS: Array[Dictionary] = [
	{"gender": "man", "hair": "short", "beard": true}, {"gender": "woman", "hair": "braids", "beard": false},
	{"gender": "nonbinary", "hair": "bun", "beard": false},
]
const SUMMER := {"top": "t_shirt", "top_dye": "brick", "bottom": "shorts", "bottom_dye": "blue", "shoes": "sandals", "shoes_dye": "tan"}
## Seconds between one demonstration of a movement and the next.
const AGAIN := 2.2


static func gnomes() -> Array[Exhibit]:
	var all: Array[Exhibit] = []
	for hat in Garment.hats.size():
		all.append(_gnome("Players", Garment.hats[hat]["name"], {"hat": hat, "top_dye": Garment.dyes("top").keys()[hat % Garment.dyes("top").size()]}.merged(HEADS[hat % 3])))
	for neighbor in Neighbor.all():
		var look := neighbor.look.duplicate()
		all.append(_gnome("Neighbors", "%s, %s" % [neighbor.title, neighbor.role], look, -1, 0.0, "", "data/neighbors.json"))
	for piece in Garment.all():
		all.append(_gnome("Clothes", piece.title, {piece.slot: piece.id}.merged(HEADS[all.size() % 3]), -1, 0.0, "", "data/clothes.json"))
	all.append(_gnome("Clothes", "Summer clothes", SUMMER.merged(HEADS[1]), -1, 0.0, "", "data/clothes.json"))
	for dye: String in Garment.dyes("top"):
		all.append(_gnome("Dyes", Garment.dyes("top")[dye][0], {"top": "t_shirt", "top_dye": dye}.merged(HEADS[all.size() % 3]), -1, 0.0, "", "data/clothes.json"))
	var plain := {"hat": 0}
	all.append(_gnome("Movements", "Standing", plain))
	all.append(_gnome("Movements", "Walking", plain, -1, Gnome.WALK_SPEED))
	all.append(_gnome("Movements", "Skipping", plain, -1, Gnome.SKIP_SPEED))
	all.append(_gnome("Movements", "Waving", plain, -1, 0.0, "wave"))
	all.append(_gnome("Movements", "Waving with a tool", plain, Garden.Tool.SHOVEL, 0.0, "wave"))
	all.append(_gnome("Movements", "Brushing flowers", plain, Garden.Tool.TROWEL, 0.0, "brush"))
	for tool in Garden.TOOL_NAMES.size():
		all.append(_gnome("Using each tool", Species.capitalized(Garden.TOOL_NAMES[tool]), {"hat": tool % 4}.merged(SUMMER if tool % 2 else {}), tool, 0.0, "use"))
	for tool in Garden.TOOL_NAMES.size():
		all.append(_gnome("Walking with each tool", Species.capitalized(Garden.TOOL_NAMES[tool]), {"hat": tool % 4}, tool, Gnome.WALK_SPEED))
	return all


static func _gnome(group: String, title: String, look: Dictionary, tool := -1, speed := 0.0, repeats := "",
		note := "src/player/gnome_model.gd") -> Exhibit:
	var profile := look.merged({"hat": 0, "gender": "man", "hair": "short", "hair_dye": GnomeProfile.USUAL_HAIR_DYE, "skin": GnomeProfile.USUAL_SKIN, "beard": true})
	var now := {"tool": tool, "speed": speed, "look": 0.0, "again": 0.4, "repeats": repeats}
	var dress := func(gnome: GnomeModel) -> void:
		gnome.dress(profile)
		if now.tool >= 0:
			gnome.hold_tool(now.tool)
	var use := func(gnome: GnomeModel) -> void:
		gnome.swing_tool()
		if now.tool == Garden.Tool.CAN and gnome.is_inside_tree():
			# As GardenView does when somebody waters.
			gnome.add_child(GardenView.SHOWER.new(gnome.watering_can(), Vector3(0.0, 0.0, -1.1)))
	var hats := Garment.hats.map(func(hat: Dictionary) -> String: return hat["name"])
	var made := Exhibit.of(group, title, note, func() -> Node3D:
		var gnome := GnomeModel.new()
		dress.call(gnome)
		# Everyone faces the visitor.
		gnome.rotation.y = PI + (0.5 if now.tool >= 0 else 0.25)
		return gnome)
	made.can("Wave", func(gnome: GnomeModel) -> void: gnome.wave())
	made.can("Brush flowers", func(gnome: GnomeModel) -> void: gnome.brush())
	made.can("Use the tool", func(gnome: GnomeModel) -> void:
		if now.tool >= 0:
			use.call(gnome))
	made.slide("Speed", 0.0, Gnome.SKIP_SPEED, speed, func(_who: GnomeModel, value: float) -> void: now.speed = value)
	made.slide("Looks up or down", -0.6, 0.6, 0.0, func(_who: GnomeModel, value: float) -> void: now.look = value)
	made.pick("Repeats", ["Nothing", "Wave", "Use the tool", "Brush flowers"], ["", "wave", "use", "brush"].find(repeats),
		func(_who: GnomeModel, index: int) -> void: now.repeats = ["", "wave", "use", "brush"][index])
	made.pick("Holds", ["Nothing"] + Garden.TOOL_NAMES, tool + 1, func(gnome: GnomeModel, index: int) -> void:
		now.tool = index - 1
		dress.call(gnome))
	made.pick("Hat", hats, profile.hat, func(gnome: GnomeModel, index: int) -> void:
		profile.hat = index
		profile.erase("hat_color")
		dress.call(gnome))
	for slot: String in Garment.slots:
		var pieces := Garment.all(slot)
		made.pick(Garment.slots[slot]["name"], pieces.map(func(piece: Garment) -> String: return piece.title), pieces.find(Garment.worn(profile, slot)),
			func(gnome: GnomeModel, index: int) -> void:
				profile[slot] = pieces[index].id
				dress.call(gnome))
		var dyes := Garment.dyes(slot)
		var dye: String = profile.get(slot + "_dye", Garment.slots[slot]["dye"])
		made.pick("Color", dyes.values().map(func(entry: Array) -> String: return entry[0]), dyes.keys().find(dye),
			func(gnome: GnomeModel, index: int) -> void:
				profile[slot + "_dye"] = dyes.keys()[index]
				profile.erase("coat_color")
				dress.call(gnome))
	for choice: Array in [["Gender", "gender", GnomeProfile.GENDERS], ["Hair", "hair", _names(GnomeProfile.hairs)], ["Hair color", "hair_dye", _names(GnomeProfile.hair_dyes)], ["Skin", "skin", _names(GnomeProfile.skins)], ["Beard", "beard", {true: "Beard", false: "No beard"}]]:
		var values: Array = choice[2].keys()
		made.pick(choice[0], choice[2].values(), values.find(profile[choice[1]]), func(gnome: GnomeModel, index: int) -> void:
			profile[choice[1]] = values[index]
			# A neighbor's own color would hide the choice.
			if choice[1] == "hair_dye":
				profile.erase("hair_color")
			dress.call(gnome))
	return made.moves(func(gnome: GnomeModel, delta: float) -> void:
		now.again -= delta
		if now.repeats != "" and now.again <= 0.0:
			now.again = AGAIN
			if now.repeats == "wave":
				gnome.wave()
			elif now.repeats == "brush":
				gnome.brush()
			elif now.tool >= 0:
				use.call(gnome)
		if now.tool >= 0:
			gnome.show_tool(now.tool, true)
		gnome.animate(delta, now.speed, now.look), 0.62)


static func _names(looks: Dictionary) -> Dictionary:
	var names := {}
	for id: String in looks:
		names[id] = looks[id]["name"] if looks[id] is Dictionary else looks[id][0]
	return names


static func tools() -> Array[Exhibit]:
	var all: Array[Exhibit] = []
	for tool in Garden.TOOL_NAMES.size():
		var made := Exhibit.of("Tools", Species.capitalized(Garden.TOOL_NAMES[tool]), "src/player/tool_model.gd", func() -> Node3D:
			var root := _turned(ToolModel.create(tool as Garden.Tool), 0.0)
			# Long tools stand on their heads' ends, the others stay the way they are held.
			if not tool in [Garden.Tool.CAN, Garden.Tool.BASKET]:
				root.get_child(0).rotation = Vector3(-PI / 2.0, 0.0, 0.0)
			else:
				root.get_child(0).rotation.y = 1.1
			return root).sized(0.9)
		if tool == Garden.Tool.SHEARS:
			made.slide("Closed", 0.0, 1.0, 0.0, func(root: Node3D, value: float) -> void: (root.get_child(0) as ToolModel).snip(value))
			made.can("Snip", func(root: Node3D) -> void:
				root.create_tween().tween_method((root.get_child(0) as ToolModel).snip, 1.0, 0.0, 0.5))
		all.append(made)
	for hand: Array in [["Open hand", GnomeModel.HAND], ["Grip", GardenKit.GRIP], ["Wave", GardenKit.WAVE]]:
		all.append(Exhibit.of("Gloves", hand[0], hand[1].resource_path, func() -> Node3D:
			var root := Node3D.new()
			GardenKit.part(root, hand[1], GardenKit.Finish.LEATHER, Color.WHITE)
			return root))
	all.append(Exhibit.of("Gloves", "First-person wave", "GardenKit.dress_wave", func() -> Node3D:
		var root := Node3D.new()
		GardenKit.dress_wave(root, {})
		return root))
	for material in RawMaterial.all():
		all.append(Exhibit.of("Gathered materials", Species.capitalized(material.title), "data/materials.json: " + material.id,
			func() -> Node3D: return NodesView.make_material(material.id)))
	for material in RawMaterial.all():
		if not material.is_from_hive:
			all.append(_node(material))
	for id: String in Market.HONEY:
		all.append(Exhibit.of("Honey", Market.HONEY[id].name, HIVE.JARS[id].resource_path, func() -> Node3D:
			var root := Node3D.new()
			Paint.part(root, GardenKit.mesh(HIVE.JARS[id]), Color.WHITE)
			return root))
	for id: String in Market.RECIPES:
		var path := "res://assets/models/market/picnic_%s.glb" % id
		all.append(Exhibit.of("Picnic dishes", Market.RECIPES[id].title, path, func() -> Node3D:
			var root := Node3D.new()
			GardenKit.part(root, load(path), GardenKit.Finish.CLAY, Color.WHITE)
			return root))
	return all


static func _turned(model: Node3D, by: float) -> Node3D:
	var root := Node3D.new()
	root.add_child(model)
	model.rotation.y = by
	return root


## A resource node, which wobbles with every use and sinks away after the last.
static func _node(material: RawMaterial) -> Exhibit:
	var size := {"now": NodesView.FULL_SIZE}
	return Exhibit.of("Resource nodes", Species.capitalized(material.node), "src/world/nodes_view.gd: " + material.id, func() -> Node3D:
		var root := Node3D.new()
		NodesView._dress(root, NodesView.NODES[material.id]).scale = Vector3.ONE * size.now
		return root
	).slide("Uses left", NodesView.LEAST_SIZE, NodesView.FULL_SIZE, NodesView.FULL_SIZE, func(root: Node3D, value: float) -> void:
		size.now = value
		root.get_child(0).scale = Vector3.ONE * value
	).can(material.verb, func(root: Node3D) -> void:
		var part: Node3D = root.get_child(0)
		var full := Vector3.ONE * float(size.now)
		part.scale = full * Vector3(1.07, 0.88, 1.07)
		part.create_tween().tween_property(part, "scale", full, NodesView.WOBBLE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sounds.play(NodesView.SOUNDS[material.id])
		GardenView.burst(root, Vector3.UP * 0.35, GardenView.CRUMB, NodesView.CHIPS[material.id], 11, 0.045, 2.0)
	).can("Use it up", func(root: Node3D) -> void:
		var part: Node3D = root.get_child(0)
		var sinking := part.create_tween()
		sinking.tween_property(part, "scale", Vector3.ONE * 0.05, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		sinking.tween_interval(0.8)
		sinking.tween_property(part, "scale", Vector3.ONE * float(size.now), 0.2))


static func wildlife() -> Array[Exhibit]:
	var all: Array[Exhibit] = []
	all.append(_clover())
	all.append_array(_pets())
	all.append(_bird("Companions", "Robin", "src/world/robin.gd", -1))
	for which: Array in [["Bee", 0], ["Butterfly", 1], ["Frog", 2], ["Ladybug", 3], ["Snail", 4]]:
		all.append(_visitor(which[0], which[1]))
	for i in GUIDE.BIRD_NAMES.size():
		all.append(_bird("Birds", GUIDE.BIRD_NAMES[i], "tools/models/fauna_songbirds.py: " + GUIDE.BIRD_IDS[i], i))
	for i in Market.WINGS.NAMES.size():
		all.append(_bug(i))
	for id: String in Fauna.KINDS:
		all.append(_roamer(id))
	for i in Market.FISH.NAMES.size():
		var swim := {"phase": i * 2.4}
		all.append(Exhibit.of("Fish", Market.FISH.NAMES[i], "%s  ·  %d to %d cm" % [Market.FISH.MODELS[i].resource_path, Market.FISH.MIN_CM[i], Market.FISH.MAX_CM[i]], func() -> Node3D:
			var root := Node3D.new()
			GardenKit.part(root, Market.FISH.MODELS[i], GardenKit.Finish.WILDLIFE, Color.WHITE).position.y = 0.2
			return root).sized(0.6).moves(func(root: Node3D, delta: float) -> void:
				swim.phase += delta * (7.1 + 0.4 * (i % 4))
				ROD.tail_beat(root.get_child(0), swim.phase, 0.55)))
	return all


## One of the animals that wander, posed by the same code as in the garden.
static func _roamer(id: String) -> Exhibit:
	var kind: Dictionary = Fauna.KINDS[id]
	var acts: Array[StringName] = [&"look"]
	for act: StringName in kind.get("acts", []):
		if not act in acts:
			acts.append(act)
	acts.append(&"walk")
	if kind["group"] != Fauna.MAMMAL:
		acts.append(&"fly")
	var now := {"act": &"look", "time": 0.0, "since": 0.0}
	var pace: float = kind.get("pace", 0.4)
	return Exhibit.of({Fauna.REPTILE: "Frogs and reptiles", Fauna.SWIMMER: "Water life"}.get(kind["group"], "%ss" % (kind["group"] as String).capitalize()), kind["name"], "src/world/fauna_model.gd: %s, %s" % [id, Fauna.rarity(id).to_lower()], func() -> Node3D:
		var root := Node3D.new()
		var animal := FaunaModel.of(id)
		animal.rotation.y = PI - 0.7
		root.add_child(animal)
		return root
	).pick("Does", acts.map(func(act: StringName) -> String: return String(act).capitalize()), 0, func(_root: Node3D, choice: int) -> void:
		now.act = acts[choice]
		now.since = 0.0
	).moves(func(root: Node3D, delta: float) -> void:
		var animal: FaunaModel = root.get_child(0)
		now.time += delta
		now.since += delta
		animal.time = now.time
		animal.since = now.since
		animal.flying = 1.0 if now.act == &"fly" else 0.0
		animal.speed = pace if now.act in [&"walk", &"swim"] else 0.0
		animal.act = &"look" if now.act == &"fly" else now.act
		animal.position.y = float(kind["tall"]) * 0.5 * animal.flying
		animal.animate(delta), float(kind["tall"]) * 1.2)


static func _bird(group: String, title: String, note: String, species: int) -> Exhibit:
	return Exhibit.of(group, title, note, func() -> Node3D:
		var root := Node3D.new()
		var bird := Robin.new()
		bird.species = species
		root.add_child(bird)
		bird.phase = fposmod(species * 2.17, 7.3)
		bird.rotation.y = PI - 0.6
		return root
	).can("Fly", func(root: Node3D) -> void:
		var bird: Robin = root.get_child(0)
		if bird._flight >= 1.0:
			bird.fly_to(Vector3(1.6, 0.0, 0.0) if bird.position.x < 0.8 else Vector3.ZERO)
	).moves(func(root: Node3D, delta: float) -> void: (root.get_child(0) as Robin)._move(delta))


## Clover follows somebody, so an unseen gnome stands by.
static func _clover() -> Exhibit:
	const PERCHES: Array[Vector3] = [Vector3.ZERO, Vector3(1.5, 0.0, 0.3)]
	var now := {"perch": 0}
	return Exhibit.of("Companions", "Clover", "src/world/clover.gd", func() -> Node3D:
		var root := Node3D.new()
		root.add_child(CLOVER.new())
		var gnome := Gnome.new()
		gnome.position = Vector3(0.0, 0.0, 2.2)
		gnome.process_mode = Node.PROCESS_MODE_DISABLED
		root.add_child(gnome)
		return root
	).can("Greet", func(root: Node3D) -> void: root.get_child(0).greet()
	).can("Fly", func(_root: Node3D) -> void: now.perch = 1 - int(now.perch)
	).moves(func(root: Node3D, delta: float) -> void:
		root.get_child(0).follow(root.get_child(1), null, 3, delta, PERCHES[now.perch]))


## Zen, Junior, Pebble, Hazel and Puddle in each of their poses and at each of their paces.
static func _pets() -> Array[Exhibit]:
	var all: Array[Exhibit] = []
	for which: Array in [
		["Zen", PetModel.Pose.SIT, 0.0], ["Zen walking", PetModel.Pose.STAND, 1.3], ["Zen running", PetModel.Pose.STAND, 6.6], ["Zen asleep", PetModel.Pose.SLEEP, 0.0],
		["Junior", PetModel.Pose.SIT, 0.0], ["Junior walking", PetModel.Pose.STAND, 1.3], ["Junior running", PetModel.Pose.STAND, 6.6],
		["Junior asks to play", PetModel.Pose.BOW, 0.0], ["Junior on his back", PetModel.Pose.BELLY, 0.0], ["Junior asleep", PetModel.Pose.SLEEP, 0.0],
		["Pebble", PetModel.Pose.SIT, 0.0], ["Pebble walking", PetModel.Pose.STAND, 0.55], ["Pebble in her shell", PetModel.Pose.TUCK, 0.0], ["Pebble asleep", PetModel.Pose.SLEEP, 0.0],
		["Hazel", PetModel.Pose.SIT, 0.0], ["Hazel hopping", PetModel.Pose.STAND, 3.0], ["Hazel running", PetModel.Pose.STAND, 7.0], ["Hazel with a pinecone", PetModel.Pose.GROOM, 0.0], ["Hazel digging", PetModel.Pose.SNIFF, 0.0], ["Hazel asleep", PetModel.Pose.SLEEP, 0.0],
		["Puddle", PetModel.Pose.SIT, 0.0], ["Puddle waddling", PetModel.Pose.STAND, 1.2], ["Puddle running", PetModel.Pose.STAND, 7.0], ["Puddle flapping", PetModel.Pose.STRETCH, 0.0], ["Puddle preening", PetModel.Pose.GROOM, 0.0], ["Puddle asleep", PetModel.Pose.SLEEP, 0.0],
	]:
		var who: String = which[0].get_slice(" ", 0).to_lower()
		var breed: GDScript = {"zen": ZenModel, "junior": JuniorModel, "pebble": TurtleModel, "hazel": HazelModel, "puddle": DuckModel}[who]
		var poses: Dictionary = breed.POSES
		var now := {"pose": which[1], "speed": which[2]}
		var exhibit := Exhibit.of("Companions", which[0], breed.resource_path.trim_prefix("res://"), func() -> Node3D:
			var root := Node3D.new()
			var pet: PetModel = breed.new()
			pet.pose = now.pose
			pet.speed = now.speed
			pet.rotation.y = PI - 0.6
			root.add_child(pet)
			return root
		).pick("Pose", poses.keys().map(func(pose: PetModel.Pose) -> String: return String(PetModel.Pose.find_key(pose)).capitalize()), poses.keys().find(now.pose),
			func(_root: Node3D, index: int) -> void: now.pose = poses.keys()[index]
		).slide("Speed", 0.0, 7.0, now.speed, func(_root: Node3D, value: float) -> void: now.speed = value
		).can("Pet", func(root: Node3D) -> void:
			var pet: PetModel = root.get_child(0)
			pet.bliss = 1.0
			Sounds.play({"zen": "purr", "junior": "pant", "pebble": "chirr", "hazel": "chatter", "puddle": "mutter"}[who])
			pet.create_tween().tween_property(pet, "bliss", 0.0, 0.1).set_delay(Pet.PET_SECONDS)
		).moves(func(root: Node3D, delta: float) -> void:
			var pet: PetModel = root.get_child(0)
			pet.pose = now.pose
			pet.speed = now.speed
			pet.animate(delta), {"zen": 0.9, "junior": 1.2, "pebble": 0.5, "hazel": 0.8, "puddle": 0.8}[who])
		for sound: String in {"zen": ["meow"], "junior": ["woof", "sniff", "shake", "sigh"], "pebble": ["huff", "munch"], "hazel": ["nibble", "scratch"], "puddle": ["quack", "flap"]}[who]:
			exhibit.can(sound.capitalize(), func(_root: Node3D) -> void: Sounds.play(sound))
		all.append(exhibit)
	return all


## One of the animals around the cottage, moved by the same code as in the garden.
static func _visitor(title: String, which: int) -> Exhibit:
	return Exhibit.of("Companions", title, "src/world/visitors.gd", func() -> Node3D:
		var root := VISITORS.new()
		root._fliers.append_array([VISITORS.flier(root, true), VISITORS.flier(root, false)])
		root._stops.assign({0: Vector3.UP * 0.4, 1: Vector3.UP * 0.4})
		root._frog = GardenKit.part(root, VISITORS.FROG, GardenKit.Finish.WILDLIFE, Color.WHITE)
		root._ladybug = GardenKit.part(root, VISITORS.LADYBUG, GardenKit.Finish.WILDLIFE, Color.WHITE)
		root._snail = GardenKit.part(root, VISITORS.SNAIL, GardenKit.Finish.WILDLIFE, Color.WHITE)
		root._log = Vector3.UP * 0.02
		var animals: Array[Node3D] = [root._fliers[0], root._fliers[1], root._frog, root._ladybug, root._snail]
		for i in animals.size():
			animals[i].visible = i == which
		return root).moves(func(_root: Node3D, _delta: float) -> void: pass, 0.6 if which < 2 else 0.0)


static func _bug(index: int) -> Exhibit:
	var wings := Market.WINGS
	var kind := "Butterflies and moths"
	if wings.is_bee(index):
		kind = "Bees"
	elif index >= wings.ORIGINAL + 20:
		kind = "Dragonflies and other insects"
	var now := {"time": index * 0.37, "flies": 0}
	return Exhibit.of(kind, wings.NAMES[index], "Insect %d: %s" % [index, wings.IDS[index]], func() -> Node3D:
		var root := Node3D.new()
		FLIGHT.butterfly(root, index)
		return root
	).pick("Does", ["Beat its wings", "Fly in circles", "Rest"], 0, func(_root: Node3D, choice: int) -> void: now.flies = choice
	).moves(func(root: Node3D, delta: float) -> void:
		now.time += delta
		var body: Node3D = root.get_child(0)
		if now.flies == 1:
			FLIGHT.circle(body, FLIGHT.kind_of(index), now.time, 0.0, 0.37, 0.4)
		else:
			body.position = Vector3.UP * 0.07
			body.rotation.y = PI - 0.5
			FLIGHT.pose(body, FLIGHT.kind_of(index), now.time, 0.0 if now.flies == 2 else 1.0))


## Everything there is to find on the ground, read from the scripts that model it.
static func finds() -> Array[Exhibit]:
	var all: Array[Exhibit] = []
	var facts: Dictionary = Market.LOCAL.FINDS
	const FIND_MODELS := "res://src/world/find_model.gd"
	var models: Script = load(FIND_MODELS)
	for path: String in [FIND_MODELS] + models.MORE:
		var land := path.get_file().get_basename()
		var group := "Morning finds and landscape" if path == FIND_MODELS else "%s grounds" % land.trim_suffix("_models").capitalize()
		for id in ids_in(path):
			var name: String = facts[id]["name"] if facts.has(id) else Species.capitalized(id.replace("_", " "))
			var note := "%s: %s" % [path.get_file(), id]
			if facts.has(id):
				note += "\n" + str(facts[id].get("fact", ""))
			all.append(Exhibit.of(group, name, note, func() -> Node3D: return models.build(id)).sized(0.5))
		if land == "alpine_models":
			all.append(_cairn(load(path)))
	return all


static func _cairn(models: Script) -> Exhibit:
	var most: int = models.cairn_stones().size()
	return Exhibit.of("Alpine grounds", "Cairn", "alpine_models.gd: cairn(count)", func() -> Node3D:
		return _turned(models.cairn(most), 0.0)
	).slide("Stones", 0.0, most, most, func(root: Node3D, value: float) -> void:
		root.get_child(0).free()
		root.add_child(models.cairn(roundi(value))))


## The ids a script of models knows, from the cases of its "match id:".
static func ids_in(path: String) -> Array[String]:
	var code: String = (load(path) as GDScript).source_code
	var from := code.find("match id:")
	var cases := code.substr(from, code.find("\n\n\n", from) - from)
	var line := RegEx.create_from_string("(?m)^\\t\\t(\"[a-z0-9_\", ]+\"):")
	var word := RegEx.create_from_string("[a-z0-9_]+")
	var ids: Array[String] = []
	for found in line.search_all(cases):
		for id in word.search_all(found.get_string(1)):
			ids.append(id.get_string())
	return ids
