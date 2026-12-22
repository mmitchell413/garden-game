class_name SeasonLook
extends RefCounted
## The colors of the land on each day of the year, and what trees and flowers are doing.
## Shared with the shaders as global values, so everything turns together.

## Day of the year, then meadow dark, meadow light and lawn.
const GRASS: Array[Array] = [
	[1, "6b914a", "9cb05c", "87ad59"],
	[24, "68954a", "9dbb5c", "84b257"],
	[44, "74924a", "b0b25e", "8cab58"],
	[57, "87904c", "beb064", "98a658"],
	[72, "8d864c", "bf9f5a", "9f9d58"],
	[86, "857d54", "ad9a68", "959262"],
	[104, "7f8258", "a59f6a", "8e9964"],
	[113, "6b914a", "9cb05c", "87ad59"],
]
## Day of the year, then autumn color, bare branches, blossom and meadow flowers (0 to 1).
const TREES: Array[Array] = [
	[1, 0.0, 0.0, 1.0, 1.0],
	[17, 0.0, 0.0, 1.0, 1.0],
	[25, 0.0, 0.0, 0.0, 1.0],
	[58, 0.0, 0.0, 0.0, 1.0],
	[68, 0.75, 0.0, 0.0, 0.55],
	[74, 1.0, 0.1, 0.0, 0.3],
	[85, 1.0, 1.0, 0.0, 0.0],
	[102, 0.0, 1.0, 0.0, 0.0],
	[106, 0.0, 1.0, 1.0, 0.0],
	[113, 0.0, 0.0, 1.0, 1.0],
]


## Keys are the names of the shaders' global values.
static func on(day: int) -> Dictionary:
	var day_of_year := (day - 1) % GardenCalendar.DAYS_PER_YEAR + 1
	# Some gardens have seasons of their own.
	var grass := _between(Place.here.land.get("grass", GRASS), day_of_year)
	var trees := _between(Place.here.land.get("seasons", TREES), day_of_year)
	return {
		"meadow_dark": _mix(grass, 1), "meadow_light": _mix(grass, 2), "lawn_color": _mix(grass, 3),
		"autumn": lerpf(trees[0][1], trees[1][1], trees[2]), "bare": lerpf(trees[0][2], trees[1][2], trees[2]),
		"blossom": lerpf(trees[0][3], trees[1][3], trees[2]), "bloom": lerpf(trees[0][4], trees[1][4], trees[2]),
	}


## The rows before and after a day, and how far between them it is.
static func _between(rows: Array, day_of_year: int) -> Array:
	var next := 1
	while next < rows.size() - 1 and rows[next][0] < day_of_year:
		next += 1
	return [rows[next - 1], rows[next], inverse_lerp(rows[next - 1][0], rows[next][0], day_of_year)]


static func _mix(rows: Array, column: int) -> Vector3:
	# Plain numbers, because the Compatibility renderer paints with sRGB values as they are.
	var color := Color(rows[0][column]).lerp(Color(rows[1][column]), rows[2])
	return Vector3(color.r, color.g, color.b)
