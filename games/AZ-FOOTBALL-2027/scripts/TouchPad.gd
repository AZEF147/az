extends Control
## أزرار لمس بأسلوب ألعاب الكرة + R1 و R2 (ولوحة مفاتيح للتجربة)

var stick_id := -1
var stick_origin := Vector2.ZERO
var stick_vec := Vector2.ZERO
var touches := {}
var tapped := {}
var off_keys: Array = []
var shot_start := -1.0
var shot_power := -1.0
var font: Font = load("res://fonts/bold.tres")

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## المفتاح: [المركز، نصف القطر، النص، اللون]
func buttons() -> Dictionary:
	var s := size
	# معين بأربع أزرار كأيدي التحكم، وفوقه R1 و R2
	var c := s + Vector2(-204, -188)
	var all := {"shoot": [c + Vector2(-114, 0), 62.0, "تسديد", Color("#ff5fa2")],
		"pass": [c + Vector2(0, 114), 62.0, "تمرير", Color("#4d9bff")],
		"through": [c + Vector2(0, -114), 62.0, "بينية", Color("#38e08a")],
		"lob": [c + Vector2(114, 0), 62.0, "عرضية", Color("#ff6257")],
		"sprint": [s + Vector2(-112, -440), 56.0, "R1", Color("#f4f6ff")],
		"r2": [s + Vector2(-300, -440), 56.0, "R2", Color("#ffdd00")]}
	for k in off_keys:
		all.erase(k)
	return all

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			for k in buttons():
				var b: Array = buttons()[k]
				if e.position.distance_to(b[0]) < b[1] * 1.1:
					touches[e.index] = k
					_press(k)
					return
			if e.position.x < size.x * 0.45 and e.position.y > 130:
				stick_id = e.index
				stick_origin = e.position
		else:
			if e.index == stick_id:
				stick_id = -1
				stick_vec = Vector2.ZERO
			if touches.get(e.index) == "shoot":
				_release_shot()
			touches.erase(e.index)
	elif e is InputEventScreenDrag and e.index == stick_id:
		stick_vec = ((e.position - stick_origin) / 80.0).limit_length(1.0)
	elif e is InputEventKey and not e.echo:
		var k: String = {KEY_X: "pass", KEY_C: "shoot", KEY_Z: "through", KEY_V: "lob", KEY_E: "r2"}.get(e.keycode, "")
		if k and e.pressed:
			_press(k)
		elif k == "shoot":
			_release_shot()

func _press(k: String) -> void:
	tapped[k] = true
	if k == "shoot":
		shot_start = Time.get_ticks_msec()

func _release_shot() -> void:
	if shot_start >= 0:
		shot_power = clampf((Time.get_ticks_msec() - shot_start) / 800.0, 0.15, 1.0)
		shot_start = -1.0

func direction() -> Vector2:
	var k := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	return k if k != Vector2.ZERO else stick_vec

func held(k: String) -> bool:
	if k == "sprint" and Input.is_key_pressed(KEY_SHIFT):
		return true
	if k == "r2" and Input.is_key_pressed(KEY_E):
		return true
	return k in touches.values()

func take(k: String) -> bool:
	return tapped.erase(k)

func take_shot() -> float:
	var p := shot_power
	shot_power = -1.0
	return p

func _process(_d: float) -> void:
	queue_redraw()

func _ellipse(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c, r, col, true, -1.0, true)

