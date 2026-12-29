class_name PieceModel
extends RefCounted
## The look of everything that can be built, except soil and the paths that the ground shader
## paints. Models are centered on their area, with their foot at the origin.

const PRIZE_MODELS := {
	"bloom_bunny": preload("res://assets/models/structures/bloom_bunny.glb"),
	"sun_wheel": preload("res://assets/models/structures/sun_wheel.glb"),
	"pie_pumpkin": preload("res://assets/models/structures/pie_pumpkin.glb"),
	"snow_friend": preload("res://assets/models/structures/snow_friend.glb"),
}
const CRAFTED := {
	"log_stool": preload("res://assets/models/structures/log_stool.glb"),
	"fire_ring": preload("res://assets/models/structures/fire_ring.glb"),
	"stone_bath": preload("res://assets/models/structures/stone_bath.glb"),
	"clay_urn": preload("res://assets/models/structures/clay_urn.glb"),
	"scarecrow": preload("res://assets/models/structures/scarecrow.glb"),
	"cone_chime": preload("res://assets/models/structures/cone_chime.glb"),
}
const MADE := "res://assets/models/structures/%s.glb"
## Decorations with a model of their own name. Parts that move are separate, in MovingDecor.
const PLAIN: Array[String] = ["toadstool_seat", "willow_chair", "picnic_table", "stone_lantern", "garden_gate", "tumbled_pots",
	"barrow_planter", "sundial", "bubble_stone", "cone_hedgehog", "whirligig", "little_human", "willow_mat", "bookcase",
	"rocking_chair", "flower_vase", "cone_garland", "tea_table", "slab_bench", "swing_seat", "cone_torch", "clay_stove",
	"willow_tunnel", "moon_gate", "clay_boot", "hanging_basket", "strawberry_pot", "herb_spiral", "stacked_stones",
	"pebble_mosaic", "frog_spout", "wishing_well", "mouse_door", "clay_snail", "wind_bells", "cone_owl", "drying_rack",
	"log_basket", "tea_dresser", "flower_screen", "cone_tree", "straw_bale", "moss_cushion", "candle_cluster", "carved_pumpkin",
	"shell_lamp", "bamboo_torch", "moss_ball", "bamboo_tipper", "corn_dolly", "straw_skep", "moss_hare", "shell_chime",
	"wool_rug", "woolly_footstool", "hopping_round", "balance_branch", "photo_board", "peapod_seesaw",
	"checked_blanket", "lidded_hamper", "mug_tray", "pinecone_skittles", "boot_bench", "hat_pegs", "footprint_mat", "pressed_bloom",
	"bark_slide", "willow_lookout", "ring_toss", "seed_pairs", "bee_and_snail", "pie_safe", "jam_crocks", "bread_board",
	"copper_pans", "dough_trough", "pie_stand", "umbrella_crock", "snail_theatre", "play_stall", "wooden_scales",
	"crown_pegs", "thimble_planter", "twig_washline", "matchbox_cart", "mouse_gate", "walnut_porch", "boot_scraper",
	"patchwork_quilt", "bedside_crate", "willow_basket", "dog_cushion", "landing_rail", "zen_portrait", "junior_portrait",
	"clover_portrait", "flowerpot_hide", "pebble_portrait", "hollow_stump", "hazel_portrait", "reed_nest", "puddle_portrait",
	"ladder_chair", "daisy_chair", "leaf_chair", "sunflower_stool", "acorn_stool", "tomato_pouf", "wing_chair",
	"patchwork_sofa", "high_settle", "trunk_chair", "pumpkin_chair", "deck_chair", "bamboo_chair", "hammock",
	"teacup_chair", "round_table", "farm_table", "clover_table", "toadstool_table", "barrel_table", "reel_table",
	"split_log_table", "hall_table", "parasol_table", "writing_desk", "bamboo_table", "wardrobe", "matchbox_drawers",
	"blanket_chest", "seed_cabinet", "log_bookshelf", "plant_ladder", "harvest_rack", "coat_stand", "wall_shelf",
	"washstand", "tall_clock", "floor_mirror", "stone_hearth", "bluebell_lamp",
	"toadstool_house", "acorn_house", "teapot_house", "birch_tower", "root_door", "stump_stair", "snowdrop_lamps", "firefly_jar",
	"foxfire_log", "fairy_ring", "puddle_pond", "twig_bridge", "teacup_garden", "leaf_swing", "fairy_table", "wishing_branch",
	"skirting_door", "jar_garden", "fairy_dollhouse", "petal_mobile", "seed_lights", "book_stairs", "jetty", "driftwood_heron",
	"boat_bowl", "pond_steps", "log_drum", "acorn_xylophone", "gourd_rattles", "reed_pipes", "leaf_tent", "star_blanket",
	"camp_kettle", "bedroll", "marshmallow_sticks", "bucket_wheel", "drip_cups", "overflow_barrel", "topiary_snail",
	"topiary_hare", "topiary_teapot", "topiary_spiral", "ribbon_pole", "sprinkler_flower", "leaf_pile", "snow_lantern",
	"painting_easel", "flower_press", "mending_basket", "model_cottage", "potters_wheel", "finds_case", "record_stand",
	"fern_prints", "shell_tray", "fiddle_stand", "music_box", "pump_organ", "barrel_tub", "jug_basin", "towel_stool", "soap_dish",
	"slipper_pair", "clay_oven", "rolling_board", "cooling_rack", "spice_shelf", "cookie_crock", "ceiling_lamp", "dried_hoop",
	"paper_birds", "pan_rack", "scratching_log", "felt_moth", "sunny_perch",
	"shepherd_lantern", "crescent_lamp", "sunflower_lamp", "glowcaps", "skep_lamp", "acorn_lantern", "can_lamp",
	"jar_tree", "fern_light", "lily_lamp", "gnome_lamp", "snail_lamp", "candle_stump", "glow_arch",
	"dandelion_lamp", "twin_sconce", "star_lantern", "teacup_chandelier", "candle_wheel", "toadstool_lamp", "patchwork_lamp",
	"honey_lamp", "moon_sconce",
	"log_gate", "iron_gate", "driftwood_gate", "bamboo_gate", "stone_gate",
	"potting_shed", "covered_bench", "pergola", "gazebo", "greenhouse", "beach_hut", "tea_house", "mountain_shelter",
	"log_trough", "flower_basket", "pedestal_urn", "square_tub", "rowboat_planter", "pot_stand", "stone_sink", "flower_box",
	"tiered_fountain", "reflecting_pool", "lily_tub", "hand_pump", "clam_fountain", "spout_basin", "log_spring", "little_waterfall", "arched_bridge",
	"season_wreath", "egg_tree", "kite", "lemonade_stand", "corn_stook", "harvest_cart", "trimmed_fir", "winter_sled",
	"gnome_statue", "stone_cat", "carved_bear", "driftwood_whale", "stone_crane", "mountain_goat", "plant_marker", "fingerpost", "chalkboard", "hanging_sign"]
