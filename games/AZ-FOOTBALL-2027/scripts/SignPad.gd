extends Control
## ورقة التوقيع: اللاعب يوقّع بإصبعه

var strokes: Array = []
var drawing := false
var length := 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(0, 190)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		drawing = e.pressed
		if e.pressed:
			strokes.append(PackedVector2Array([e.position]))
		accept_event()
	elif e is InputEventMouseMotion and drawing and strokes.size() > 0:
		var s: PackedVector2Array = strokes[-1]
		length += s[-1].distance_to(e.position)
		s.append(e.position.clamp(Vector2.ZERO, size))
		strokes[-1] = s
		queue_redraw()
		accept_event()

func signed() -> bool:
	return length > 150.0

func clear() -> void:
	strokes = []
	length = 0.0
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#f6f3ea"))
	draw_line(Vector2(40, size.y - 45), Vector2(size.x - 40, size.y - 45), Color("#8a8578"), 2.0)
	draw_string(load("res://fonts/DejaVuSans.ttf"), Vector2(0, size.y - 14), "وقّع هنا بإصبعك", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color("#8a8578"))
	for s in strokes:
		if s.size() > 1:
			draw_polyline(s, Color("#0b2a7a"), 4.0, true)
