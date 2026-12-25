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
		var top := Color("#0a1a5c")
		var bottom := Color("#030618")
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]), PackedColorArray([top, top, bottom, bottom]))
		for i in 6:
			var x := w * (0.05 + i * 0.22)
			var wd := w * (0.09 if i % 2 == 0 else 0.03)
			draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + wd, 0), Vector2(x + wd - h * 0.55, h), Vector2(x - h * 0.55, h)]), Color(0.2, 0.45, 1.0, 0.07))
		draw_rect(Rect2(0, 0, w, 6), tint)
		if icon == "title":
			draw_colored_polygon(PackedVector2Array([Vector2(0, h * 0.93), Vector2(w, h * 0.81), Vector2(w, h * 0.86), Vector2(0, h * 0.98)]), tint)
			draw_colored_polygon(PackedVector2Array([Vector2(0, h * 0.995), Vector2(w, h * 0.875), Vector2(w, h * 0.895), Vector2(0, h * 1.015)]), Color("#2f7bff"))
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
