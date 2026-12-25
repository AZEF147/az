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

func _draw() -> void:
	var w := size.x
	var h := size.y
	if icon == "bg" or icon == "title":
		var top := Color("#2a1b5e")
		var bottom := Color("#0c0b1f")
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]), PackedColorArray([top, Color("#123a5c"), bottom, bottom]))
		# دوائر ضوء ناعمة وخطوط ملعب
		for spot in [[0.1, 0.15, Color("#ff6f91")], [0.92, 0.3, Color("#2ff0a8")], [0.55, 1.05, Color("#52c7ff")]]:
			for i in 8:
				draw_circle(Vector2(w * spot[0], h * spot[1]), h * (0.08 + i * 0.05), Color(spot[2], 0.016))
		draw_arc(Vector2(w * 0.5, h * 0.5), h * 0.36, 0, TAU, 72, Color(1, 1, 1, 0.035), 3.0, true)
		draw_line(Vector2(w * 0.5, 0), Vector2(w * 0.5, h), Color(1, 1, 1, 0.03), 3.0)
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