## Fences built up along their length, and how long each part is. Two sorts of parts take turns,
## except where one fills a whole panel.
const RUNS: Dictionary[String, float] = {"cone_edging": 0.4, "stone_wall": 0.8, "willow_hurdle": 0.8, "shell_edging": 0.4,
	"bamboo_screen": 0.8, "pebble_path": 0.8, "twig_fence": 0.4, "reed_screen": 0.8, "rain_gutter": 0.8, "water_channel": 0.8, "lantern_line": DecorSpots.PANEL, "acorn_line": DecorSpots.PANEL, "wool_bunting": DecorSpots.PANEL, "season_garland": DecorSpots.PANEL, "bunting": DecorSpots.PANEL,
	"log_rails": DecorSpots.PANEL, "iron_railings": DecorSpots.PANEL, "rope_posts": DecorSpots.PANEL, "box_hedge": DecorSpots.PANEL, "bamboo_hoops": 0.8, "river_stones": 0.8}
const FLAME := preload("res://assets/models/structures/fire_flame.glb")
const CANDLE_FLAME := preload("res://assets/models/structures/candle_flame.glb")
## These burn with one small flame on each wick.
const CANDLES: Array[String] = ["candle_cluster", "candle_stump", "twin_sconce", "candle_wheel", "trimmed_fir"]
## A fire as wide as a hearth.
const HEARTH_FLAME := preload("res://assets/models/structures/hearth_flame.glb")
## What burns at dusk: where each flame stands, and with W its size.
const FIRES: Dictionary[String, Array] = {
	"fire_ring": [Vector4(0.0, 0.0, 0.0, 1.0)], "cone_torch": [Vector4(0.0, 1.12, 0.0, 1.05)], "clay_stove": [Vector4(0.0, 0.2, 0.1, 0.42)],
	"bamboo_torch": [Vector4(0.0, 1.27, 0.0, 0.8)],
	"candle_cluster": [Vector4(-0.049, 0.232, -0.03, 0.088), Vector4(0.076, 0.167, -0.035, 0.083), Vector4(0.011, 0.117, 0.075, 0.083)],
	"trimmed_fir": [Vector4(0.093, 0.614, 0.461, 0.07), Vector4(0.479, 0.654, 0.034, 0.07), Vector4(0.201, 0.604, -0.425, 0.07), Vector4(-0.330, 0.644, -0.348, 0.07), Vector4(-0.415, 0.594, 0.220, 0.07), Vector4(0.266, 0.954, 0.211, 0.07), Vector4(0.254, 0.994, -0.227, 0.07), Vector4(-0.150, 0.944, -0.305, 0.07), Vector4(-0.326, 1.004, 0.096, 0.07), Vector4(0.062, 1.294, 0.201, 0.07), Vector4(0.120, 1.324, -0.160, 0.07), Vector4(-0.200, 1.284, -0.065, 0.07)],
	"camp_kettle": [Vector4(0.0, 0.06, 0.0, 0.34)],
	"mountain_shelter": [Vector4(-1.4, 0.2, -0.86, 0.8), Vector4(-1.28, 0.18, -0.78, 0.55)],
	"stone_hearth": [Vector4(0.0, 0.19, -0.03, 1.0), Vector4(0.03, 0.18, 0.06, 0.66)],
	"candle_stump": [Vector4(-0.015, 0.487, -0.074, 0.088), Vector4(0.08, 0.433, -0.044, 0.083), Vector4(-0.1, 0.393, -0.019, 0.083), Vector4(0.025, 0.442, 0.036, 0.088), Vector4(-0.05, 0.36, 0.086, 0.077), Vector4(0.113, 0.362, 0.051, 0.077), Vector4(0.095, 0.091, 0.256, 0.05), Vector4(-0.239, 0.074, 0.113, 0.05), Vector4(0.26, 0.082, 0.018, 0.05), Vector4(0.107, 0.06, -0.253, 0.05)],
	"twin_sconce": [Vector4(-0.157, 0.313, 0.058, 0.094), Vector4(0.168, 0.317, 0.064, 0.088)],
	"candle_wheel": [Vector4(0.394, -0.597, 0.006, 0.083), Vector4(0.275, -0.598, 0.275, 0.077), Vector4(0.005, -0.637, 0.395, 0.083), Vector4(-0.283, -0.595, 0.283, 0.088), Vector4(-0.394, -0.599, -0.006, 0.077), Vector4(-0.276, -0.623, -0.275, 0.083), Vector4(-0.005, -0.619, -0.395, 0.088), Vector4(0.284, -0.582, -0.282, 0.077)],
}
## The glass of everything that glows at dusk.
const GLASS_COLORS: Dictionary[String, Color] = {"carved_pumpkin": Color("6b3513"), "shell_lamp": Color("fbe8cb"), "lantern_line": Color("f6cf8c"),
	"bluebell_lamp": Color("8f98e2"), "snowdrop_lamps": Color("f3efd9"), "foxfire_log": Color("93cf9c"), "seed_lights": Color("f6e3bb"),
	"ceiling_lamp": Color("fbe3bd"), SetDecor.HOME: Color("a5815a"), "snow_lantern": Color("c98a4a"),
	"shepherd_lantern": Color("f0dcae"), "crescent_lamp": Color("e8dca0"), "sunflower_lamp": Color("b3782a"), "glowcaps": Color("8fb5b0"), "skep_lamp": Color("b9823c"),
	"acorn_lantern": Color("d9b26a"), "can_lamp": Color("f0c674"), "jar_tree": Color("f0bc60"), "fern_light": Color("e3e6a8"), "lily_lamp": Color("f3dc9c"),
	"gnome_lamp": Color("e8cf98"), "snail_lamp": Color("cf8f3c"), "glow_arch": Color("f0e2b8"), "acorn_line": Color("e9c98a"), "dandelion_lamp": Color("f1eedd"),
	"star_lantern": Color("d9b982"), "teacup_chandelier": Color("cdbb94"), "toadstool_lamp": Color("b8371f"), "patchwork_lamp": Color("d0965a"), "honey_lamp": Color("c97a18"),
	"moon_sconce": Color("f0dfae"), "tea_house": Color("f3e4c4")}
## Glass that glows in its own color instead of like a candle.
const GLASS_LIGHT: Dictionary[String, Color] = {"snow_lantern": Color("ffb347"), "bluebell_lamp": Color("b3b0f5"), "foxfire_log": Color("6fdc8c"),
	"crescent_lamp": Color("ffe08a"), "glowcaps": Color("4fbfd0"), "sunflower_lamp": Color("ff9d2a"), "skep_lamp": Color("ff9c2e"), "lily_lamp": Color("ffa86a"),
	"snail_lamp": Color("ff8a22"), "dandelion_lamp": Color("e8dcae"), "toadstool_lamp": Color("ff7a3a"), "honey_lamp": Color("ff8f1a"), "patchwork_lamp": Color("ffb060"),
	"shepherd_lantern": Color("ffac4a"), "acorn_lantern": Color("ffac4a"), "can_lamp": Color("ffac4a"), "jar_tree": Color("ffac4a"), "fern_light": Color("d8e05a"),
	"gnome_lamp": Color("ffac4a"), "glow_arch": Color("ffac4a"), "acorn_line": Color("ffac4a"), "star_lantern": Color("ffb75c"), "teacup_chandelier": Color("ffb75c"),
	"moon_sconce": Color("ffc367"), "tea_house": Color("ffbe6a")}
