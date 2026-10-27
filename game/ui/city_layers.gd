class_name CityLayers
extends Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	var canvas_size: Vector2 = size
	if canvas_size.x <= 0.0 or canvas_size.y <= 0.0:
		return

	draw_rect(Rect2(Vector2.ZERO, canvas_size), Color("07101f"))
	draw_circle(Vector2(canvas_size.x * 0.78, canvas_size.y * 0.18), canvas_size.x * 0.15, Color("293c64"))

	var far_layer := PackedVector2Array([
		Vector2(0.0, canvas_size.y * 0.42),
		Vector2(canvas_size.x * 0.14, canvas_size.y * 0.23),
		Vector2(canvas_size.x * 0.27, canvas_size.y * 0.48),
		Vector2(canvas_size.x * 0.44, canvas_size.y * 0.18),
		Vector2(canvas_size.x * 0.62, canvas_size.y * 0.46),
		Vector2(canvas_size.x * 0.82, canvas_size.y * 0.26),
		Vector2(canvas_size.x, canvas_size.y * 0.43),
		Vector2(canvas_size.x, canvas_size.y),
		Vector2(0.0, canvas_size.y),
	])
	draw_colored_polygon(far_layer, Color("132845"))

	var middle_layer := PackedVector2Array([
		Vector2(0.0, canvas_size.y * 0.62),
		Vector2(canvas_size.x * 0.21, canvas_size.y * 0.50),
		Vector2(canvas_size.x * 0.36, canvas_size.y * 0.64),
		Vector2(canvas_size.x * 0.55, canvas_size.y * 0.44),
		Vector2(canvas_size.x * 0.72, canvas_size.y * 0.65),
		Vector2(canvas_size.x, canvas_size.y * 0.51),
		Vector2(canvas_size.x, canvas_size.y),
		Vector2(0.0, canvas_size.y),
	])
	draw_colored_polygon(middle_layer, Color("0d5360"))

	draw_rect(Rect2(0.0, canvas_size.y * 0.77, canvas_size.x, canvas_size.y * 0.23), Color("08151d"))
	for index: int in range(9):
		var light_x: float = canvas_size.x * (0.08 + index * 0.11)
		var light_y: float = canvas_size.y * (0.53 + (index % 3) * 0.065)
		draw_rect(Rect2(light_x, light_y, 5.0, 12.0), Color("ee3d64" if index % 2 == 0 else "24d0ce"))

	draw_line(Vector2(0.0, canvas_size.y * 0.77), Vector2(canvas_size.x, canvas_size.y * 0.77), Color("24d0ce"), 2.0)
