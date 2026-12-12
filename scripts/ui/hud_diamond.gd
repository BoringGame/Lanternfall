class_name HudDiamond
extends Control
## A diamond-shaped frame used for the portrait, HP pips and stamina pips.

var fill := Color(1, 1, 1, 1)
var line := Color(1, 1, 1, 0.7)
var line_width := 1.0


func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	var pts := PackedVector2Array([
		Vector2(size.x * 0.5, 0.0),
		Vector2(size.x, size.y * 0.5),
		Vector2(size.x * 0.5, size.y),
		Vector2(0.0, size.y * 0.5),
	])
	draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	draw_polyline(pts, line, line_width, true)


func set_fill(c: Color) -> void:
	fill = c
	queue_redraw()