## Those that would burn out to white at the full strength of a lamp post.
const GLASS_GLOW: Dictionary[String, float] = {"shell_lamp": 0.8, "lantern_line": 0.95, "bluebell_lamp": 0.9, "snowdrop_lamps": 0.9, "foxfire_log": 0.55,
	"seed_lights": 0.9, "ceiling_lamp": 0.95, SetDecor.HOME: 1.1, "snow_lantern": 1.3,
	"shepherd_lantern": 0.75, "crescent_lamp": 0.95, "sunflower_lamp": 0.8, "glowcaps": 0.9, "skep_lamp": 0.9, "acorn_lantern": 0.9, "can_lamp": 1.2,
	"jar_tree": 1.0, "fern_light": 1.0, "lily_lamp": 1.1, "gnome_lamp": 1.0, "snail_lamp": 0.65, "glow_arch": 1.3, "acorn_line": 0.75,
	"dandelion_lamp": 0.55, "star_lantern": 0.55, "teacup_chandelier": 0.75, "toadstool_lamp": 0.85, "patchwork_lamp": 0.55, "honey_lamp": 0.6, "moon_sconce": 0.6, "tea_house": 0.7}
const PANES: Dictionary[String, PackedScene] = {
	"glow_post": preload("res://assets/models/structures/glow_pane.glb"),
	"moon_lamp": preload("res://assets/models/structures/glow_pane.glb"),
	"stone_lantern": preload("res://assets/models/structures/stone_lantern_pane.glb"),
	"lantern_line": preload("res://assets/models/structures/lantern_line_pane.glb"),
	"carved_pumpkin": preload("res://assets/models/structures/carved_pumpkin_pane.glb"),
	"shell_lamp": preload("res://assets/models/structures/shell_lamp_pane.glb"),
	"bluebell_lamp": preload("res://assets/models/structures/bluebell_lamp_pane.glb"),
	"snowdrop_lamps": preload("res://assets/models/structures/snowdrop_lamps_pane.glb"),
	"foxfire_log": preload("res://assets/models/structures/foxfire_log_pane.glb"),
	"seed_lights": preload("res://assets/models/structures/seed_lights_pane.glb"),
	"ceiling_lamp": preload("res://assets/models/structures/ceiling_lamp_pane.glb"),
	"shepherd_lantern": preload("res://assets/models/structures/shepherd_lantern_pane.glb"),
	"crescent_lamp": preload("res://assets/models/structures/crescent_lamp_pane.glb"),
	"sunflower_lamp": preload("res://assets/models/structures/sunflower_lamp_pane.glb"),
	"glowcaps": preload("res://assets/models/structures/glowcaps_pane.glb"),
	"skep_lamp": preload("res://assets/models/structures/skep_lamp_pane.glb"),
	"acorn_lantern": preload("res://assets/models/structures/acorn_lantern_pane.glb"),
	"can_lamp": preload("res://assets/models/structures/can_lamp_pane.glb"),
	"jar_tree": preload("res://assets/models/structures/jar_tree_pane.glb"),
	"fern_light": preload("res://assets/models/structures/fern_light_pane.glb"),
	"lily_lamp": preload("res://assets/models/structures/lily_lamp_pane.glb"),
	"gnome_lamp": preload("res://assets/models/structures/gnome_lamp_pane.glb"),
	"snail_lamp": preload("res://assets/models/structures/snail_lamp_pane.glb"),
	"glow_arch": preload("res://assets/models/structures/glow_arch_pane.glb"),
	"acorn_line": preload("res://assets/models/structures/acorn_line_pane.glb"),
	"dandelion_lamp": preload("res://assets/models/structures/dandelion_lamp_pane.glb"),
	"star_lantern": preload("res://assets/models/structures/star_lantern_pane.glb"),
	"teacup_chandelier": preload("res://assets/models/structures/teacup_chandelier_pane.glb"),
	"toadstool_lamp": preload("res://assets/models/structures/toadstool_lamp_pane.glb"),
	"patchwork_lamp": preload("res://assets/models/structures/patchwork_lamp_pane.glb"),
	"honey_lamp": preload("res://assets/models/structures/honey_lamp_pane.glb"),
	"moon_sconce": preload("res://assets/models/structures/moon_sconce_pane.glb"),
	"tea_house": preload("res://assets/models/structures/tea_house_pane.glb"),
}
## The ring of the shepherd's lantern on its crook. All that hangs there sways with the wind.
const CROOK := Vector3(0.05, 1.472, 0.0)
const POST := preload("res://assets/models/structures/picket_post.glb")
const PICKETS := preload("res://assets/models/structures/picket_half.glb")
const BOARD := 0.16
const VASE_NECK := 0.3
## Where the flowers stand in a planter that takes any kind: just above its soil, and with W their
## size. Their stems reach down into the soil.
const PLANTED: Dictionary[String, Array] = {
	"log_trough": [Vector4(-0.42, 0.36, 0.0, 0.8), Vector4(-0.14, 0.36, -0.03, 0.9), Vector4(0.15, 0.36, 0.02, 0.85), Vector4(0.43, 0.36, -0.01, 0.8)],
	"flower_basket": [Vector4(0.0, 1.0, 0.07, 0.7), Vector4(0.19, 1.0, 0.05, 0.66), Vector4(0.1, 1.0, -0.11, 0.72)],
	"pedestal_urn": [Vector4(-0.12, 0.87, 0.07, 0.82), Vector4(0.12, 0.87, 0.06, 0.78), Vector4(0.0, 0.87, -0.12, 0.92)],
	"square_tub": [Vector4(-0.12, 0.52, 0.09, 0.85), Vector4(0.12, 0.52, 0.08, 0.8), Vector4(0.0, 0.52, -0.1, 1.0)],
	"rowboat_planter": [Vector4(-0.43, 0.38, 0.06, 0.85), Vector4(-0.2, 0.38, -0.1, 0.95), Vector4(-0.13, 0.38, 0.12, 0.8), Vector4(0.08, 0.38, -0.05, 0.95), Vector4(0.27, 0.38, 0.05, 0.8)],
	"pot_stand": [Vector4(0.12, 0.44, 0.22, 0.6), Vector4(-0.1, 0.72, -0.02, 0.64), Vector4(0.07, 0.96, -0.26, 0.6)],
	"stone_sink": [Vector4(-0.29, 0.56, 0.0, 0.82), Vector4(-0.03, 0.56, -0.05, 0.95), Vector4(0.24, 0.56, 0.02, 0.85)],
	"flower_box": [Vector4(-0.16, 0.18, 0.0, 0.52), Vector4(0.0, 0.18, -0.01, 0.58), Vector4(0.16, 0.18, 0.0, 0.52)],
}
const PORTRAITS: Dictionary[String, Texture2D] = {
	"zen_portrait": preload("res://assets/ui/portraits/zen.png"), "junior_portrait": preload("res://assets/ui/portraits/junior.png"),
	"clover_portrait": preload("res://assets/ui/portraits/clover.png"), "pebble_portrait": preload("res://assets/ui/portraits/pebble.png"),
	"hazel_portrait": preload("res://assets/ui/portraits/hazel.png"),
	"puddle_portrait": preload("res://assets/ui/portraits/puddle.png"),
}
## Where the bunches hang on a drying rack: on the top rail, and lower down at the front and back.
const HOOKS: Array[Vector3] = [Vector3(-0.38, 1.0, 0.0), Vector3(-0.13, 1.0, 0.0), Vector3(0.13, 1.0, 0.0), Vector3(0.38, 1.0, 0.0),
	Vector3(-0.26, 0.62, 0.135), Vector3(0.02, 0.62, 0.135), Vector3(0.28, 0.62, 0.135), Vector3(-0.14, 0.62, -0.135), Vector3(0.16, 0.62, -0.135)]
