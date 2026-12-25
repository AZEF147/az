class_name Icon
extends Control
## أيقونات خطية مرسومة بالكود

var kind := "home"
var col := Color("#2ff0a8")

static func make(k: String, c := Color("#2ff0a8"), s := 32.0) -> Icon:
	var i := Icon.new()
	i.kind = k
	i.col = c
	i.custom_minimum_size = Vector2(s, s)
	i.size = Vector2(s, s)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i

func _draw() -> void:
	var s := minf(size.x, size.y)
	var w := maxf(2.0, s * 0.08)
	var p := func(x: float, y: float) -> Vector2: return Vector2(x, y) * s
	var line := func(a: Array):
		var pts := PackedVector2Array()
		for v in a:
			pts.append(Vector2(v[0], v[1]) * s)
		draw_polyline(pts, col, w, true)
	var ring := func(x: float, y: float, r: float): draw_arc(Vector2(x, y) * s, r * s, 0, TAU, 32, col, w, true)
	match kind:
		"menu":
			for y in [0.25, 0.5, 0.75]:
				line.call([[0.18, y], [0.82, y]])
		"back":
			line.call([[0.62, 0.2], [0.34, 0.5], [0.62, 0.8]])
		"next":
			line.call([[0.38, 0.2], [0.66, 0.5], [0.38, 0.8]])
		"home":
			line.call([[0.12, 0.48], [0.5, 0.14], [0.88, 0.48]])
			line.call([[0.22, 0.42], [0.22, 0.86], [0.78, 0.86], [0.78, 0.42]])
		"team":
			ring.call(0.5, 0.3, 0.14)
			draw_arc(p.call(0.5, 0.82), s * 0.25, PI, TAU, 24, col, w, true)
			ring.call(0.18, 0.42, 0.09)
			ring.call(0.82, 0.42, 0.09)
		"person", "manager":
			ring.call(0.5, 0.3, 0.18)
			draw_arc(p.call(0.5, 0.9), s * 0.33, PI, TAU, 24, col, w, true)
			line.call([[0.17, 0.9], [0.83, 0.9]])
		"tactics":
			ring.call(0.24, 0.72, 0.11)
			line.call([[0.64, 0.64], [0.86, 0.86]])
			line.call([[0.86, 0.64], [0.64, 0.86]])
			line.call([[0.26, 0.5], [0.4, 0.3], [0.72, 0.22]])
			line.call([[0.58, 0.12], [0.74, 0.22], [0.62, 0.36]])
		"shield":
			line.call([[0.5, 0.1], [0.85, 0.22], [0.8, 0.62], [0.5, 0.9], [0.2, 0.62], [0.15, 0.22], [0.5, 0.1]])
		"transfer":
			line.call([[0.14, 0.34], [0.8, 0.34], [0.64, 0.18]])
			line.call([[0.86, 0.66], [0.2, 0.66], [0.36, 0.82]])
		"trophy":
			line.call([[0.28, 0.14], [0.72, 0.14], [0.68, 0.46], [0.5, 0.6], [0.32, 0.46], [0.28, 0.14]])
			draw_arc(p.call(0.28, 0.28), s * 0.12, PI * 0.5, PI * 1.5, 16, col, w, true)
			draw_arc(p.call(0.72, 0.28), s * 0.12, -PI * 0.5, PI * 0.5, 16, col, w, true)
			line.call([[0.5, 0.6], [0.5, 0.82]])
			line.call([[0.3, 0.86], [0.7, 0.86]])
		"stadium":
			for k in [0.3, 0.62]:
				var pts := PackedVector2Array()
				for i in 33:
					pts.append(p.call(0.5 + cos(TAU * i / 32.0) * 0.42, k + sin(TAU * i / 32.0) * 0.16))
				draw_polyline(pts, col, w, true)
			for x in [0.08, 0.34, 0.66, 0.92]:
				line.call([[x, 0.32], [x, 0.64]])
		"calendar":
			draw_rect(Rect2(p.call(0.14, 0.22), p.call(0.72, 0.64)), col, false, w)
			line.call([[0.14, 0.42], [0.86, 0.42]])
			line.call([[0.32, 0.12], [0.32, 0.28]])
			line.call([[0.68, 0.12], [0.68, 0.28]])
		"coins":
			for y in [0.28, 0.48, 0.68]:
				var pts := PackedVector2Array()
				for i in 25:
					pts.append(p.call(0.5 + cos(TAU * i / 24.0) * 0.32, y + sin(TAU * i / 24.0) * 0.12))
				draw_polyline(pts, col, w, true)
		"search":
			ring.call(0.42, 0.42, 0.27)
			line.call([[0.62, 0.62], [0.86, 0.86]])
		"chart":
			for b in [[0.22, 0.55], [0.5, 0.2], [0.78, 0.4]]:
				draw_rect(Rect2(p.call(b[0] - 0.09, b[1]), p.call(0.18, 0.86 - b[1])), col, false, w)
		"news":
			draw_rect(Rect2(p.call(0.15, 0.16), p.call(0.7, 0.68)), col, false, w)
			for y in [0.34, 0.5, 0.66]:
				line.call([[0.28, y], [0.72, y]])
		"gift":
			draw_rect(Rect2(p.call(0.16, 0.42), p.call(0.68, 0.44)), col, false, w)
			draw_rect(Rect2(p.call(0.1, 0.3), p.call(0.8, 0.14)), col, false, w)
			line.call([[0.5, 0.3], [0.5, 0.86]])
			ring.call(0.38, 0.2, 0.09)
			ring.call(0.62, 0.2, 0.09)
		"bolt":
			draw_colored_polygon(PackedVector2Array([p.call(0.58, 0.06), p.call(0.2, 0.56), p.call(0.46, 0.56), p.call(0.4, 0.94), p.call(0.8, 0.4), p.call(0.54, 0.4)]), col)
		"cash":
			draw_rect(Rect2(p.call(0.08, 0.28), p.call(0.84, 0.46)), col, false, w)
			ring.call(0.5, 0.51, 0.11)
		"cone":
			line.call([[0.5, 0.1], [0.74, 0.8]])
			line.call([[0.5, 0.1], [0.26, 0.8]])
			line.call([[0.14, 0.86], [0.86, 0.86]])
			line.call([[0.36, 0.52], [0.64, 0.52]])
		"binoculars":
			ring.call(0.28, 0.66, 0.18)
			ring.call(0.72, 0.66, 0.18)
			line.call([[0.14, 0.56], [0.3, 0.2], [0.44, 0.2], [0.46, 0.62]])
			line.call([[0.86, 0.56], [0.7, 0.2], [0.56, 0.2], [0.54, 0.62]])
		"shirt":
			line.call([[0.34, 0.14], [0.1, 0.3], [0.2, 0.48], [0.3, 0.44], [0.3, 0.88], [0.7, 0.88], [0.7, 0.44], [0.8, 0.48], [0.9, 0.3], [0.66, 0.14], [0.5, 0.24], [0.34, 0.14]])
		"gear":
			ring.call(0.5, 0.5, 0.16)
			ring.call(0.5, 0.5, 0.3)
			for i in 8:
				var d := Vector2.RIGHT.rotated(TAU * i / 8.0)
				draw_line((Vector2(0.5, 0.5) + d * 0.3) * s, (Vector2(0.5, 0.5) + d * 0.44) * s, col, w)
		"globe":
			ring.call(0.5, 0.5, 0.38)
			line.call([[0.12, 0.5], [0.88, 0.5]])
			var pts := PackedVector2Array()
			for i in 33:
				pts.append(p.call(0.5 + cos(TAU * i / 32.0) * 0.17, 0.5 + sin(TAU * i / 32.0) * 0.38))
			draw_polyline(pts, col, w, true)
		_:
			ring.call(0.5, 0.5, 0.35)
