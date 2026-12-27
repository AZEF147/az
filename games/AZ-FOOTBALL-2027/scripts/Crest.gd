class_name Crest
extends Control
## شعار مرسوم خاص باللعبة لكل فريق (ليس الشعار الرسمي)

var team_name := ""
var color := Color.RED

static func make(n: String, c: String, s := 56.0) -> Crest:
	var k := Crest.new()
	k.team_name = n
	k.color = Color(c)
	k.custom_minimum_size = Vector2(s, s)
	k.size = Vector2(s, s)
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return k

func _draw() -> void:
	var s := minf(size.x, size.y)
	var h := team_name.hash()
	var second := Color("#ffffff") if color.get_luminance() < 0.55 else Color("#14213d")
	var real := Colors.find(team_name)
	if not real.is_empty():
		second = Color(real[1])
	var shapes := [
		[Vector2(.1, .06), Vector2(.9, .06), Vector2(.9, .58), Vector2(.5, .97), Vector2(.1, .58)],
		[Vector2(.5, .02), Vector2(.92, .2), Vector2(.86, .7), Vector2(.5, .98), Vector2(.14, .7), Vector2(.08, .2)],
		[Vector2(.5, .02), Vector2(.84, .16), Vector2(.98, .5), Vector2(.84, .84), Vector2(.5, .98), Vector2(.16, .84), Vector2(.02, .5), Vector2(.16, .16)]]
	var pts := PackedVector2Array()
	for p in shapes[h % 3]:
		pts.append(p * s)
	draw_colored_polygon(pts, color)
	match [4, 0, 2][int(real[2])] if not real.is_empty() else (h / 3) % 4:
		4:
			draw_circle(Vector2(.5, .46) * s, .3 * s, second)
			draw_circle(Vector2(.5, .46) * s, .24 * s, color)
		0:
			for x in [.3, .6]:
				draw_rect(Rect2(x * s, .2 * s, .12 * s, .55 * s), second)
		1:
			draw_line(Vector2(.22, .25) * s, Vector2(.75, .75) * s, second, .16 * s)
		2:
			draw_rect(Rect2(.14 * s, .36 * s, .72 * s, .28 * s), second)
		3:
			draw_circle(Vector2(.5, .46) * s, .28 * s, second)
	pts.append(pts[0])
	draw_polyline(pts, Color("#e9c46a"), maxf(2.0, s * .045), true)
	var inner := PackedVector2Array()
	for p in pts: # إطار داخلي زي الشعارات الحقيقية
		inner.append(p.lerp(Vector2(.5, .5) * s, 0.1))
	draw_polyline(inner, Color(second, 0.85), maxf(1.0, s * .018), true)

func _ready() -> void:
	var words := team_name.split(" ", false)
	var ini := ""
	for w in words:
		if w.length() > 2 and ini.length() < 2 and w.to_upper() not in ["FC", "CF", "AFC", "SSC"]:
			ini += w.substr(2 if w.begins_with("ال") and w.length() > 3 else 0, 1)
	var sz := custom_minimum_size.x
	var l := Label.new()
	l.text = ini.to_upper()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", load("res://fonts/bold.tres"))
	l.add_theme_font_size_override("font_size", int(sz * 0.3))
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color("#101010"))
	l.add_theme_constant_override("outline_size", maxi(2, int(sz * 0.06)))
	add_child(l)
	l.position = Vector2(0, -sz * 0.03)
	l.size = Vector2(sz, sz)