const CEDAR := Color("a8714a")
const BEE_HOTEL := preload("res://assets/models/structures/bee_hotel.glb")
const BUTTERFLY_DISH := preload("res://assets/models/structures/butterfly_dish.glb")
const TAP := preload("res://assets/models/structures/tap.glb")
const HOSE := preload("res://assets/models/structures/hose.glb")
const JOINT := preload("res://assets/models/structures/joint.glb")
const SPRINKLER := preload("res://assets/models/structures/sprinkler.glb")
const STAKE := preload("res://assets/models/structures/stake.glb")
const TRELLIS := preload("res://assets/models/structures/trellis.glb")
const FLOWER_NET := preload("res://assets/models/structures/flower_net.glb")
const CAGE := preload("res://assets/models/structures/cage.glb")
const RIB := preload("res://assets/models/structures/rib.glb")
const STEEL_CORNER := preload("res://assets/models/structures/steel_corner.glb")
const ROLL := preload("res://assets/models/structures/roll.glb")
const POST_CAP := preload("res://assets/models/structures/post_cap.glb")
const TRIM := preload("res://assets/models/structures/trim.glb")
const RAIL := preload("res://assets/models/structures/rail.glb")
const UPRIGHT := preload("res://assets/models/structures/upright.glb")
const FINIAL := preload("res://assets/models/structures/finial.glb")
const CREST := preload("res://assets/models/structures/crest.glb")
const SOCKET := preload("res://assets/models/structures/socket.glb")
const STOVE := preload("res://assets/models/structures/stove.glb")
const PAVING := {
	"brick": preload("res://assets/models/landscape/brick.glb"),
	"gravel": preload("res://assets/models/landscape/gravel.glb"),
	"bark": preload("res://assets/models/landscape/bark.glb"),
	"flagstones": preload("res://assets/models/landscape/flagstones.glb"),
	"clay_tiles": preload("res://assets/models/landscape/clay_tiles.glb"),
	"boardwalk": preload("res://assets/models/landscape/boardwalk.glb"),
	"shell_path": preload("res://assets/models/landscape/shell_path.glb"),
	"mossy_stones": preload("res://assets/models/landscape/mossy_stones.glb"),
	"cobbles": preload("res://assets/models/landscape/cobbles.glb"),
}
## These run on from square to square, so they all lie the same way.
const IN_ROWS: Array[String] = ["brick", "clay_tiles", "cobbles", "mossy_stones", "boardwalk"]
const LANDSCAPE := preload("res://shaders/landscape.gdshader")
static var _path_finish: ShaderMaterial
const STEPS := [
	preload("res://assets/models/scenery/step.glb"),
	preload("res://assets/models/scenery/step_1.glb"),
	preload("res://assets/models/scenery/step_2.glb"),
	preload("res://assets/models/scenery/step_3.glb"),
	preload("res://assets/models/scenery/step_4.glb"),
	preload("res://assets/models/scenery/step_5.glb"),
	preload("res://assets/models/scenery/step_6.glb"),
	preload("res://assets/models/scenery/step_7.glb"),
]
const FLAGSTONE := preload("res://shaders/flagstone.gdshader")
static var _stone_finish: ShaderMaterial
const BANK := preload("res://assets/models/scenery/bank.glb")
const PAINTED := preload("res://shaders/structures.gdshader")
static var _finish: ShaderMaterial
## Covers stand at least this high, and higher over tall plants.
const LOWEST_COVER := 2.6
const SUPPORT_HEIGHTS: Dictionary[String, float] = {"trellis": 4.1, "stake": 8.0, "cage": 6.6, "flower_net": 2.2}
const ARCH_STEPS := 56
const FRAME_OFFSET := 0.16
const CLOTHS := {
	"hail_net": Color(0.93, 0.95, 0.93, 0.55), "frost_cloth": Color(0.97, 0.97, 1.0, 0.5),
	"shade_cloth": Color(0.23, 0.43, 0.34, 0.66), "glasshouse": Color(0.56, 0.86, 0.88, 0.26),
}
const CLOTH_SHADER := preload("res://shaders/cloth.gdshader")

static var _cache: Dictionary[String, ArrayMesh] = {}

static var _glasses: Dictionary[String, ShaderMaterial] = {}


## "top" is how high a cover stands above the lawn. "joins" lists the sides a hose runs on to.
static func create(kind: PieceKind, size: Vector2i, top := LOWEST_COVER,
		joins: Array[Vector2i] = [], square := Vector2i.ZERO) -> Node3D:
	if kind.id == "stones":
		return _stepping_stone(square)
	if kind.id in PAVING:
		return _paving(kind, square, joins)
	var model := Node3D.new()
	var key := "%s %s %.1f %s" % [kind.id, size, top, joins]
	if not _cache.has(key):
		_cache[key] = _draw(kind, size, top, joins)
	var visual := MeshInstance3D.new()
	visual.mesh = _cache[key]
	if kind.id in ["basic_bed", "raised_bed"]:
		visual.set_instance_shader_parameter("wood_half", Vector2(size) * MapData.SQUARE * 0.5)
	else:
		visual.material_override = painted_finish()
	# Tall parts thin out while building, so they never hide the plan.
	visual.set_instance_shader_parameter("thins_out", 1.0)
	model.add_child(visual)
	# Drawn by the plants' own shader, so they sway and color like the ones in the beds.
	if kind.base == "drying_rack" and kind.filling != "":
		for i in HOOKS.size():
			var bunch := MeshInstance3D.new()
			bunch.mesh = PlantShapes.bunch(Species.find(kind.filling))
			bunch.position = HOOKS[i]
			bunch.rotation.y = i * 2.4
			bunch.scale = Vector3.ONE * (1.0 if HOOKS[i].y > 0.9 else 0.88)
			model.add_child(bunch)
	elif kind.base == "pressed_bloom":
		var flower := MeshInstance3D.new()
		flower.mesh = PlantShapes.pressed(kind.filling if kind.filling != "" else "pansy")
		var bounds := flower.mesh.get_aabb()
		var fit := 0.38 / maxf(bounds.size.x, bounds.size.y)
		flower.scale = Vector3(fit, fit, 0.024 / maxf(bounds.size.z, 0.01))
		flower.position = Vector3(0, 0.486, 0.041) - bounds.get_center() * flower.scale
		model.add_child(flower)
	elif PORTRAITS.has(kind.id):
		var canvas := MeshInstance3D.new()
		canvas.mesh = QuadMesh.new()
		canvas.mesh.size = Vector2(0.42, 0.49)
		canvas.position = Vector3(0, 0.4, 0.012)
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = PORTRAITS[kind.id]
		paint.roughness = 1.0
		canvas.material_override = paint
		model.add_child(canvas)
	elif kind.base in ["thimble_planter", "teacup_garden"]:
		var tiny := MeshInstance3D.new()
		tiny.mesh = PlantShapes.posy(Species.find(kind.filling if kind.filling != "" else "pansy"))
		tiny.position.y = 0.32
		tiny.scale = Vector3.ONE * (0.56 if kind.base == "thimble_planter" else 0.72)
		model.add_child(tiny)
	elif PLANTED.has(kind.base):
		var posy := PlantShapes.posy(Species.find(kind.filling if kind.filling != "" else "pansy"))
		for i in PLANTED[kind.base].size():
			var at: Vector4 = PLANTED[kind.base][i]
			var flowers := MeshInstance3D.new()
			flowers.mesh = posy
			flowers.position = Vector3(at.x, at.y, at.z)
			flowers.rotation.y = i * 2.2
			flowers.scale = Vector3.ONE * at.w
			model.add_child(flowers)
	elif kind.filling != "":
		var stems := MeshInstance3D.new()
		stems.mesh = PlantShapes.posy(Species.find(kind.filling))
		stems.position.y = VASE_NECK
		model.add_child(stems)
	if kind.layer == PieceKind.Layer.COVER:
		model.add_child(_make_cloth(kind, size, top))
	elif Building.is_one(kind):
		model.add_child(Building.create(kind))
	return model


