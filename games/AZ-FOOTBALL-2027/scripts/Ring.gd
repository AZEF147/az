class_name Ring
extends Control
## دايرة التقييم

var value := 70

static func make(v: int, s := 48.0) -> Ring:
	var r := Ring.new()
	r.value = v
	r.custom_minimum_size = Vector2(s, s)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func color_of(v: int) -> Color:
	return Color("#2ff0a8") if v >= 80 else (Color("#8fd14f") if v >= 72 else (Color("#ffc857") if v >= 65 else Color("#ff9a3c")))

func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size / 2
	draw_circle(c, s * 0.5, Color("#171030"))
	draw_arc(c, s * 0.45, 0, TAU, 40, color_of(value), s * 0.09, true)
	var font: Font = load("res://fonts/bold.tres")
	var fs := int(s * 0.4)
	draw_string(font, Vector2(0, c.y + fs * 0.36), str(value), HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color.WHITE)
