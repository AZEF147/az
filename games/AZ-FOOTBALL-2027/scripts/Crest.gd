class_name Crest
extends Control
## شعار أصلي لكل فريق من تصميم اللعبة (ليس الشعار الرسمي):
## شكل ناعم، ألوان متدرجة بلون النادي، نقشة، رمز، وشريط فيه الحروف الأولى.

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

## منحنى بيزيه من أربع نقط
static func _curve(out: PackedVector2Array, a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
	for i in 14:
		out.append(a.bezier_interpolate(b, c, d, i / 14.0))

static func _shape(kind: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	match kind:
		0: # درع حديث
			_curve(p, Vector2(.08, .09), Vector2(.3, .02), Vector2(.7, .02), Vector2(.92, .09))
			_curve(p, Vector2(.92, .09), Vector2(.95, .6), Vector2(.82, .82), Vector2(.5, .99))
			_curve(p, Vector2(.5, .99), Vector2(.18, .82), Vector2(.05, .6), Vector2(.08, .09))
		1: # دايرة
			for i in 56:
				p.append(Vector2(.5, .5) + Vector2(cos(i * TAU / 56.0), sin(i * TAU / 56.0)) * .485)
		2: # درع بقمة
			_curve(p, Vector2(.5, .01), Vector2(.62, .12), Vector2(.78, .13), Vector2(.93, .11))
			_curve(p, Vector2(.93, .11), Vector2(.86, .35), Vector2(1.0, .72), Vector2(.5, .99))
			_curve(p, Vector2(.5, .99), Vector2(.0, .72), Vector2(.14, .35), Vector2(.07, .11))
			_curve(p, Vector2(.07, .11), Vector2(.22, .13), Vector2(.38, .12), Vector2(.5, .01))
		_: # مسدس مدوّر الحواف
			var c := [Vector2(.5, .01), Vector2(.93, .25), Vector2(.93, .75), Vector2(.5, .99), Vector2(.07, .75), Vector2(.07, .25)]
			for i in 6:
				var a: Vector2 = c[i]
				var b: Vector2 = c[(i + 1) % 6]
				p.append(a.lerp(b, 0.08))
				p.append(a.lerp(b, 0.92))
				var n: Vector2 = c[(i + 2) % 6]
				p.append(b.lerp(a, 0.02).lerp(b.lerp(n, 0.02), 0.5).lerp(b, 0.5))
	return p

func _grad(pts: PackedVector2Array, top: Color, bottom: Color, s: float) -> void:
	if pts.size() < 3 or Geometry2D.triangulate_polygon(pts).is_empty():
		return
	var cols := PackedColorArray()
	for p in pts:
		cols.append(top.lerp(bottom, clampf(p.y / s, 0.0, 1.0)))
	draw_polygon(pts, cols)

func _scaled(pts: PackedVector2Array, s: float, k := 1.0, mid := Vector2(.5, .5)) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append((mid + (p - mid) * k) * s)
	return out

func _ring(pts: PackedVector2Array, col: Color, w: float) -> void:
	var line := pts.duplicate()
	line.append(pts[0])
	draw_polyline(line, col, w, true)

func _star(c: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		p.append(c + Vector2(cos(a), sin(a)) * r * (1.0 if i % 2 == 0 else 0.44))
	draw_colored_polygon(p, col)
	_ring(p, col, 1.0)

func _symbol(kind: int, c: Vector2, r: float, col: Color, back: Color) -> void:
	match kind:
		0: # كورة
			draw_circle(c, r, col)
			var five := PackedVector2Array()
			for i in 5:
				var a := -PI / 2.0 + i * TAU / 5.0
				var d := Vector2(cos(a), sin(a))
				five.append(c + d * r * .42)
				draw_line(c + d * r * .42, c + d * r * .92, back, r * .11, true)
			draw_colored_polygon(five, back)
			draw_arc(c, r, 0, TAU, 32, back, r * .09, true)
		1: # تاج
			var p := PackedVector2Array()
			for v in [Vector2(-1, .55), Vector2(-1, -.5), Vector2(-.5, 0), Vector2(0, -.85), Vector2(.5, 0), Vector2(1, -.5), Vector2(1, .55)]:
				p.append(c + v * r)
			draw_colored_polygon(p, col)
			_ring(p, col, 1.0)
			draw_rect(Rect2(c + Vector2(-r, r * .68), Vector2(r * 2, r * .25)), col)
		2: # تلات نجوم
			_star(c + Vector2(0, -r * .2), r * .75, col)
			_star(c + Vector2(-r * 1.05, r * .2), r * .45, col)
			_star(c + Vector2(r * 1.05, r * .2), r * .45, col)
		3: # برق
			var z := PackedVector2Array()
			for v in [Vector2(.25, -1.15), Vector2(-.65, .15), Vector2(-.05, .15), Vector2(-.3, 1.15), Vector2(.7, -.25), Vector2(.08, -.25)]:
				z.append(c + v * r)
			draw_colored_polygon(z, col)
			_ring(z, col, 1.0)
		4: # جناحين
			for i in 3:
				var y := r * (-.45 + i * .45)
				var wide := r * (1.35 - i * .3)
				for side in [-1.0, 1.0]:
					draw_line(c + Vector2(0, y + r * .35), c + Vector2(side * wide, y - r * .2), col, r * .24, true)
		_: # قلعة
			for x in [-1.0, -.25, .5]:
				draw_rect(Rect2(c + Vector2(x * r, -r), Vector2(r * .5, r * .45)), col)
			draw_rect(Rect2(c + Vector2(-r, -r * .65), Vector2(r * 2, r * 1.65)), col)
			draw_rect(Rect2(c + Vector2(-r * .28, r * .3), Vector2(r * .56, r * .7)), back)

func _initials() -> String:
	var words: Array[String] = []
	for w in team_name.split(" ", false):
		if w.to_upper() not in ["FC", "CF", "AFC", "SSC", "SC", "AC", "CD", "AS", "GD", "CS"] and w.length() > 2 and not w.is_valid_int():
			words.append(w)
	if words.is_empty():
		words.append(team_name)
	var first := words[0]
	if first.unicode_at(0) >= 0x0600 and first.unicode_at(0) <= 0x06FF: # عربي: الاسم نفسه متوصل
		return first
	if words.size() == 1:
		return first.substr(0, 3).to_upper()
	var ini := ""
	for w in words.slice(0, 3):
		ini += w.substr(3 if w.begins_with("Al-") and w.length() > 4 else 0, 1)
	return ini.to_upper()

func _draw() -> void:
	var s := minf(size.x, size.y)
	var h := absi(team_name.hash())
	var second := Color("#ffffff") if color.get_luminance() < 0.55 else Color("#14213d")
	var real := Colors.find(team_name)
	if not real.is_empty():
		second = Color(real[1])
	var base := color
	var shape := _shape(h % 4)
	var gold := Color("#f1d27a") if (h >> 3) % 3 != 0 else Color("#e6ebf2")
	var dark := base.darkened(0.55)
	if base.get_luminance() > 0.72: # الأندية البيضا: الإطار باللون التاني عشان ما يبقاش رمادي
		dark = second.darkened(0.25) if second.get_luminance() < 0.6 else Color("#14213d")
	# ظل، إطار معدني، وخلفية متدرجة
	draw_colored_polygon(_scaled(shape, s, 1.0, Vector2(.5, .46)), Color(0, 0, 0, 0.28))
	_grad(_scaled(shape, s, 0.99), gold.lightened(0.25), gold.darkened(0.35), s)
	_grad(_scaled(shape, s, 0.915), dark, dark.darkened(0.3), s)
	var field := _scaled(shape, s, 0.865)
	_grad(field, base.lightened(0.2), base.darkened(0.3), s)
	# نقشة بلون النادي التاني، مقصوصة جوه الشكل
	var bars: Array = []
	match (h >> 5) % 5:
		0: # خطوط طولية
			for x in [.22, .44, .66]:
				bars.append([Vector2(x, 0), Vector2(x + .11, 0), Vector2(x + .11, 1), Vector2(x, 1)])
		1: # شريط مايل
			bars.append([Vector2(0, .08), Vector2(.22, 0), Vector2(1, .78), Vector2(.86, 1)])
		2: # نصين
			bars.append([Vector2(.5, 0), Vector2(1, 0), Vector2(1, 1), Vector2(.5, 1)])
		3: # سهم
			bars.append([Vector2(0, .22), Vector2(.5, .48), Vector2(1, .22), Vector2(1, .4), Vector2(.5, .66), Vector2(0, .4)])
		_: # أشعة
			for i in 8:
				var a := i * TAU / 8.0
				bars.append([Vector2(.5, .42), Vector2(.5, .42) + Vector2(cos(a), sin(a)), Vector2(.5, .42) + Vector2(cos(a + .36), sin(a + .36))])
	for b in bars:
		for piece in Geometry2D.intersect_polygons(field, _scaled(PackedVector2Array(b), s, 1.0)):
			_grad(piece, Color(second, 0.92), Color(second.darkened(0.25), 0.92), s)
	# ميدالية الرمز
	var mid := Vector2(.5, .4) * s
	draw_circle(mid, s * .235, gold)
	draw_circle(mid, s * .212, dark)
	draw_circle(mid, s * .19, base.darkened(0.12))
	var ink := Color.WHITE if base.get_luminance() < 0.72 else dark
	_symbol((h >> 8) % 6, mid, s * .12, ink, base.darkened(0.12))
	# لمعة ناعمة فوق
	var shine := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, .2)])
	_curve(shine, Vector2(1, .2), Vector2(.7, .36), Vector2(.3, .36), Vector2(0, .46))
	shine.append(Vector2(0, .46))
	for piece in Geometry2D.intersect_polygons(field, _scaled(shine, s, 1.0)):
		draw_colored_polygon(piece, Color(1, 1, 1, 0.12))
	# شريط الحروف
	var band := PackedVector2Array([Vector2(.1, .66) * s, Vector2(.9, .66) * s, Vector2(.84, .755) * s, Vector2(.9, .85) * s, Vector2(.1, .85) * s, Vector2(.16, .755) * s])
	draw_colored_polygon(PackedVector2Array(Array(band).map(func(p): return p + Vector2(0, s * .022))), Color(0, 0, 0, 0.3))
	_grad(band, gold.lightened(0.3), gold.darkened(0.2), s)
	_ring(band, dark, maxf(1.0, s * .016))
	var font: Font = load("res://fonts/bold.tres")
	var text := _initials()
	var fs := maxi(7, int(s * .15))
	while fs > 7 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > s * .62:
		fs -= 1
	draw_string(font, Vector2(0, s * .755 + fs * .36), text, HORIZONTAL_ALIGNMENT_CENTER, s, fs, dark)
	if s >= 60.0:
		_star(Vector2(.5, .915) * s, s * .035, gold)
	_ring(_scaled(shape, s, 0.99), dark, maxf(1.0, s * .014))