## A decoration or wildlife home as DecorSpots describes it, with its foot at the origin.
static func create_free(piece: Dictionary) -> Node3D:
	var kind := PieceKind.find(piece["kind"])
	if not piece.has("length"):
		return create(kind, kind.size, LOWEST_COVER, DecorSpots.sides_of(piece))
	var length := snappedf(piece["length"], 0.02)
	var key := "%s %.2f" % [kind.id, length]
	if not _cache.has(key):
		_cache[key] = ArrayMesh.new() if kind.id == DecorSpots.CHANNEL else _fence_run(kind.id, length) if RUNS.has(kind.id) else _fence_panel(length)
	var model := Node3D.new()
	var visual := Paint.part(model, _cache[key], Color.WHITE)
	visual.material_override = painted_finish()
	visual.set_instance_shader_parameter("thins_out", 1.0)
	return model


## Gives a finished piece and its moving parts a coat of paint, or takes it off for a clear color.
static func coat(node: Node, color: Color) -> void:
	for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		part.set_instance_shader_parameter("coat", color)


## The flames of something in FIRES. Their sizes stay with them, because flames flicker.
## Flames glow in the colors they are painted in. Each caller sets "glow_strength" on its own copy.
static func fire_finish() -> ShaderMaterial:
	var finish: ShaderMaterial = Paint.toon(Color.WHITE, Color.WHITE).duplicate()
	finish.set_shader_parameter("painted_glow", true)
	return finish


static func add_flames(node: Node3D, kind_id: String, finish: Material) -> Node3D:
	var fire := Node3D.new()
	node.add_child(fire)
	for at: Vector4 in FIRES[kind_id]:
		var flame := Paint.part(fire, GardenKit.mesh(HEARTH_FLAME if kind_id == WinterEvening.HEARTH else CANDLE_FLAME if kind_id in CANDLES else FLAME), Color.WHITE, Vector3(at.x, at.y, at.z))
		flame.scale = Vector3.ONE * at.w
		flame.set_meta(&"size", at.w)
		flame.material_override = finish
	return fire


static func flicker(fire: Node3D, time: float) -> void:
	for flame: Node3D in fire.get_children():
		var beat := time + 1.3 * flame.get_index()
		flame.scale = Vector3(1.0, 1.0 + 0.1 * sin(beat * 7.0) + 0.06 * sin(beat * 12.3), 1.0) * float(flame.get_meta(&"size"))
		flame.rotation.y = 0.25 * sin(beat * 1.7)


## What shines in a piece from PANES. Every kind has one finish for all of its pieces.
static func glass_of(kind_id: String) -> ShaderMaterial:
	if not _glasses.has(kind_id):
		_glasses[kind_id] = Paint.toon(GLASS_COLORS.get(kind_id, Color("ffd288")), GLASS_LIGHT.get(kind_id, Palette.BUTTER)).duplicate()
	return _glasses[kind_id]


## Lights all of them, from 0 by day to 1 at night.
static func light_glass(night: float) -> void:
	for kind_id: String in PANES.keys() + [SetDecor.HOME, "snow_lantern"]:
		glass_of(kind_id).set_shader_parameter("glow_strength", night * GLASS_GLOW.get(kind_id, 1.65))


## The glowing glass or wax of something in PANES, as long as its panel.
static func add_glass(node: Node3D, piece: Dictionary) -> MeshInstance3D:
	var pane := Paint.part(node, GardenKit.mesh(PANES[piece["kind"]]), Color.WHITE)
	if piece["kind"] == "shepherd_lantern":
		pane.position = CROOK
		pane.add_to_group(&"swaying_glass")
	pane.scale.x = piece.get("length", DecorSpots.PANEL) / DecorSpots.PANEL
	pane.material_override = glass_of(piece["kind"])
	return pane


## Posts at both ends and in the middle, so panels meet in a post at any angle.
static func _fence_panel(length: float) -> ArrayMesh:
	var root := Node3D.new()
	for i in 3:
		_part(root, POST, Vector3.RIGHT * (i - 1) * length / 2.0)
	var stretch := length / DecorSpots.PANEL
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.scale.x = stretch
		half.position.x = side * length / 4.0
		root.add_child(half)
		_part(half, PICKETS)
	var mesh := Paint.fused(root)
	root.free()
	return mesh


## Stones or pinecones in a row. Each length stretches a little, so that they fill the panel.
static func _fence_run(kind_id: String, length: float) -> ArrayMesh:
	var root := Node3D.new()
	var count := maxi(roundi(length / RUNS[kind_id]), 1)
	for i in count:
		var part := Node3D.new()
		part.scale.x = length / count / RUNS[kind_id]
		part.position.x = (i + 0.5) * length / count - length / 2.0
		root.add_child(part)
		_part(part, load(MADE % ("%s_%d" % [kind_id, i % 2])))
	var mesh := Paint.fused(root)
	root.free()
	return mesh


## The painted wood, stone and clay that most models here share.
static func painted_finish() -> ShaderMaterial:
	if not _finish:
		_finish = ShaderMaterial.new()
		_finish.shader = PAINTED
	return _finish


