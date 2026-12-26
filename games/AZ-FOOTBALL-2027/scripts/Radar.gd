class_name Radar
extends Control
## رادار: قيم من 0 لـ 1، وممكن فريقين فوق بعض

var labels: Array = []
var a: Array = []
var b: Array = []
var ca := Color("#0f9d63")
var cb := Color("#c1121f")

static func make(data: Dictionary) -> Radar:
	var r := Radar.new()
	r.labels = data.labels
	r.a = data.a
	r.b = data.get("b", [])
	r.custom_minimum_size = Vector2(0, 330)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func _draw() -> void:
	var c := Vector2(size.x / 2.0, size.y / 2.0 + 6)
	var radius := size.y / 2.0 - 38
	var n := labels.size()
	var at := func(i: int, k: float) -> Vector2: return c + Vector2.UP.rotated(TAU * i / n) * radius * k
	var ink := Color("#16130f")
	for ring in [0.25, 0.5, 0.75, 1.0]:
		var pts := PackedVector2Array()
		for i in n + 1:
			pts.append(at.call(i % n, ring))
		draw_polyline(pts, Color(ink, 0.2), 1.0, true)
	var font: Font = load("res://fonts/ui.tres")
	for i in n:
		draw_line(c, at.call(i, 1.0), Color(ink, 0.15), 1.0, true)
		var p: Vector2 = at.call(i, 1.2)
		draw_string(font, p + Vector2(-70, 6), labels[i], HORIZONTAL_ALIGNMENT_CENTER, 140, 16, ink)
	for set_ in [[b, cb], [a, ca]]:
		if set_[0].size() != n:
			continue
		var pts := PackedVector2Array()
		for i in n:
			pts.append(at.call(i, clampf(float(set_[0][i]), 0.06, 1.0)))
		draw_colored_polygon(pts, Color(set_[1], 0.28))
		pts.append(pts[0])
		draw_polyline(pts, set_[1], 3.0, true)
