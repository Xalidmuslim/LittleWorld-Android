extends Control
var ink = Color("d9898c")
var strokes: Array = []
var active = false
func _ready():
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
func _gui_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		active = event.pressed
		if active:
			strokes.append({"color": ink, "points": PackedVector2Array([event.position])})
			queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and active:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			active = false
			return
		var points: PackedVector2Array = strokes[-1]["points"]
		if points[-1].distance_to(event.position) >= 2.0:
			points.append(event.position)
			strokes[-1]["points"] = points
			queue_redraw()
		accept_event()
func clear_art():
	active = false
	strokes.clear()
	queue_redraw()
func _draw():
	draw_rect(Rect2(Vector2.ZERO, size), Color("fffdf8"))
	for stroke in strokes:
		var points: PackedVector2Array = stroke["points"]
		if points.size() > 1:
			draw_polyline(points, stroke["color"], 16.0, true)
		for point in points:
			draw_circle(point, 8.0, stroke["color"], true, -1.0, true)