static func _draw(kind: PieceKind, size: Vector2i, top: float, joins: Array[Vector2i]) -> ArrayMesh:
	# Each prize is already one mesh. Keep the UVs used for its painted face.
	if PRIZE_MODELS.has(kind.id):
		return GardenKit.mesh(PRIZE_MODELS[kind.id]) as ArrayMesh
	if RUNS.has(kind.id):
		return _fence_run(kind.id, DecorSpots.PANEL)
	if kind.base in PLAIN:
		return GardenKit.mesh(load(MADE % kind.base)) as ArrayMesh
	if CRAFTED.has(kind.id):
		return GardenKit.mesh(CRAFTED[kind.id]) as ArrayMesh
	var root := Node3D.new()
	var half := Vector2(size) * MapData.SQUARE / 2.0
	match kind.id:
		"basic_bed":
			_add_planks(root, half, kind.rim, 2, Palette.HONEY_OAK, Palette.DARK_OAK)
		"raised_bed":
			_add_planks(root, half, kind.rim, 3, CEDAR, CEDAR.darkened(0.25))
		"log_bed", "woven_bed", "stone_bed":
			_add_sides(root, half, kind.id)
		"metal_bed":
			_add_steel(root, half, kind.rim)
		"pond":
			_add_pond_edge(root, half)
		"flower_net":
			_part(root, FLOWER_NET)
		"glasshouse":
			_add_glasshouse(root, half, size, top)
		"birdhouse":
			_part(root, preload("res://assets/models/structures/birdhouse.glb"))
		"ladybug_logs":
			_part(root, preload("res://assets/models/structures/ladybug_logs.glb"))
		"picket_fence":
			_part(root, POST)
			for side: Vector2i in (joins if not joins.is_empty() else [Vector2i.LEFT, Vector2i.RIGHT]):
				# Keep the pickets on the same side of both halves of a rail.
				var offset := Vector3(side.x, 0, side.y) * 0.44
				_part(root, PICKETS, offset, Vector3(0, 0 if side.x else -90, 0))
		"bench":
			_part(root, preload("res://assets/models/structures/bench.glb"))
		"rose_arch":
			_part(root, preload("res://assets/models/structures/rose_arch.glb"))
		"flower_sign":
			_part(root, preload("res://assets/models/structures/flower_sign.glb"))
		"beehive":
			_part(root, preload("res://assets/models/structures/beehive.glb"))
		"sanctuary":
			_part(root, preload("res://assets/models/structures/sanctuary.glb"))
		"moon_lamp":
			_part(root, preload("res://assets/models/structures/moon_lamp.glb"))
		"glow_post":
			_part(root, preload("res://assets/models/structures/glow_post.glb"))
		"bee_hotel":
			_part(root, BEE_HOTEL)
		"butterfly_dish":
			_part(root, BUTTERFLY_DISH)
		"tap":
			_part(root, TAP)
			_add_hose(root, joins)
		"hose":
			var straight: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT]
			_add_hose(root, joins if not joins.is_empty() else straight)
		"sprinkler":
			_part(root, SPRINKLER, Vector3.ZERO, Vector3(0.0, -24.0, 0.0))
			_add_hose(root, joins)
		"trellis":
			_part(root, TRELLIS)
		"stake":
			_part(root, STAKE)
		"cage":
			_part(root, CAGE)
		_:
			if kind.layer == PieceKind.Layer.COVER:
				_add_hoops(root, half, size, top)
	var mesh := Paint.fused(root)
	root.free()
	return mesh


static func _add_planks(root: Node3D, half: Vector2, rim: float, layers: int, color: Color, post: Color) -> void:
	var edge := half + Vector2.ONE * BOARD / 2.0
	var thickness := rim / layers
	for side: float in [-1.0, 1.0]:
		for layer in layers:
			var height := thickness * (layer + 0.5)
			var tone := color.darkened(0.08 * ((layer + 1) % 2))
			var board := GardenKit.mesh(GardenKit.BOARD)
			var turn := 180.0 * (layer % 2)
			Paint.part(root, board, tone, Vector3(0, height, edge.y * side),
				Vector3(0, turn, 0), Vector3(edge.x * 2.0, thickness * 1.09, BOARD))
			Paint.part(root, board, tone, Vector3(edge.x * side, height, 0),
				Vector3(0, turn + 90, 0), Vector3(edge.y * 2.0, thickness * 1.09, BOARD))
		# Brace long boards at pairs of planting squares. Fuse the posts
		# with the rails so they add no separate draw calls or collisions.
		for axis in 2:
			var spans := ceili(snappedf(half[axis] / MapData.SQUARE, 0.5))
			for joint in range(1, spans):
				var at := Vector3(0, rim * 0.5, 0)
				at[2 * axis] = lerpf(-half[axis], half[axis], float(joint) / spans)
				at[2 - 2 * axis] = edge[1 - axis] * side
				Paint.part(root, GardenKit.mesh(GardenKit.POST), color,
					at, Vector3(0, 90 * axis, 0), Vector3(0.23, rim + 0.085, 0.23))
		for end: float in [-1.0, 1.0]:
			_part(root, POST_CAP, Vector3(edge.x * side, rim + 0.125, edge.y * end))
			var turn := rad_to_deg(atan2(side, end)) - 45.0 + 3.0 * side
			Paint.part(root, GardenKit.mesh(GardenKit.POST), post.lightened(0.12),
				Vector3(edge.x * side, (rim + 0.1) / 2.0, edge.y * end),
				Vector3(0, turn, 0), Vector3(0.32, rim + 0.16, 0.32))


## Beds whose sides are modeled one square at a time, in two sorts that take turns, with a corner.
static func _add_sides(root: Node3D, half: Vector2, id: String) -> void:
	var edge := half + Vector2.ONE * BOARD / 2.0
	for axis in 2:
		var count := roundi(half[axis] * 2.0 / MapData.SQUARE)
		for side: float in [-1.0, 1.0]:
			for i in count:
				var at := Vector3.ZERO
				at[2 * axis] = (i + 0.5) * MapData.SQUARE - half[axis]
				at[2 - 2 * axis] = edge[1 - axis] * side
				var turn := (0.0 if side > 0.0 else 180.0) + 90.0 * axis
				_part(root, load(MADE % ("%s_%d" % [id, (i + axis + int(side > 0.0)) % 2])), at, Vector3(0, turn, 0))
	for corner in 4:
		var at := Vector3(edge.x if corner in [0, 1] else -edge.x, 0, edge.y if corner in [0, 3] else -edge.y)
		_part(root, load(MADE % (id + "_corner")), at, Vector3(0, 90.0 * corner, 0))


static func _part(root: Node3D, scene: PackedScene, at := Vector3.ZERO,
		turn := Vector3.ZERO, stretch := Vector3.ONE) -> void:
	Paint.part(root, GardenKit.mesh(scene), Color.WHITE, at, turn, stretch)


## A unit moulding between two points, including pitched rafters.
static func _rail(root: Node3D, start: Vector3, end: Vector3, width := 1.0, profile := RAIL) -> void:
	var span := end - start
	var rail := Paint.part(root, GardenKit.mesh(profile), Color.WHITE, (start + end) * 0.5)
	rail.quaternion = Quaternion(Vector3.RIGHT, span.normalized())
	rail.scale = Vector3(span.length(), width, width)


