class_name ToolModel
extends RefCounted
## Placeholder garden tools. Each is held at the origin with its working end towards -Z.

const HANDLE := Palette.HONEY_OAK
const BLADE := Palette.TIN


static func create(tool: Garden.Tool) -> Node3D:
	var model := Node3D.new()
	match tool:
		Garden.Tool.SHOVEL:
			_handle(model, 0.95, 0.03)
			Paint.part(model, Paint.rounded(Vector3(0.24, 0.045, 0.32), 0.45), BLADE, Vector3(0.0, 0.0, -0.82))
			Paint.part(model, Paint.rounded(Vector3(0.2, 0.055, 0.055), 0.4), HANDLE.darkened(0.15), Vector3(0.0, 0.0, 0.3))
		Garden.Tool.HOE:
			_handle(model, 1.05, 0.028)
			Paint.part(model, Paint.rounded(Vector3(0.28, 0.17, 0.035), 0.2), BLADE, Vector3(0.0, -0.09, -0.76), Vector3(-18.0, 0.0, 0.0))
		Garden.Tool.TROWEL:
			Paint.part(model, Paint.rounded(Vector3(0.065, 0.065, 0.2), 0.5), HANDLE, Vector3(0.0, 0.0, 0.0))
			Paint.part(model, Paint.tube(0.014, 0.014, 0.12, 8), BLADE, Vector3(0.0, 0.0, -0.14), Vector3(90.0, 0.0, 0.0))
			Paint.part(model, Paint.rounded(Vector3(0.13, 0.035, 0.25), 0.7), BLADE, Vector3(0.0, -0.01, -0.29))
		Garden.Tool.CAN:
			Paint.part(model, Paint.tube(0.15, 0.135, 0.24, 20), BLADE, Vector3(0.0, -0.18, -0.08))
			Paint.part(model, Paint.tube(0.158, 0.158, 0.03, 20), BLADE.darkened(0.12), Vector3(0.0, -0.29, -0.08))
			Paint.part(model, Paint.tube(0.034, 0.024, 0.36, 10), BLADE, Vector3(0.0, -0.13, -0.33), Vector3(-52.0, 0.0, 0.0))
			Paint.part(model, Paint.tube(0.03, 0.07, 0.07, 14), BLADE.darkened(0.12), Vector3(0.0, -0.01, -0.48), Vector3(-52.0, 0.0, 0.0))
			for i in 7:
				var angle := PI * i / 6.0
				Paint.part(model, Paint.ball(0.022), BLADE.darkened(0.12), Vector3(0.0, -0.07 + sin(angle) * 0.09, -0.08 + cos(angle) * 0.12))
		Garden.Tool.SHEARS:
			for side: float in [-1.0, 1.0]:
				Paint.part(model, Paint.rounded(Vector3(0.035, 0.04, 0.2), 0.5), Palette.BRICK_RED.darkened(0.1), Vector3(0.035 * side, 0.0, 0.0),
					Vector3(0.0, 14.0 * side, 0.0))
				Paint.part(model, Paint.rounded(Vector3(0.032, 0.018, 0.22), 0.6), BLADE, Vector3(-0.022 * side, 0.0, -0.18),
					Vector3(0.0, 9.0 * side, 0.0))
			Paint.part(model, Paint.ball(0.022), BLADE.darkened(0.2), Vector3(0.0, 0.0, -0.09))
		Garden.Tool.BASKET:
			Paint.part(model, Paint.lathe([Vector2(0.0, -0.32), Vector2(0.13, -0.32), Vector2(0.19, -0.14), Vector2(0.165, -0.14), Vector2(0.12, -0.28), Vector2(0.0, -0.28)], 18),
				Color("c79a5f"), Vector3(0.0, 0.0, -0.08))
			for band: float in [-0.27, -0.2, -0.14]:
				Paint.part(model, Paint.tube(0.16 + (band + 0.27) * 0.36, 0.165 + (band + 0.27) * 0.36, 0.025, 18), Color("a87c48"), Vector3(0.0, band, -0.08))
			for i in 9:
				var angle := PI * i / 8.0
				Paint.part(model, Paint.ball(0.017), Color("a87c48"), Vector3(cos(angle) * 0.18, -0.13 + sin(angle) * 0.14, -0.08))
	return model


static func _handle(model: Node3D, length: float, radius: float) -> void:
	Paint.part(model, Paint.tube(radius, radius * 0.9, length, 10), HANDLE, Vector3(0.0, 0.0, 0.28 - length / 2.0), Vector3(-90.0, 0.0, 0.0))
