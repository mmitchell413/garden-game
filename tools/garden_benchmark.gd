extends Node3D
## Run as a standalone scene with --disable-vsync. After "--", add --size=1600x900
## for windowed mode, --light for lighter drawing or --smoke for a short setup check.
## Headless always runs the setup check. The three visitors are local, with no network traffic.

const Sandbox := preload("res://tools/gallery/sandbox.gd")
const ForcedWeather := preload("res://tools/gallery/forced_weather.gd")
const DECOR := ["glow_post", "rose_arch", "bench", "birdhouse", "bee_hotel", "flower_sign", "beehive", "butterfly_dish"]
const VISITOR_X := [-10.0, -5.0, 9.0]
const WARMUP := 90
const SAMPLES := 360

var _camera := Camera3D.new()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var smoke := DisplayServer.get_name() == "headless" or "--smoke" in args
	# The project starts in fullscreen, which discards the requested window size.
	var requested := Vector2i.ZERO
	for arg in args:
		if smoke or not arg.begins_with("--size="):
			continue
		var size := arg.trim_prefix("--size=").split("x")
		if size.size() != 2 or not size[0].is_valid_int() or not size[1].is_valid_int() or size[0].to_int() < 1 or size[1].to_int() < 1:
			printerr("Use a window size such as --size=1600x900.")
			get_tree().quit(1)
			return
		requested = Vector2i(size[0].to_int(), size[1].to_int())
		get_window().mode = Window.MODE_WINDOWED
		await get_tree().process_frame
		get_window().size = requested
	# These settings live only in this process. Never load a garden slot or save preferences.
	Settings.light_detail = "--light" in args
	Settings.grass_density = 1.0
	Settings.less_motion = false
	Settings.third_person = true
	seed(4823)
	Session.start_solo(GnomeProfile.create("Moss", 0))
	Session.is_talking = true  # Hold the clock at dusk while the world keeps moving.
	Session.clock.day = 42
	Session.clock.hour = 20.2
	var weather := ForcedWeather.new()
	weather.garden_seed = 4823
	weather.choose(DayWeather.Kind.STORM, false, 0.0)
	Session.weather = weather
	_fill(Session.garden)
	for i in VISITOR_X.size():
		Session.roster[i + 2] = GnomeProfile.create("Guest %d" % (i + 1), i + 1)
	var world := World.new()
	add_child(world)
	world.enter()
	world.own_gnome().stand_at(Vector3(0, 0.05, 0.8))
	_camera.far = Gnome.SIGHT
	add_child(_camera)
	_camera.make_current()
	await _orbit(5 if smoke else WARMUP)
	var garden := Session.garden
	var ripe := garden.plants.keys().filter(garden.is_ready).size()
	var decorations := garden.layout.decorated().size()
	var gnomes := Session.roster.keys().filter(func(id: int) -> bool: return world.gnome(id) != null).size()
	print("Storm at dusk, %d ripe plants, %d decorations, %d gnomes, %d nodes" % [
		ripe, decorations, gnomes, get_tree().get_node_count()])
	var valid := ripe >= 50 and decorations >= 30 and gnomes == 4 and get_viewport().get_camera_3d() == _camera
	if requested != Vector2i.ZERO and get_window().size != requested:
		printerr("Requested %s but got %s." % [requested, get_window().size])
		valid = false
	if not valid:
		printerr("Garden benchmark setup incomplete.")
	elif smoke:
		print("Garden smoke check passed. Graphics performance was not measured.")
	else:
		print("%s, %s, %s, lighter drawing %s" % [RenderingServer.get_video_adapter_name(),
			RenderingServer.get_current_rendering_method(), get_window().size, Settings.light_detail])
		await _orbit(SAMPLES, true)
	world.queue_free()
	await get_tree().process_frame
	Session.leave(false)
	print("Garden benchmark cleanup complete.")
	get_tree().quit(0 if valid else 1)


func _fill(garden: Garden) -> void:
	garden.current_day = Session.clock.day
	Sandbox.fill_purse(garden.market)
	Sandbox.fill_lawn(garden)
	for id in garden.plants:
		garden.plants[id]["growth"] = float(garden.species_of(id).days)
	# Keep the middle lane clear. Normal placement rules skip occupied squares.
	for y: int in [0, 4, 7, 11]:
		for x in Layout.SQUARES.x:
			var square := Vector2i(x, y)
			garden.build(DECOR[(x + y) % DECOR.size()], square, square)


## Use the same camera route at every speed. Wall time includes rendering and frame pacing.
func _orbit(frames: int, measure := false) -> void:
	var elapsed: Array[float] = []
	var objects := 0.0
	var draws := 0.0
	var last := Time.get_ticks_usec()
	for frame in frames:
		var angle := TAU * frame / frames
		_camera.position = Vector3(17.0 * sin(angle), 10.0, 17.0 * cos(angle))
		_camera.look_at(Vector3.UP)
		for i in VISITOR_X.size():
			var phase := angle * 2 + i
			Session.pose_received.emit(i + 2, {"position": Vector3(VISITOR_X[i] + 1.8 * sin(phase), 0, 0.8),
				"yaw": -signf(cos(phase)) * PI / 2, "pitch": 0.0, "tool": Garden.Tool.CAN})
		await get_tree().process_frame
		if measure:
			var now := Time.get_ticks_usec()
			elapsed.append((now - last) / 1000.0)
			last = now
			objects += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	if measure:
		elapsed.sort()
		print("%d frames, mean %.2f ms, p95 %.2f ms, mean %.0f objects and %.0f draw calls per frame" % [
			frames, elapsed.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / frames,
			elapsed[ceili(frames * 0.95) - 1], objects / frames, draws / frames])