static func _add_steel(root: Node3D, half: Vector2, rim: float) -> void:
	var edge := half + Vector2.ONE * BOARD / 2.0
	for axis in 2:
		var turn := Vector3(0.0, 90.0 * axis, 0.0)
		var along := Vector3.RIGHT if axis == 0 else Vector3.BACK
		var across := Vector3.BACK if axis == 0 else Vector3.RIGHT
		var length := edge[axis] * 2.0
		var count := roundi(length / 0.21)
		var pitch := length / count
		for side: float in [-1.0, 1.0]:
			var center := across * side * edge[1 - axis]
			for i in count:
				var at := center + along * (pitch * (i + 0.5) - length / 2.0)
				_part(root, RIB, at, turn, Vector3(pitch, rim, 1.0))
			_part(root, ROLL, center + Vector3.UP * rim, turn, Vector3(length, 1.0, 1.0))
			_part(root, STEEL_CORNER, Vector3(side * edge.x, 0.0, edge.y * (1.0 if axis == 0 else -1.0)), Vector3.ZERO, Vector3(1.0, rim, 1.0))


static func _add_pond_edge(root: Node3D, half: Vector2) -> void:
	var edge := half + Vector2.ONE * 0.12
	for axis in 2:
		var along := Vector3.RIGHT if axis == 0 else Vector3.BACK
		var across := Vector3.BACK if axis == 0 else Vector3.RIGHT
		var count := roundi(2.0 * edge[axis] / 0.62)
		for side: float in [-1.0, 1.0]:
			# Walk the perimeter, sharing the end of each span with the next.
			var start := -side if axis == 0 else side
			for i in count:
				var at := across * side * edge[1 - axis]
				at += along * lerpf(start, -start, float(i) / count) * edge[axis]
				_part(root, BANK, at + Vector3.UP * 0.15, Vector3(0.0, i * 47.0, 0.0),
					Vector3(0.81, 0.62 + 0.079 * (i % 3), 0.74))


static func _add_glasshouse(root: Node3D, half: Vector2, size: Vector2i, top: float) -> void:
	var eave := glass_eave(top)
	var edge := half + Vector2.ONE * FRAME_OFFSET
	for i in size.x + 1:
		var x := lerpf(-edge.x, edge.x, float(i) / size.x)
		for side: float in [-1.0, 1.0]:
			var foot := Vector3(x, 0.0, side * edge.y)
			_part(root, UPRIGHT, foot, Vector3.ZERO, Vector3(1.0, eave, 1.0))
			_rail(root, foot + Vector3.UP * eave, Vector3(x, top, 0.0))
	for side: float in [-1.0, 1.0]:
		var x := edge.x * side
		var z := edge.y * side
		for level: float in [0.08, eave * 0.5, eave]:
			_rail(root, Vector3(-edge.x, level, z), Vector3(edge.x, level, z), 1.0, TRIM if level == eave else RAIL)
			_rail(root, Vector3(x, level, -edge.y), Vector3(x, level, edge.y), 1.0, TRIM if level == eave else RAIL)
		_rail(root, Vector3(x, 0.0, 0.0), Vector3(x, top, 0.0))
		_part(root, FINIAL, Vector3(x, top, 0.0))
		_part(root, CREST, Vector3(x + side * 0.076, top - 0.17, 0.0), Vector3(0.0, 90.0 * side, 0.0))
		for corner: float in [-1.0, 1.0]:
			var joint := Vector3(x, eave, edge.y * corner)
			_rail(root, joint - Vector3.UP * 0.42, joint - Vector3.RIGHT * side * 0.42, 0.74)
			_rail(root, joint - Vector3.UP * 0.42, joint - Vector3.BACK * corner * 0.42, 0.74)
	_rail(root, Vector3(-edge.x - 0.1, top, 0.0), Vector3(edge.x + 0.1, top, 0.0), 1.45, TRIM)
	_part(root, STOVE, Vector3(edge.x + 0.34, 0.0, -0.49), Vector3(0.0, 90.0, 0.0))


## How high the walls of a glasshouse stand before the roof begins.
static func glass_eave(top: float) -> float:
	return top * 0.72


## The panes of a glasshouse: four walls, two gables and a roof.
static func _make_glass(half: Vector2, top: float) -> MeshInstance3D:
	var edge := half + Vector2.ONE * (FRAME_OFFSET + 0.025)
	var eave := glass_eave(top)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces: Array[PackedVector3Array] = []
	for side: float in [-1.0, 1.0]:
		var z := edge.y * side
		var x := edge.x * side
		faces.append([Vector3(-edge.x, 0.0, z), Vector3(edge.x, 0.0, z), Vector3(edge.x, eave, z), Vector3(-edge.x, eave, z)])
		faces.append([Vector3(-edge.x, eave, z), Vector3(edge.x, eave, z), Vector3(edge.x, top, 0.0), Vector3(-edge.x, top, 0.0)])
		faces.append([Vector3(x, 0.0, -edge.y), Vector3(x, 0.0, edge.y), Vector3(x, eave, edge.y), Vector3(x, eave, -edge.y)])
		faces.append([Vector3(x, eave, -edge.y), Vector3(x, eave, edge.y), Vector3(x, top, 0.0)])
	_add_faces(surface, faces)
	var glass := MeshInstance3D.new()
	glass.mesh = surface.commit()
	return glass


static func _add_faces(surface: SurfaceTool, faces: Array[PackedVector3Array]) -> void:
	for face in faces:
		surface.set_normal((face[1] - face[0]).cross(face[2] - face[0]).normalized())
		for i in range(1, face.size() - 1):
			for corner: int in [0, i, i + 1]:
				surface.set_uv(Vector2(face[corner].x + face[corner].z, face[corner].y))
				surface.add_vertex(face[corner])


## Sheets of the same glass for a greenhouse, with a finish of their own. "rail" is how high up the
## bar between two rows of panes runs.
static func panes(faces: Array[PackedVector3Array], rail: float) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_faces(surface, faces)
	var glass := MeshInstance3D.new()
	glass.mesh = surface.commit()
	glass.material_override = ShaderMaterial.new()
	glass.material_override.shader = CLOTH_SHADER
	glass.material_override.set_shader_parameter("color", CLOTHS["glasshouse"])
	glass.material_override.set_shader_parameter("glass", true)
	glass.material_override.set_shader_parameter("is_net", false)
	glass.material_override.set_shader_parameter("eave", rail)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return glass


static func path_finish() -> ShaderMaterial:
	if not _path_finish:
		_path_finish = ShaderMaterial.new()
		_path_finish.shader = LANDSCAPE
	return _path_finish


static func loose_turn(square: Vector2i) -> float:
	return (hash(square) % 4) * PI * 0.5


## Boards lie across the way that the path runs, which "joins" says.
static func paving_turn(kind: PieceKind, square: Vector2i, joins: Array[Vector2i]) -> float:
	if kind.id == "boardwalk":
		return 0.0 if Vector2i.DOWN in joins else PI / 2.0
	return 0.0 if kind.id in IN_ROWS else loose_turn(square)


