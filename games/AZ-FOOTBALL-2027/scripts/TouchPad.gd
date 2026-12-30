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
var curve_shot := false
var defending := false
var keeping := false
var font: Font = load("res://fonts/bold.tres")

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## المفتاح: [المركز، نصف القطر، النص، اللون]
func buttons() -> Dictionary:
	var s := size
	# قوس حوالين الإبهام اليمين
	var sc: float = Game.settings.btn
	var at := func(x: float, y: float) -> Vector2: return s + Vector2(x, y) * sc
	# أربع أزرار معيّن (تمرير تحت، عرضية يمين، تسديد شمال، بينية فوق) وحواليهم الجري والمهارة والتبديل
	var all := {"shoot": [at.call(-306, -196), 68.0 * sc, "ارتماء" if keeping else ("زحلقة" if defending else "تسديد"), Color("#e8489b")],
		"pass": [at.call(-192, -82), 70.0 * sc, "ضغط" if defending else "تمرير", Color("#2979ff")],
		"through": [at.call(-192, -312), 60.0 * sc, "بينية", Color("#16a85a")],
		"lob": [at.call(-76, -196), 60.0 * sc, "عرضية", Color("#e8362d")],
		"sprint": [at.call(-60, -62), 48.0 * sc, "جري", Color("#4a5578")],
		"r2": [at.call(-66, -336), 44.0 * sc, "مهارة", Color("#4a5578")],
		"switch": [at.call(-330, -340), 44.0 * sc, "تبديل", Color("#4a5578")],
		"curve": [at.call(-436, -96), 50.0 * sc, "مقوسة", Color("#4a5578")]}
	if keeping or defending:
		all.erase("curve")
	for k in off_keys:
		all.erase(k)
	return all

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			var near := _near(e.position, 1.3)
			if near:
				touches[e.index] = near
				_press(near)
				return
			if e.position.x < size.x * 0.45 and e.position.y > 130:
				stick_id = e.index
				stick_origin = e.position
		else:
			if e.index == stick_id:
				stick_id = -1
				stick_vec = Vector2.ZERO
			if touches.get(e.index) in ["shoot", "curve"]:
				_release_shot()
			touches.erase(e.index)
	elif e is InputEventScreenDrag and e.index == stick_id:
		var pull: Vector2 = e.position - stick_origin
		if pull.length() > 95.0:
			stick_origin = e.position - pull.normalized() * 95.0
		stick_vec = ((e.position - stick_origin) / 70.0).limit_length(1.0)
	elif e is InputEventScreenDrag and touches.has(e.index):
		# سحب الصباع من زرار للجري أو العكس من غير ما ترفعه
		var to := _near(e.position, 1.0)
		if to and to != touches[e.index] and (to == "sprint" or touches[e.index] == "sprint"):
			touches[e.index] = to
			_press(to)
	elif e is InputEventKey and not e.echo:
		var k: String = {KEY_X: "pass", KEY_C: "shoot", KEY_Z: "through", KEY_V: "lob", KEY_E: "r2", KEY_Q: "switch"}.get(e.keycode, "")
		if k and e.pressed:
			_press(k)
		elif k == "shoot":
			_release_shot()

## أقرب زرار للمسة
func _near(at: Vector2, reach: float) -> String:
	var found := ""
	var best := reach
	var all := buttons()
	for k in all:
		var d: float = at.distance_to(all[k][0]) / all[k][1]
		if d < best:
			best = d
			found = k
	return found

func _press(k: String) -> void:
	tapped[k] = true
	if k == "shoot" or k == "curve":
		curve_shot = k == "curve"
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
	if Engine.get_process_frames() % 2 == 0: # ٣٠ مرة في الثانية كفاية للأزرار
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
		"curve":
			draw_arc(p.call(-0.05, 0.12), r * 0.34, PI * 1.05, PI * 1.85, 20, col, w, true)
			_ellipse(p.call(0.3, -0.08), r * 0.12, col)
		"switch":
			draw_arc(c, r * 0.3, 0.3, PI - 0.3, 16, col, w, true)
			draw_arc(c, r * 0.3, PI + 0.3, TAU - 0.3, 16, col, w, true)
			_ellipse(p.call(0.3, 0.1), r * 0.09, col)
			_ellipse(p.call(-0.3, -0.1), r * 0.09, col)
		"r2":
			var star := PackedVector2Array()
			for i in 11:
				var d := Vector2.UP.rotated(i * PI / 5)
				star.append(c + d * r * (0.36 if i % 2 == 0 else 0.16))
			draw_polyline(star, col, w, true)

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
		var col := Color(0.55, 0.58, 0.64)
		var on := held(key)
		var r: float = b[1] * (0.92 if on else 1.0)
		var o: Vector2 = b[0]
		# لون صريح مريح للعين، وينور لما تدوس
		_ellipse(o, r, Color(0.9, 0.92, 0.95, 0.6) if on else Color(col, 0.34))
		draw_arc(o, r - 2.0, 0, TAU, 72, Color(1, 1, 1, 0.95 if on else 0.55), 4.0 if on else 2.5, true)
		_icon(key, o - Vector2(0, r * 0.2), r * 0.9, Color.WHITE)
		var at := o + Vector2(-r, r * 0.56)
		draw_string_outline(font, at, b[2], HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(r * 0.34), 6, Color(0, 0, 0, 0.45))
		draw_string(font, at, b[2], HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(r * 0.34), Color.WHITE)
	if shot_start >= 0:
		var p := clampf((Time.get_ticks_msec() - shot_start) / 800.0, 0.0, 1.0)
		var sb: Array = buttons().shoot
		draw_arc(sb[0], sb[1] + 12, -PI / 2, -PI / 2 + TAU * p, 48, Color.YELLOW.lerp(Color.RED, p), 9.0, true)
