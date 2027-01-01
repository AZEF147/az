class_name Trophy
extends Control
## رسومات الألقاب (تصميمنا)

const NAMES := {"league": "بطل الدوري", "cup": "بطل الكأس", "ucl": "دوري الأبطال", "boot": "الحذاء الذهبي", "ball": "الكرة الذهبية", "young": "أفضل شاب", "super": "كأس السوبر", "pre": "بطولة الصيف"}

var kind := "cup"

static func make(k: String, s := 96.0) -> Trophy:
	var t := Trophy.new()
	t.kind = k
	t.custom_minimum_size = Vector2(s, s)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _draw() -> void:
	var s := minf(size.x, size.y)
	var off := Vector2((size.x - s) / 2.0, 0)
	var p := func(x: float, y: float) -> Vector2: return off + Vector2(x, y) * s
	var poly := func(pts: Array, c: Color):
		draw_colored_polygon(PackedVector2Array(pts.map(func(v): return p.call(v.x, v.y))), c)
	var gold := Color("#ffcb3d")
	var dark := Color("#b37f12")
	var shine := Color("#fff1b8")
	if kind == "ucl":
		gold = Color("#dfe6f2")
		dark = Color("#8a93a8")
		shine = Color.WHITE
	elif kind == "pre":
		gold = Color("#d99a62")
		dark = Color("#8f5b30")
		shine = Color("#ffdcb8")
	for i in 6:
		draw_circle(p.call(0.5, 0.42), s * (0.2 + i * 0.05), Color(gold, 0.045))
	# القاعدة
	poly.call([Vector2(0.3, 0.94), Vector2(0.7, 0.94), Vector2(0.64, 0.82), Vector2(0.36, 0.82)], Color("#2a2140"))
	draw_rect(Rect2(p.call(0.4, 0.855), Vector2(0.2, 0.05) * s), gold)
	match kind:
		"super": # طبق السوبر
			draw_circle(p.call(0.5, 0.42), s * 0.33, dark, true, -1.0, true)
			draw_circle(p.call(0.5, 0.42), s * 0.29, gold, true, -1.0, true)
			draw_arc(p.call(0.5, 0.42), s * 0.2, 0, TAU, 40, dark, s * 0.02, true)
			draw_circle(p.call(0.5, 0.42), s * 0.09, shine, true, -1.0, true)
			poly.call([Vector2(0.45, 0.72), Vector2(0.55, 0.72), Vector2(0.6, 0.83), Vector2(0.4, 0.83)], dark)
		"ball":
			draw_circle(p.call(0.5, 0.45), s * 0.3, gold, true, -1.0, true)
			var pts := []
			for i in 5:
				var a := -PI / 2 + i * TAU / 5
				pts.append(Vector2(0.5 + cos(a) * 0.11, 0.45 + sin(a) * 0.11))
				draw_line(p.call(0.5 + cos(a) * 0.11, 0.45 + sin(a) * 0.11), p.call(0.5 + cos(a) * 0.29, 0.45 + sin(a) * 0.29), dark, s * 0.02, true)
			poly.call(pts, dark)
			draw_circle(p.call(0.4, 0.33), s * 0.05, shine, true, -1.0, true)
			poly.call([Vector2(0.44, 0.73), Vector2(0.56, 0.73), Vector2(0.6, 0.83), Vector2(0.4, 0.83)], dark)
		"boot":
			poly.call([Vector2(0.24, 0.24), Vector2(0.44, 0.2), Vector2(0.48, 0.45), Vector2(0.68, 0.52), Vector2(0.86, 0.6), Vector2(0.85, 0.71), Vector2(0.22, 0.71), Vector2(0.18, 0.48)], gold)
			draw_line(p.call(0.2, 0.66), p.call(0.85, 0.66), dark, s * 0.035, true)
			for i in 5:
				draw_rect(Rect2(p.call(0.25 + i * 0.13, 0.71), Vector2(0.05, 0.07) * s), dark)
			for i in 3:
				draw_line(p.call(0.45 + i * 0.07, 0.4 + i * 0.045), p.call(0.55 + i * 0.07, 0.36 + i * 0.06), shine, s * 0.022, true)
		"glove": # قفاز الحارس
			poly.call([Vector2(0.32, 0.78), Vector2(0.3, 0.5), Vector2(0.18, 0.36), Vector2(0.24, 0.3), Vector2(0.34, 0.4), Vector2(0.34, 0.14), Vector2(0.7, 0.14), Vector2(0.72, 0.52), Vector2(0.66, 0.78)], gold)
			for i in 3:
				draw_line(p.call(0.43 + i * 0.09, 0.14), p.call(0.43 + i * 0.09, 0.42), dark, s * 0.022, true)
			draw_rect(Rect2(p.call(0.32, 0.7), Vector2(0.34, 0.07) * s), dark)
			draw_circle(p.call(0.52, 0.56), s * 0.07, shine, true, -1.0, true)
		"young":
			var star := []
			for i in 10:
				var a := -PI / 2 + i * TAU / 10
				var r := 0.34 if i % 2 == 0 else 0.15
				star.append(Vector2(0.5 + cos(a) * r, 0.43 + sin(a) * r))
			poly.call(star, gold)
			poly.call([Vector2(0.46, 0.6), Vector2(0.54, 0.6), Vector2(0.58, 0.83), Vector2(0.42, 0.83)], dark)
		_:
			var big := kind == "ucl"
			var w := 0.27 if big else 0.23
			# المقابض
			for side in [-1.0, 1.0]:
				draw_arc(p.call(0.5 + side * w, 0.28 if big else 0.27), s * (0.17 if big else 0.11), -PI / 2, PI / 2 if side > 0 else -3 * PI / 2, 24, dark, s * 0.045, true)
			var bowl := [Vector2(0.5 - w, 0.1), Vector2(0.5 + w, 0.1)]
			for i in 25:
				var a := i * PI / 24
				bowl.append(Vector2(0.5 + cos(a) * w, 0.3 + sin(a) * 0.3))
			poly.call(bowl, gold)
			poly.call([Vector2(0.46, 0.58), Vector2(0.54, 0.58), Vector2(0.56, 0.74), Vector2(0.62, 0.83), Vector2(0.38, 0.83), Vector2(0.44, 0.74)], dark)
			draw_rect(Rect2(p.call(0.5 - w, 0.1), Vector2(w * 2, 0.045) * s), shine)
			draw_line(p.call(0.5 - w * 0.6, 0.2), p.call(0.5 - w * 0.42, 0.46), shine, s * 0.04, true)
			if kind == "league":
				poly.call([Vector2(0.36, 0.09), Vector2(0.34, 0.0), Vector2(0.43, 0.05), Vector2(0.5, -0.02), Vector2(0.57, 0.05), Vector2(0.66, 0.0), Vector2(0.64, 0.09)], gold)