func _icon(k: String, c: Vector2, r: float, col: Color) -> void:
	var w := maxf(3.0, r * 0.1)
	var p := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * r
	match k:
		"shoot":
			_ellipse(p.call(0.16, 0), r * 0.2, col)
			for y in [-0.2, 0.0, 0.2]:
				draw_line(p.call(-0.42, y), p.call(-0.14, y), col, w, true)
		"pass":
			draw_polyline(PackedVector2Array([p.call(-0.36, 0), p.call(0.3, 0)]), col, w, true)
			draw_polyline(PackedVector2Array([p.call(0.08, -0.22), p.call(0.32, 0), p.call(0.08, 0.22)]), col, w, true)
		"through":
			draw_line(p.call(-0.28, 0.24), p.call(0.28, -0.26), col, w, true)
			draw_polyline(PackedVector2Array([p.call(-0.02, -0.28), p.call(0.3, -0.28), p.call(0.3, 0.04)]), col, w, true)
			for x in [-0.34, 0.34]:
				_ellipse(p.call(x * 0.4, x * 0.9), r * 0.06, col)
		"lob":
			draw_arc(p.call(0, 0.16), r * 0.34, PI, TAU, 20, col, w, true)
			_ellipse(p.call(0.34, 0.16), r * 0.11, col)
		"sprint":
			for x in [-0.2, 0.1]:
				draw_polyline(PackedVector2Array([p.call(x, -0.24), p.call(x + 0.24, 0), p.call(x, 0.24)]), col, w, true)
		"r2":
			var star := PackedVector2Array()
			for i in 11:
				var d := Vector2.UP.rotated(i * PI / 5)
				star.append(c + d * r * (0.36 if i % 2 == 0 else 0.16))
			draw_polyline(star, col, w, true)

## زر كتف مستطيل
func _shoulder(o: Vector2, r: float, col: Color, on: bool, title: String, sub: String) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col if on else Color(0.05, 0.07, 0.16, 0.9)
	sb.border_color = col
	sb.set_border_width_all(3)
	sb.corner_radius_top_left = 28
	sb.corner_radius_top_right = 28
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	draw_style_box(sb, Rect2(o - Vector2(r * 1.45, r * 0.7), Vector2(r * 2.9, r * 1.4)))
	var fg := Color("#0a0a14") if on else Color.WHITE
	draw_string(font, o + Vector2(-r, r * 0.05), title, HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(r * 0.52), fg)
	draw_string(font, o + Vector2(-r, r * 0.52), sub, HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(r * 0.32), fg)

func _draw() -> void:
	var c := stick_origin if stick_id >= 0 else Vector2(170, size.y - 160)
	_ellipse(c, 100, Color(0.03, 0.04, 0.1, 0.35))
	draw_arc(c, 100, 0, TAU, 64, Color(1, 1, 1, 0.3), 2.0, true)
	if stick_vec.length() > 0.1:
		var a := stick_vec.angle()
		draw_arc(c, 100, a - 0.55, a + 0.55, 16, Color("#c8ff2e"), 6.0, true)
	var k := c + stick_vec * 70
	_ellipse(k + Vector2(0, 4), 46, Color(0, 0, 0, 0.35))
	_ellipse(k, 44, Color(0.93, 0.95, 1.0, 0.95))
	_ellipse(k, 30, Color(0.78, 0.82, 0.92, 0.95))
	for key in buttons():
		var b: Array = buttons()[key]
		var col: Color = b[3]
		var on := held(key)
		var r: float = b[1] * (0.92 if on else 1.0)
		var o: Vector2 = b[0]
		if key == "sprint" or key == "r2":
			_shoulder(o, r, col, on, b[2], "جري" if key == "sprint" else "مهارة")
			continue
		_ellipse(o + Vector2(0, 6), r + 3, Color(0, 0, 0, 0.35))
		_ellipse(o, r + 3, Color(0.75, 0.8, 0.9, 0.55))
		_ellipse(o, r - 3, col if on else Color(0.05, 0.07, 0.16, 0.9))
		_ellipse(o - Vector2(0, r * 0.3), r * 0.6, Color(1, 1, 1, 0.08))
		draw_arc(o, r - 9, 0, TAU, 64, Color(col, 0.55), 2.0, true)
		var fg := Color("#0a0a14") if on else col
		_icon(key, o - Vector2(0, r * 0.18), r, fg)
		draw_string(font, o + Vector2(-r, r * 0.6), b[2], HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(r * 0.3), Color("#0a0a14") if on else Color.WHITE)
	if shot_start >= 0:
		var p := clampf((Time.get_ticks_msec() - shot_start) / 800.0, 0.0, 1.0)
		var sb: Array = buttons().shoot
		draw_arc(sb[0], sb[1] + 12, -PI / 2, -PI / 2 + TAU * p, 48, Color.YELLOW.lerp(Color.RED, p), 9.0, true)
