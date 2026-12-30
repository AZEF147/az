class_name Look
extends Control
## خلفية وأيقونات الواجهة

var icon := "bg"
var tint := Color("#35d07f")

static func make(i: String, c := Color("#35d07f")) -> Look:
	var l := Look.new()
	l.icon = i
	l.tint = c
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _band(y0: float, y1: float, w: float, top: Color, bottom: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(w, y0), Vector2(w, y1), Vector2(0, y1)]), PackedColorArray([top, top, bottom, bottom]))

func _draw() -> void:
	var w := size.x
	var h := size.y
	if icon == "bg" or icon == "title":
		# ليلة ماتش: سما كحلي، كشافات، ونجيلة بشرايط القص تحت
		var horizon := h * 0.56
		_band(0.0, horizon, w, Color("#071226"), Color("#12304a"))
		_band(horizon, h, w, Color("#0f3d24"), Color("#06180f"))
		for x in [w * 0.08, w * 0.92]:
			for k in 6:
				draw_circle(Vector2(x, h * 0.07), 190.0 - k * 30.0, Color(1.0, 0.97, 0.85, 0.022))
			for row_ in 2:
				for col_ in 4:
					draw_circle(Vector2(x - 24 + col_ * 16, h * 0.06 + row_ * 14), 4.0, Color(1, 0.98, 0.9, 0.75))
			var dirx := 1.0 if x < w / 2.0 else -1.0
			draw_polygon(PackedVector2Array([Vector2(x, h * 0.08), Vector2(x + dirx * w * 0.42, h), Vector2(x + dirx * w * 0.14, h)]), PackedColorArray([Color(1, 1, 0.9, 0.09), Color(1, 1, 0.9, 0.0), Color(1, 1, 0.9, 0.0)]))
		# شرايط النجيلة بمنظور
		for k in range(-9, 9, 2):
			draw_colored_polygon(PackedVector2Array([Vector2(w / 2.0 + k * w * 0.028, horizon), Vector2(w / 2.0 + (k + 1) * w * 0.028, horizon), Vector2(w / 2.0 + (k + 1) * w * 0.16, h), Vector2(w / 2.0 + k * w * 0.16, h)]), Color(1, 1, 1, 0.028))
		var chalk := Color(1, 1, 1, 0.13)
		draw_line(Vector2(0, horizon), Vector2(w, horizon), chalk, 2.0, true)
		draw_line(Vector2(w / 2.0, horizon), Vector2(w / 2.0, h), chalk, 2.0, true)
		draw_set_transform(Vector2(w / 2.0, h * 0.78), 0.0, Vector2(1.0, 0.32))
		draw_arc(Vector2.ZERO, w * 0.16, 0, TAU, 64, chalk, 4.0, true)
		draw_set_transform(Vector2.ZERO)
		if icon == "title":
			draw_colored_polygon(PackedVector2Array([Vector2(0, h * 0.93), Vector2(w, h * 0.81), Vector2(w, h * 0.86), Vector2(0, h * 0.98)]), tint)
			draw_colored_polygon(PackedVector2Array([Vector2(0, h * 0.995), Vector2(w, h * 0.875), Vector2(w, h * 0.895), Vector2(0, h * 1.015)]), Color("#ff6f91"))
		return
	var c := Vector2(w / 2.0, h / 2.0)
	var r := minf(w, h) / 2.0
	match icon:
		"player":
			draw_circle(c + Vector2(0, -r * .55), r * .28, tint)
			draw_polyline(PackedVector2Array([c + Vector2(0, -r * .2), c + Vector2(-r * .1, r * .25), c + Vector2(-r * .5, r * .8)]), tint, r * .2, true)
			draw_polyline(PackedVector2Array([c + Vector2(-r * .1, r * .25), c + Vector2(r * .35, r * .35), c + Vector2(r * .65, r * .15)]), tint, r * .2, true)
			draw_polyline(PackedVector2Array([c + Vector2(-r * .65, r * .05), c + Vector2(0, -r * .15), c + Vector2(r * .55, -r * .3)]), tint, r * .16, true)
			draw_circle(c + Vector2(r * .72, r * .62), r * .2, Color.WHITE)
		"manager":
			draw_rect(Rect2(c - Vector2(r * .7, r * .8), Vector2(r * 1.4, r * 1.65)), tint, false, r * .12)
			draw_rect(Rect2(c - Vector2(r * .3, r * .95), Vector2(r * .6, r * .28)), tint)
			draw_arc(c + Vector2(-r * .3, -r * .2), r * .17, 0, TAU, 16, Color.WHITE, r * .09)
			draw_line(c + Vector2(r * .15, r * .1), c + Vector2(r * .45, r * .42), Color.WHITE, r * .09)
			draw_line(c + Vector2(r * .45, r * .1), c + Vector2(r * .15, r * .42), Color.WHITE, r * .09)
			draw_polyline(PackedVector2Array([c + Vector2(-r * .35, r * .55), c + Vector2(-r * .2, r * .1), c + Vector2(r * .3, -r * .35)]), Color.WHITE, r * .07, true)
		"cup":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * .55, -r * .8), c + Vector2(r * .55, -r * .8), c + Vector2(r * .35, -r * .05), c + Vector2(0, r * .18), c + Vector2(-r * .35, -r * .05)]), tint)
			for s in [-1.0, 1.0]:
				draw_arc(c + Vector2(r * .55 * s, -r * .48), r * .25, 0, TAU, 20, tint, r * .1)
			draw_rect(Rect2(c + Vector2(-r * .09, r * .15), Vector2(r * .18, r * .45)), tint)
			draw_rect(Rect2(c + Vector2(-r * .42, r * .6), Vector2(r * .84, r * .2)), tint)
		"ball":
			draw_circle(c, r * .85, Color.WHITE)
			var p := PackedVector2Array()
			for i in 5:
				var d := Vector2.UP.rotated(i * TAU / 5)
				p.append(c + d * r * .32)
				draw_line(c + d * r * .32, c + d * r * .82, Color("#1a1a1a"), r * .06, true)
			draw_colored_polygon(p, Color("#1a1a1a"))
			draw_arc(c, r * .85, 0, TAU, 48, tint, r * .08, true)
