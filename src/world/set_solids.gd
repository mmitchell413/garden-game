class_name SetSolids
extends RefCounted
## Where gnomes bump into the pieces of the fairy garden and the other decoration sets, or can stand
## on them. Anything left out can be walked over, or hangs out of the way.

const BOXES: Dictionary[String, Array] = {
	"gnome_statue": [AABB(Vector3(-0.35, 0, -0.33), Vector3(0.7, 0.34, 0.66)), AABB(Vector3(-0.25, 0.3, -0.2), Vector3(0.58, 0.75, 0.46))],
	"stone_cat": [AABB(Vector3(-0.13, 0, -0.16), Vector3(0.28, 0.44, 0.32))],
	"carved_bear": [AABB(Vector3(-0.34, 0, -0.33), Vector3(0.68, 0.18, 0.7)), AABB(Vector3(-0.27, 0.15, -0.25), Vector3(0.54, 0.85, 0.6))],
	"driftwood_whale": [AABB(Vector3(-0.68, 0.34, -0.26), Vector3(1.4, 0.5, 0.52)), AABB(Vector3(0.18, 0, -0.06), Vector3(0.12, 0.4, 0.12)), AABB(Vector3(-0.26, 0, -0.06), Vector3(0.12, 0.4, 0.12))],
	"stone_crane": [AABB(Vector3(-0.3, 0, -0.24), Vector3(0.58, 0.16, 0.48)), AABB(Vector3(-0.15, 0.15, -0.28), Vector3(0.3, 1.2, 0.55))],
	"mountain_goat": [AABB(Vector3(-0.32, 0, -0.42), Vector3(0.66, 0.26, 0.8)), AABB(Vector3(-0.19, 0.25, -0.42), Vector3(0.38, 1.1, 0.9))],
	"plant_marker": [AABB(Vector3(-0.15, 0, -0.04), Vector3(0.3, 0.6, 0.08))],
	"fingerpost": [AABB(Vector3(-0.1, 0, -0.1), Vector3(0.2, 2.0, 0.2))],
	"chalkboard": [AABB(Vector3(-0.31, 0, -0.24), Vector3(0.62, 1.05, 0.44))],
	"hanging_sign": [AABB(Vector3(-0.42, 0, -0.07), Vector3(0.13, 1.7, 0.14))],
	"egg_tree": [AABB(Vector3(-0.19, 0, -0.19), Vector3(0.38, 0.6, 0.38))],
	"kite": [AABB(Vector3(-0.12, 0, -0.1), Vector3(0.24, 0.66, 0.2))],
	"lemonade_stand": [
		AABB(Vector3(-0.83, 0, -0.3), Vector3(1.66, 0.84, 0.66)),
		AABB(Vector3(-0.78, 0, 0.2), Vector3(0.1, 2.4, 0.1)), AABB(Vector3(0.68, 0, 0.2), Vector3(0.1, 2.4, 0.1)),
		AABB(Vector3(-0.78, 0, -0.3), Vector3(0.1, 2.4, 0.1)), AABB(Vector3(0.68, 0, -0.3), Vector3(0.1, 2.4, 0.1))],
	"corn_stook": [AABB(Vector3(-0.24, 0, -0.24), Vector3(0.48, 1.15, 0.48)), AABB(Vector3(0.2, 0, 0.1), Vector3(0.32, 0.26, 0.32)), AABB(Vector3(-0.45, 0, 0.2), Vector3(0.25, 0.2, 0.25))],
	"harvest_cart": [
		AABB(Vector3(-0.81, 0, -0.44), Vector3(1.1, 0.72, 0.88)),
		AABB(Vector3(0.25, 0.36, -0.27), Vector3(0.62, 0.2, 0.08)), AABB(Vector3(0.25, 0.36, 0.19), Vector3(0.62, 0.2, 0.08))],
	"trimmed_fir": [AABB(Vector3(-0.36, 0, -0.36), Vector3(0.72, 1.0, 0.72)), AABB(Vector3(-0.2, 1.0, -0.2), Vector3(0.4, 0.8, 0.4))],
	"winter_sled": [AABB(Vector3(-0.25, 0, -0.56), Vector3(0.5, 0.29, 1.1)), AABB(Vector3(-0.2, 0.28, -0.48), Vector3(0.4, 0.14, 0.26))],
	"tiered_fountain": [
		AABB(Vector3(-0.88, 0, -0.4), Vector3(1.76, 0.34, 0.8)),
		AABB(Vector3(-0.4, 0, -0.88), Vector3(0.8, 0.34, 1.76)),
		AABB(Vector3(-0.68, 0, -0.68), Vector3(1.36, 0.34, 1.36)),
		AABB(Vector3(-0.38, 0.3, -0.38), Vector3(0.76, 1.1, 0.76))],
	"reflecting_pool": [
		AABB(Vector3(-1.23, 0, -0.58), Vector3(2.46, 0.15, 0.15)), AABB(Vector3(-1.23, 0, 0.43), Vector3(2.46, 0.15, 0.15)),
		AABB(Vector3(-1.23, 0, -0.43), Vector3(0.15, 0.15, 0.86)), AABB(Vector3(1.08, 0, -0.43), Vector3(0.15, 0.15, 0.86))],
	"lily_tub": [AABB(Vector3(-0.4, 0, -0.4), Vector3(0.8, 0.43, 0.8))],
	"hand_pump": [
		AABB(Vector3(-0.66, 0, -0.14), Vector3(0.28, 1.35, 0.28)),
		AABB(Vector3(-0.32, 0, -0.24), Vector3(1.18, 0.44, 0.48))],
	"clam_fountain": [
		AABB(Vector3(-0.44, 0, -0.38), Vector3(0.88, 0.4, 0.78)),
		AABB(Vector3(-0.36, 0.3, -0.5), Vector3(0.72, 0.55, 0.26))],
	"spout_basin": [
		AABB(Vector3(-0.2, 0, -0.25), Vector3(0.6, 0.4, 0.6)),
		AABB(Vector3(-0.46, 0, -0.14), Vector3(0.16, 1.0, 0.16))],
	"log_spring": [
		AABB(Vector3(-0.9, 0, -0.12), Vector3(0.24, 1.3, 0.24)),
		AABB(Vector3(-0.68, 0, -0.23), Vector3(1.48, 0.48, 0.46))],
	"little_waterfall": [
		AABB(Vector3(-0.7, 0, -0.74), Vector3(1.4, 1.15, 0.5)),
		AABB(Vector3(-0.76, 0, -0.26), Vector3(1.52, 0.55, 0.36)),
		AABB(Vector3(-0.72, 0, 0.1), Vector3(1.44, 0.13, 0.6))],
	"log_trough": [AABB(Vector3(-0.67, 0, -0.24), Vector3(1.34, 0.42, 0.48))],
	"flower_basket": [
		AABB(Vector3(-0.42, 0, -0.06), Vector3(0.12, 1.8, 0.12)),
		AABB(Vector3(-0.17, 0.72, -0.27), Vector3(0.54, 0.3, 0.54))],
	"pedestal_urn": [
		AABB(Vector3(-0.25, 0, -0.25), Vector3(0.5, 0.5, 0.5)),
		AABB(Vector3(-0.31, 0.5, -0.31), Vector3(0.62, 0.38, 0.62))],
	"square_tub": [AABB(Vector3(-0.3, 0, -0.3), Vector3(0.6, 0.56, 0.6))],
	"rowboat_planter": [
		AABB(Vector3(-0.98, 0, -0.34), Vector3(1.6, 0.42, 0.68)),
		AABB(Vector3(0.62, 0, -0.18), Vector3(0.38, 0.55, 0.36))],
	"pot_stand": [
		AABB(Vector3(-0.31, 0, -0.4), Vector3(0.62, 0.95, 0.28)),
		AABB(Vector3(-0.31, 0, -0.14), Vector3(0.62, 0.68, 0.24)),
		AABB(Vector3(-0.31, 0, 0.1), Vector3(0.62, 0.42, 0.26))],
	"stone_sink": [AABB(Vector3(-0.51, 0, -0.29), Vector3(1.02, 0.56, 0.58))],
	"flower_box": [AABB(Vector3(-0.29, 0, -0.1), Vector3(0.58, 0.18, 0.2))],
	"toadstool_house": [
		AABB(Vector3(-0.28, 0, -0.28), Vector3(0.56, 0.54, 0.56)),
		AABB(Vector3(-0.39, 0.57, -0.4), Vector3(0.8, 0.36, 0.8))],
	"acorn_house": [
		AABB(Vector3(-0.25, 0, -0.25), Vector3(0.5, 0.54, 0.5)),
		AABB(Vector3(-0.29, 0.52, -0.29), Vector3(0.58, 0.32, 0.58)),
		AABB(Vector3(-0.11, 0, 0.27), Vector3(0.26, 0.34, 0.2))],
	"teapot_house": [
		AABB(Vector3(-0.34, 0, -0.32), Vector3(0.64, 0.58, 0.64)),
		AABB(Vector3(0.27, 0.15, -0.07), Vector3(0.2, 0.42, 0.14))],
	"birch_tower": [AABB(Vector3(-0.26, 0, -0.26), Vector3(0.52, 1.38, 0.52))],
	"root_door": [
		AABB(Vector3(-0.3, 0, -0.17), Vector3(0.6, 0.4, 0.28)),
		AABB(Vector3(-0.13, 0.37, -0.17), Vector3(0.26, 0.66, 0.16))],
	"stump_stair": [
		AABB(Vector3(-0.28, 0, -0.28), Vector3(0.56, 0.5, 0.56)),
		AABB(Vector3(-0.4, 0, -0.4), Vector3(0.8, 0.24, 0.8))],
	"snowdrop_lamps": [AABB(Vector3(-0.08, 0, -0.08), Vector3(0.16, 0.6, 0.16))],
	"firefly_jar": [AABB(Vector3(-0.27, 0, -0.21), Vector3(0.52, 0.36, 0.42))],
	"foxfire_log": [AABB(Vector3(-0.52, 0, -0.16), Vector3(1.04, 0.3, 0.32))],
	"twig_bridge": [AABB(Vector3(-0.4, 0, -0.15), Vector3(0.8, 0.16, 0.3))],
	"teacup_garden": [AABB(Vector3(-0.19, 0, -0.19), Vector3(0.38, 0.36, 0.38))],
	"fairy_table": [AABB(Vector3(-0.18, 0, -0.18), Vector3(0.36, 0.3, 0.36))],
	"wishing_branch": [
		AABB(Vector3(-0.165, 0, -0.165), Vector3(0.33, 0.26, 0.33)),
		AABB(Vector3(-0.06, 0.25, -0.06), Vector3(0.12, 0.9, 0.12))],
	"jar_garden": [AABB(Vector3(-0.16, 0, -0.16), Vector3(0.32, 0.54, 0.32))],
	"fairy_dollhouse": [
		AABB(Vector3(-0.41, 0, -0.21), Vector3(0.82, 0.64, 0.42)),
		AABB(Vector3(-0.25, 0.62, -0.21), Vector3(0.5, 0.36, 0.42))],
	"book_stairs": [AABB(Vector3(-0.27, 0, -0.12), Vector3(0.5, 0.4, 0.2))],
	"jetty": [
		AABB(Vector3(-0.55, 0.4, -0.72), Vector3(1.1, 0.1, 1.72)),
		AABB(Vector3(-0.33, 0, -0.99), Vector3(0.66, 0.25, 0.26)),
		AABB(Vector3(0.476, 0, 0.55), Vector3(0.1, 1.44, 0.1)),
		AABB(Vector3(-0.578, 0, 0.55), Vector3(0.1, 0.7, 0.1))],
	"driftwood_heron": [
		AABB(Vector3(-0.27, -0.005, -0.2), Vector3(0.54, 0.17, 0.4)),
		AABB(Vector3(-0.2, 0.15, -0.15), Vector3(0.4, 1.3, 0.3))],
	"boat_bowl": [AABB(Vector3(-0.25, 0, -0.25), Vector3(0.5, 0.14, 0.5))],
	"pond_steps": [AABB(Vector3(-0.29, 0, -0.29), Vector3(0.58, 0.42, 0.58))],
	"log_drum": [AABB(Vector3(-0.5, 0.04, -0.21), Vector3(1, 0.46, 0.42))],
	"gourd_rattles": [AABB(Vector3(-0.36, 0, -0.06), Vector3(0.12, 1.1, 0.12))],
	"reed_pipes": [
		AABB(Vector3(-0.375, 0.4, -0.11), Vector3(0.75, 0.8, 0.16)),
		AABB(Vector3(-0.18, 0, -0.25), Vector3(0.36, 0.4, 0.36))],
	"leaf_tent": [AABB(Vector3(-0.65, 0, -1.05), Vector3(1.3, 1.3, 0.1))],
	"camp_kettle": [
		AABB(Vector3(-0.26, 0, -0.26), Vector3(0.52, 0.16, 0.52)),
		AABB(Vector3(-0.23, 0, -0.23), Vector3(0.46, 1.1, 0.46))],
	"marshmallow_sticks": [AABB(Vector3(-0.175, 0, -0.175), Vector3(0.24, 0.28, 0.24))],
	"bucket_wheel": [
		AABB(Vector3(-0.4, 0, -0.38), Vector3(0.86, 0.14, 0.76)),
		AABB(Vector3(-0.345, 0.1, -0.225), Vector3(0.75, 1, 0.45)),
		AABB(Vector3(-0.515, 0, -0.14), Vector3(0.08, 1.3, 0.28))],
	"drip_cups": [
		AABB(Vector3(-0.02, -0.005, -0.21), Vector3(0.44, 0.11, 0.42)),
		AABB(Vector3(-0.24, 0, -0.04), Vector3(0.08, 1.5, 0.08))],
	"overflow_barrel": [AABB(Vector3(-0.31, 0, -0.31), Vector3(0.62, 0.9, 0.62))],
	"topiary_snail": [
		AABB(Vector3(-0.36, 0, -0.36), Vector3(0.72, 0.32, 0.72)),
		AABB(Vector3(-0.5, 0.305, -0.18), Vector3(1, 0.75, 0.36))],
	"topiary_hare": [AABB(Vector3(-0.275, 0, -0.33), Vector3(0.55, 1.3, 0.6))],
	"topiary_teapot": [
		AABB(Vector3(-0.36, 0, -0.36), Vector3(0.72, 0.28, 0.72)),
		AABB(Vector3(-0.4, 0.255, -0.39), Vector3(0.8, 0.85, 0.78))],
	"topiary_spiral": [AABB(Vector3(-0.3, 0, -0.3), Vector3(0.6, 1.6, 0.6))],
	"ribbon_pole": [AABB(Vector3(-0.08, 0, -0.08), Vector3(0.16, 2.4, 0.16))],
	"sprinkler_flower": [AABB(Vector3(-0.09, 0, -0.25), Vector3(0.18, 1, 0.3))],
	"snow_lantern": [AABB(Vector3(-0.33, 0, -0.32), Vector3(0.66, 0.07, 0.64))],
	"painting_easel": [
		AABB(Vector3(-0.425, 0.025, -0.16), Vector3(0.85, 1.45, 0.2)),
		AABB(Vector3(-0.075, 0, -0.49), Vector3(0.15, 0.8, 0.22))],
	"flower_press": [AABB(Vector3(-0.2, 0, -0.195), Vector3(0.4, 0.28, 0.39))],
	"mending_basket": [AABB(Vector3(-0.26, 0, -0.21), Vector3(0.52, 0.34, 0.42))],
	"model_cottage": [
		AABB(Vector3(-0.475, 0, -0.375), Vector3(0.95, 0.62, 0.75)),
		AABB(Vector3(-0.16, 0.62, -0.245), Vector3(0.5, 0.5, 0.4))],
	"potters_wheel": [
		AABB(Vector3(-0.47, 0, 0.305), Vector3(0.94, 0.45, 0.27)),
		AABB(Vector3(-0.44, 0, -0.45), Vector3(0.88, 0.6, 0.7)),
		AABB(Vector3(-0.47, 0, -0.575), Vector3(0.94, 1, 0.15))],
	"finds_case": [AABB(Vector3(-0.57, 0, -0.18), Vector3(1.14, 1.24, 0.36))],
	"record_stand": [AABB(Vector3(-0.25, 0, -0.25), Vector3(0.5, 0.62, 0.5))],
	"shell_tray": [AABB(Vector3(-0.25, 0, -0.18), Vector3(0.5, 0.07, 0.36))],
	"fiddle_stand": [AABB(Vector3(-0.19, 0, -0.19), Vector3(0.38, 1.04, 0.34))],
	"music_box": [AABB(Vector3(-0.14, 0, -0.165), Vector3(0.28, 0.32, 0.27))],
	"pump_organ": [
		AABB(Vector3(-0.625, 0, -0.54), Vector3(1.25, 1.24, 0.54)),
		AABB(Vector3(-0.6, 0.55, -0.06), Vector3(1.2, 0.26, 0.12)),
		AABB(Vector3(-0.18, 0, 0.18), Vector3(0.36, 0.45, 0.36))],
	"barrel_tub": [
		AABB(Vector3(-0.55, 0, -0.51), Vector3(1.1, 0.6, 0.08)),
		AABB(Vector3(-0.55, 0, 0.24), Vector3(1.1, 0.6, 0.08)),
		AABB(Vector3(-0.56, 0, -0.495), Vector3(0.08, 0.6, 0.8)),
		AABB(Vector3(0.48, 0, -0.495), Vector3(0.08, 0.6, 0.8)),
		AABB(Vector3(-0.37, 0, 0.305), Vector3(0.34, 0.2, 0.18)),
		AABB(Vector3(-0.5, 0, -0.445), Vector3(1, 0.16, 0.7))],
	"jug_basin": [AABB(Vector3(-0.18, 0, -0.18), Vector3(0.36, 0.3, 0.36))],
	"towel_stool": [AABB(Vector3(-0.2, 0, -0.19), Vector3(0.4, 0.6, 0.38))],
	"soap_dish": [AABB(Vector3(-0.15, 0, -0.09), Vector3(0.3, 0.08, 0.18))],
	"clay_oven": [
		AABB(Vector3(-0.515, 0, -0.44), Vector3(1.03, 0.58, 0.88)),
		AABB(Vector3(-0.42, 0.58, -0.405), Vector3(0.84, 0.44, 0.72)),
		AABB(Vector3(-0.07, 1, -0.13), Vector3(0.16, 0.36, 0.16))],
	"rolling_board": [AABB(Vector3(-0.295, 0, -0.21), Vector3(0.59, 0.08, 0.42))],
	"cooling_rack": [AABB(Vector3(-0.295, 0, -0.18), Vector3(0.59, 0.12, 0.36))],
	"cookie_crock": [AABB(Vector3(-0.16, 0, -0.16), Vector3(0.32, 0.4, 0.32))],
	"scratching_log": [
		AABB(Vector3(-0.14, -0.005, -0.14), Vector3(0.28, 1.15, 0.28)),
		AABB(Vector3(-0.3, 0, -0.27), Vector3(0.6, 0.06, 0.54))],
	"felt_moth": [
		AABB(Vector3(-0.16, 0, -0.23), Vector3(0.32, 0.13, 0.26)),
		AABB(Vector3(-0.03, 0.05, -0.16), Vector3(0.06, 1.2, 0.1))],
	"sunny_perch": [
		AABB(Vector3(-0.745, 0.005, -0.295), Vector3(1.2, 0.67, 0.57)),
		AABB(Vector3(0.468, 0, -0.185), Vector3(0.28, 0.3, 0.37))],
	"shepherd_lantern": [AABB(Vector3(-0.18, 0.0, -0.03), Vector3(0.06, 1.7, 0.06))],
	"crescent_lamp": [AABB(Vector3(-0.065, 0.0, -0.065), Vector3(0.13, 0.86, 0.13)), AABB(Vector3(-0.29, 0.88, -0.06), Vector3(0.58, 0.6, 0.12))],
	"sunflower_lamp": [AABB(Vector3(-0.035, 0.0, -0.15), Vector3(0.07, 1.36, 0.07)), AABB(Vector3(-0.22, 1.01, -0.03), Vector3(0.44, 0.44, 0.16))],
	"glowcaps": [AABB(Vector3(-0.3, 0.0, -0.25), Vector3(0.6, 0.12, 0.46)), AABB(Vector3(-0.13, 0.0, -0.18), Vector3(0.22, 0.54, 0.22))],
	"skep_lamp": [AABB(Vector3(-0.21, 0.0, -0.21), Vector3(0.42, 0.4, 0.42)), AABB(Vector3(-0.25, 0.39, -0.25), Vector3(0.5, 0.58, 0.5))],
	"acorn_lantern": [AABB(Vector3(-0.21, 0.0, -0.21), Vector3(0.42, 0.74, 0.42))],
	"can_lamp": [AABB(Vector3(-0.4, 0.0, -0.065), Vector3(0.09, 1.24, 0.09)), AABB(Vector3(0.145, 0.0, -0.13), Vector3(0.28, 0.09, 0.28)), AABB(Vector3(-0.29, 0.82, -0.12), Vector3(0.42, 0.32, 0.24))],
	"jar_tree": [AABB(Vector3(-0.065, 0.0, -0.065), Vector3(0.13, 0.9, 0.13)), AABB(Vector3(-0.26, 0.0, -0.26), Vector3(0.52, 0.08, 0.52))],
	"fern_light": [AABB(Vector3(-0.07, 0.0, -0.04), Vector3(0.14, 0.6, 0.08))],
	"lily_lamp": [AABB(Vector3(-0.15, -0.025, -0.15), Vector3(0.3, 0.45, 0.3))],
	"gnome_lamp": [AABB(Vector3(-0.2, 0.0, -0.21), Vector3(0.4, 0.54, 0.42)), AABB(Vector3(-0.1, 0.51, -0.1), Vector3(0.2, 0.42, 0.2))],
	"snail_lamp": [AABB(Vector3(-0.28, 0.0, -0.135), Vector3(0.46, 0.38, 0.27)), AABB(Vector3(0.17, 0.0, -0.07), Vector3(0.12, 0.4, 0.14))],
	"candle_stump": [AABB(Vector3(-0.21, 0.0, -0.21), Vector3(0.42, 0.3, 0.42)), AABB(Vector3(-0.14, 0.28, -0.12), Vector3(0.28, 0.2, 0.24))],
	"glow_arch": [AABB(Vector3(-0.81, 0.0, -0.15), Vector3(0.2, 1.5, 0.3)), AABB(Vector3(0.61, 0.0, -0.15), Vector3(0.2, 1.5, 0.3))],
	"dandelion_lamp": [AABB(Vector3(-0.04, 0.0, -0.04), Vector3(0.08, 1.0, 0.08)), AABB(Vector3(-0.168, 0.825, -0.16), Vector3(0.36, 0.36, 0.36))],
	"toadstool_lamp": [AABB(Vector3(-0.13, 0.0, -0.13), Vector3(0.26, 0.44, 0.26))],
	"patchwork_lamp": [AABB(Vector3(-0.05, 0.0, -0.05), Vector3(0.1, 1.0, 0.1)), AABB(Vector3(-0.22, 0.0, -0.22), Vector3(0.44, 0.18, 0.44)), AABB(Vector3(-0.26, 0.96, -0.26), Vector3(0.52, 0.5, 0.52))],
	"honey_lamp": [AABB(Vector3(-0.15, 0.0, -0.13), Vector3(0.24, 0.32, 0.24))]}
