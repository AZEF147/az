class_name Avatar
extends Control
## صورة مرسومة خيالية لكل لاعب (لا تمثل شكل أي شخص حقيقي)

var seed_name := ""
var shirt := Color.RED

static func make(n: String, c: String, s := 72.0) -> Avatar:
	var a := Avatar.new()
	a.seed_name = n
	a.shirt = Color(c)
	a.custom_minimum_size = Vector2(s, s)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return a

func _draw() -> void:
	var s := minf(size.x, size.y)
	var r := RandomNumberGenerator.new()
	r.seed = seed_name.hash()
	var skin: Color = [Color("#f6d3b3"), Color("#e8b98e"), Color("#cf9566"), Color("#a86f47"), Color("#7a4b2f")][r.randi() % 5]
	var hair: Color = [Color("#15110f"), Color("#3a261a"), Color("#6b4423"), Color("#b98a45"), Color("#2a2a2e")][r.randi() % 5]
	var style := r.randi() % 5
	var beard := r.randi() % 3
	var wide := r.randf_range(0.9, 1.1)
	if not Game.career.is_empty() and Game.career.has("me") and seed_name == str(Game.me().name):
		var look: Dictionary = Appearance.mine()
		skin = Color(Appearance.SKIN[int(look.skin)])
		hair = Color(Appearance.HAIR[int(look.hair)])
		style = [0, 1, 3, 2, 4][int(look.style)]
		beard = int(look.beard)
	var p := func(x: float, y: float) -> Vector2: return Vector2(x, y) * s
	draw_circle(p.call(0.5, 0.5), s * 0.5, Color.from_hsv(r.randf(), 0.45, 0.42), true, -1.0, true)
	# القميص والرقبة
	draw_colored_polygon(PackedVector2Array([p.call(0.1, 1), p.call(0.19, 0.8), p.call(0.38, 0.72), p.call(0.62, 0.72), p.call(0.81, 0.8), p.call(0.9, 1)]), shirt)
	draw_rect(Rect2(p.call(0.42, 0.58), p.call(0.16, 0.18)), skin.darkened(0.12))
	var head := PackedVector2Array()
	for i in 28:
		var a := i * TAU / 28
		var chin := 1.0 - 0.16 * maxf(0.0, sin(a)) * absf(cos(a))
		head.append(p.call(0.5 + cos(a) * 0.2 * wide * chin, 0.43 + sin(a) * 0.245))
	for side in [-1.0, 1.0]:
		draw_circle(p.call(0.5 + side * 0.2 * wide, 0.45), s * 0.04, skin)
	draw_colored_polygon(head, skin)
	if beard > 0:
		var b := PackedVector2Array()
		for i in 13:
			var a := i * PI / 12
			b.append(p.call(0.5 + cos(a) * 0.18 * wide, 0.48 + sin(a) * 0.195))
		for i in range(12, -1, -1):
			var a := i * PI / 12
			b.append(p.call(0.5 + cos(a) * 0.14 * wide, 0.48 + sin(a) * (0.11 if beard == 2 else 0.16)))
		draw_colored_polygon(b, Color(hair, 0.9 if beard == 2 else 0.45))
	# الشعر
	var cap := PackedVector2Array()
	var lift: float = [0.02, 0.06, 0.03, 0.11, 0.0][style]
	for i in 15:
		var a := PI + i * PI / 14
		cap.append(p.call(0.5 + cos(a) * 0.215 * wide, 0.37 + sin(a) * (0.185 + lift)))
	cap.append(p.call(0.5 + 0.17 * wide, 0.33))
	cap.append(p.call(0.5 - 0.17 * wide, 0.31))
	if style != 4:
		draw_colored_polygon(cap, hair)
	if style == 2:
		for i in 9:
			draw_circle(p.call(0.3 + i * 0.05, 0.24 - sin(i * PI / 8) * 0.07), s * 0.05, hair)
	for side in [-1.0, 1.0]:
		var e: Vector2 = p.call(0.5 + side * 0.08, 0.43)
		draw_circle(e, s * 0.026, Color.WHITE)
		draw_circle(e, s * 0.015, Color("#20140c"))
		draw_line(p.call(0.5 + side * 0.04, 0.385), p.call(0.5 + side * 0.125, 0.38), hair.darkened(0.2), s * 0.018)
	for side in [-1.0, 1.0]:
		draw_circle(p.call(0.5 + side * 0.075, 0.423), s * 0.006, Color.WHITE)
		draw_circle(p.call(0.5 + side * 0.12, 0.52), s * 0.035, Color(1.0, 0.45, 0.4, 0.16), true, -1.0, true)
	draw_polyline(head + PackedVector2Array([head[0]]), skin.darkened(0.18), s * 0.008, true)
	draw_polyline(PackedVector2Array([p.call(0.5, 0.45), p.call(0.48, 0.53), p.call(0.515, 0.535)]), skin.darkened(0.25), s * 0.012)
	draw_line(p.call(0.45, 0.59), p.call(0.55, 0.588), Color("#8e3f38"), s * 0.018)