static func _paving(kind: PieceKind, square: Vector2i, joins: Array[Vector2i]) -> Node3D:
	var model := Node3D.new()
	var detail := MeshInstance3D.new()
	detail.mesh = GardenKit.mesh(PAVING[kind.id])
	detail.material_override = path_finish()
	detail.set_instance_shader_parameter("paving", float(kind.paving))
	detail.set_instance_shader_parameter("thins_out", 1.0)
	# Keep the running bond aligned across adjacent squares.
	detail.rotation.y = paving_turn(kind, square, joins)
	detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	detail.visibility_range_end = 26.0 if kind.paving in [2, 3, 4, 8] else 44.0
	model.add_child(detail)
	return model


static func stone_finish() -> ShaderMaterial:
	if not _stone_finish:
		_stone_finish = ShaderMaterial.new()
		_stone_finish.shader = FLAGSTONE
	return _stone_finish


# A stable choice per square, independent of build order and save/load.
# Keep the original mesh so the shader has the worn edge and turf UVs.
static func _stepping_stone(square: Vector2i) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(square)
	var model := Node3D.new()
	var slab := MeshInstance3D.new()
	slab.mesh = GardenKit.mesh(STEPS[rng.randi_range(0, STEPS.size() - 1)])
	slab.material_override = stone_finish()
	slab.set_instance_shader_parameter("thins_out", 1.0)
	slab.set_instance_shader_parameter("in_lawn", 1.0)
	slab.rotation.y = rng.randf() * TAU
	slab.position = Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.08, 0.08))
	slab.scale = Vector3(rng.randf_range(0.95, 1.06), 1.0, rng.randf_range(0.95, 1.06))
	model.add_child(slab)
	return model


static func _add_hose(root: Node3D, joins: Array[Vector2i]) -> void:
	_part(root, JOINT)
	for side in joins:
		_part(root, HOSE, Vector3.ZERO, Vector3(0.0, rad_to_deg(atan2(side.x, side.y)), 0.0))


## Sweep a constant-width cane along the cloth profile. Scaling a fixed arch
## would stretch the cane when the cover grows taller to clear a support.
static func _hoop(half_width: float, top: float) -> ArrayMesh:
	const SIDES := 16
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for step in ARCH_STEPS + 1:
		var p := arch_point(float(step) / ARCH_STEPS, half_width, top)
		var before := arch_point(float(maxi(0, step - 1)) / ARCH_STEPS, half_width, top)
		var after := arch_point(float(mini(ARCH_STEPS, step + 1)) / ARCH_STEPS, half_width, top)
		var tangent := (after - before).normalized()
		var outward := Vector3(0, tangent.x, -tangent.y)
		for i in SIDES:
			var a := TAU * i / SIDES
			var normal := Vector3.RIGHT * cos(a) + outward * sin(a)
			surface.set_normal(normal)
			surface.set_color(Color("ebc887").darkened(0.14 * (1.0 - sin(a))))
			surface.add_vertex(Vector3(0, p.y, p.x) + normal * 0.047)
			if step > 0:
				var first := (step - 1) * SIDES
				var u := first + i
				var v := first + (i + 1) % SIDES
				for index: int in [u, u + SIDES, v, v, u + SIDES, v + SIDES]:
					surface.add_index(index)
	return surface.commit()


static func _bays(size: Vector2i) -> int:
	return maxi(1, size.x / 2)


static func _add_hoops(root: Node3D, half: Vector2, size: Vector2i, top: float) -> void:
	var count := _bays(size) + 1
	var hoop := _hoop(half.y, top)
	for i in count:
		var x := lerpf(-half.x, half.x, float(i) / (count - 1))
		Paint.part(root, hoop, Color.WHITE, Vector3(x, 0.0, 0.0))
		for side: float in [-1.0, 1.0]:
			_part(root, SOCKET, Vector3(x, 0.56, side * (half.y + 0.1)))
	for side: float in [-1.0, 1.0]:
		var z := (half.y + 0.1) * side
		_rail(root, Vector3(-half.x, 0.73, z), Vector3(half.x, 0.73, z), 0.68, TRIM)


## A point on the arch from one side of a bed (0) over the top to the other (1): x is across
## the bed and y is up. The sides rise straight before they curve over.
static func arch_point(share: float, half_width: float, top: float) -> Vector2:
	var angle := PI * lerpf(share, smoothstep(0.0, 1.0, share), 0.65)
	var bulge := pow(maxf(0.0, sin(angle)), 0.55)
	return Vector2(-cos(angle) * (half_width + 0.1), bulge * top)


static func _make_cloth(kind: PieceKind, size: Vector2i, top: float) -> MeshInstance3D:
	var half := Vector2(size) * MapData.SQUARE / 2.0
	var cloth := _make_glass(half, top) if kind.is_heated() else _make_hoop_cloth(half, top, _bays(size))
	var material := ShaderMaterial.new()
	material.shader = CLOTH_SHADER
	material.set_shader_parameter("color", CLOTHS[kind.id])
	material.set_shader_parameter("glass", kind.is_heated())
	material.set_shader_parameter("is_net", kind.id in ["hail_net", "shade_cloth"])
	material.set_shader_parameter("bay", half.x * 2.0 / _bays(size))
	material.set_shader_parameter("eave", glass_eave(top))
	cloth.material_override = material
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cloth


static func _make_hoop_cloth(half: Vector2, top: float, bays: int) -> MeshInstance3D:
	const DIVISIONS := 12
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns := bays * DIVISIONS + 1
	var span := half.x * 2.0 / bays
	var along := 0.0
	var previous := arch_point(0.0, half.y, top)
	for step in ARCH_STEPS + 1:
		var p := arch_point(float(step) / ARCH_STEPS, half.y, top)
		var following := arch_point(float(mini(step + 1, ARCH_STEPS)) / ARCH_STEPS, half.y, top)
		var tangent := (following - previous).normalized()
		var outward := Vector3(0.0, tangent.x, -tangent.y)
		along += previous.distance_to(p)
		previous = p
		# Wrap the outside of the cane. Ease the sag to zero at each sewn seam.
		var sag := 0.028 * span * outward.y
		for col in columns:
			var u := span * col / DIVISIONS
			var phase := TAU * col / DIVISIONS
			var offset := lerpf(0.023, 0.05, smoothstep(0.73, 0.96, p.y)) - sag * (1.0 - cos(phase)) * 0.5
			var slope := -PI * sag * sin(phase) / span
			surface.set_normal((outward - Vector3.RIGHT * slope).normalized())
			surface.set_uv(Vector2(u, along))
			surface.add_vertex(Vector3(u - half.x, p.y, p.x) + offset * outward)
			if step > 0 and col > 0:
				var a := (step - 1) * columns + col - 1
				for index: int in [a, a + 1, a + columns, a + 1, a + columns + 1, a + columns]:
					surface.add_index(index)
	var cloth := MeshInstance3D.new()
	cloth.mesh = surface.commit()
	return cloth
