class_name Logo
extends Control
## لوجوهات الرعاة (ماركات متألفة من تصميمنا): رمز ولون ثابتين لكل اسم

const COLORS := ["#e11d48", "#2563eb", "#16a34a", "#f59e0b", "#7c3aed", "#0891b2", "#ea580c", "#0f766e"]

var text := ""

static func color_of(n: String) -> Color:
	return Color(COLORS[absi(hash(n)) % COLORS.size()])

static func make(n: String, size_ := 64) -> Logo:
	var l := Logo.new()
	l.text = n
	l.custom_minimum_size = Vector2(size_, size_)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _draw() -> void:
	var r := minf(size.x, size.y) / 2.0
	var c := size / 2.0
	var col := color_of(text)
	var w := Color.WHITE
	draw_circle(c, r, col)
	match absi(hash(text + "x")) % 4:
		0: # حلقة وقوس
			draw_arc(c, r * 0.55, 0.4, TAU - 0.4, 32, w, r * 0.2, true)
			draw_circle(c, r * 0.18, w)
		1: # جناحين
			for i in 3:
				var y := c.y - r * 0.35 + i * r * 0.32
				draw_line(Vector2(c.x - r * 0.6, y + r * 0.2), Vector2(c.x + r * (0.6 - i * 0.2), y - r * 0.15), w, r * 0.14, true)
		2: # مثلثين
			draw_colored_polygon([c + Vector2(0, -r * 0.62), c + Vector2(r * 0.55, r * 0.35), c + Vector2(-r * 0.55, r * 0.35)], w)
			draw_colored_polygon([c + Vector2(0, -r * 0.1), c + Vector2(r * 0.25, r * 0.35), c + Vector2(-r * 0.25, r * 0.35)], col)
		_: # نجمة
			var pts := PackedVector2Array()
			for i in 10:
				var a := -PI / 2.0 + i * PI / 5.0
				pts.append(c + Vector2(cos(a), sin(a)) * r * (0.68 if i % 2 == 0 else 0.3))
			draw_colored_polygon(pts, w)

## لوحة راعي ثلاثية الأبعاد: خلفية بيضا، رمز ملوّن، واسم
static func board3(root: Node3D, n: String, pos: Vector3, wide := 1.0) -> void:
	var col := color_of(n)
	Gala._box(root, Vector3(wide, 0.34, 0.04), Gala._mat(Color("#f5f5f7"), 0.0, 0.25), pos)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.055
	ring.outer_radius = 0.105
	var m := Gala._mesh(root, ring, Gala._mat(col, 0.0, 0.3), pos + Vector3(wide * 0.5 - 0.16, 0, 0.04))
	m.rotation.x = PI / 2.0
	var dot := SphereMesh.new()
	dot.radius = 0.028
	dot.height = 0.056
	Gala._mesh(root, dot, Gala._mat(col, 0.0, 0.3), pos + Vector3(wide * 0.5 - 0.16, 0, 0.05))
	var l := Label3D.new()
	l.text = n
	l.font_size = 64
	l.pixel_size = minf(0.0021, (wide - 0.36) / maxf(1.0, n.length() * 36.0))
	l.modulate = col.darkened(0.35)
	l.outline_size = 0
	l.position = pos + Vector3(-0.12, 0, 0.03)
	root.add_child(l)
