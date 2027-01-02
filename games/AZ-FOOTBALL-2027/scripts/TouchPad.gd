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
var shot_kind := "normal" # normal | curve | chip | low
var curve_side := 0.0
var shot_from := Vector2.ZERO
var shot_swipe := Vector2.ZERO
var pass_from := Vector2.ZERO
var pass_swipe := Vector2.ZERO
const SWIPE := 34.0
var defending := false
var keeping := false
var taps := {} # موجة صغيرة على الزرار لما تدوس: الاسم -> وقت اللمسة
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
	# تسديد وتمرير كبار، والمهارة والعرضية بالسحب من زرار التمرير
	var all := {"shoot": [at.call(-262, -172), 82.0 * sc, "ارتماء" if keeping else ("زحلقة" if defending else "تسديد"), Color("#e8489b")],
		"pass": [at.call(-98, -196), 80.0 * sc, "ضغط" if defending else "تمرير", Color("#2979ff")],
		"through": [at.call(-206, -340), 56.0 * sc, "بينية", Color("#16a85a")],
		"sprint": [at.call(-70, -54), 48.0 * sc, "جري", Color("#ff8f00")],
		"switch": [at.call(-360, -318), 44.0 * sc, "تبديل", Color("#7e57c2")]}
	for k in off_keys:
		all.erase(k)
	return all

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if not is_visible_in_tree(): # الأزرار المستخبية (قايمة ☰ مثلاً) ما تتضغطش
				return
			var near := _near(e.position, 1.25)
			if near:
				touches[e.index] = near
				if near == "shoot":
					shot_from = e.position
					shot_swipe = Vector2.ZERO
				elif near == "pass":
					pass_from = e.position
					pass_swipe = Vector2.ZERO
				_press(near)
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
			elif touches.get(e.index) == "pass":
				_release_pass()
			touches.erase(e.index)
	elif e is InputEventScreenDrag and e.index == stick_id:
		var pull: Vector2 = e.position - stick_origin
		if pull.length() > 95.0:
			stick_origin = e.position - pull.normalized() * 95.0
		stick_vec = ((e.position - stick_origin) / 70.0).limit_length(1.0)
	elif e is InputEventScreenDrag and touches.get(e.index) == "shoot":
		shot_swipe = e.position - shot_from
		_read_shot()
	elif e is InputEventScreenDrag and touches.get(e.index) == "pass":
		pass_swipe = e.position - pass_from
	elif e is InputEventKey and not e.echo:
		var k: String = {KEY_X: "pass", KEY_C: "shoot", KEY_Z: "through", KEY_V: "lob", KEY_E: "r2", KEY_Q: "switch"}.get(e.keycode, "")
		if k == "shoot":
			if e.pressed:
				shot_swipe = Vector2.ZERO
				_press(k)
			else:
				_release_shot()
		elif k and e.pressed:
			tapped[k] = true

## اتجاه السحب من زرار التسديد بيحدد نوعها
func _read_shot() -> void:
	curve_side = 0.0
	if shot_swipe.length() < SWIPE:
		shot_kind = "normal"
	elif absf(shot_swipe.x) > absf(shot_swipe.y):
		shot_kind = "curve"
		curve_side = signf(shot_swipe.x)
	else:
		shot_kind = "chip" if shot_swipe.y < 0 else "low"

func _release_pass() -> void:
	if pass_swipe.y < -SWIPE:
		tapped["r2"] = true # لفوق: مهارة
	elif pass_swipe.y > SWIPE:
		tapped["lob"] = true # لتحت: عرضية
	else:
		tapped["pass"] = true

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
	taps[k] = Time.get_ticks_msec()
	if Game.settings.vibrate and OS.has_feature("mobile"):
		Input.vibrate_handheld(14) # هزة خفيفة تحس بيها بالزرار
	if k == "shoot":
		shot_start = Time.get_ticks_msec()
		_read_shot()
	elif k != "pass": # التمرير بيتنفذ لما ترفع صباعك عشان نعرف سحبت فين
		tapped[k] = true

## صباعك على التمرير دلوقتي (من غير سحب لمهارة أو عرضية)
func aiming_pass() -> bool:
	return "pass" in touches.values() and absf(pass_swipe.y) <= SWIPE

func charge() -> float:
	return clampf((Time.get_ticks_msec() - shot_start) / 800.0, 0.15, 1.0) if shot_start >= 0 else -1.0

func _release_shot() -> void:
	if shot_start >= 0:
		tapped["shoot"] = true
		shot_power = charge()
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
	var smooth := 1.0 - exp(-_d * 22.0) # الضغطة بتغوص وترجع بنعومة
	for key in ["shoot", "pass", "through", "sprint", "switch"]:
		_down[key] = lerpf(_down.get(key, 0.0), 1.0 if held(key) else 0.0, smooth)
	_knob = _knob.lerp(stick_vec, 1.0 - exp(-_d * 30.0))
	queue_redraw()

var _down := {}
var _knob := Vector2.ZERO

## قرص زجاج: متدرج من النص للحرف ومنور من فوق
func _glass(c: Vector2, r: float, inner: Color, outer: Color) -> void:
	var n := 40
	for i in n:
		var a := Vector2.from_angle(TAU * i / n)
		var b := Vector2.from_angle(TAU * (i + 1) / n)
		draw_primitive(PackedVector2Array([c + Vector2(0, -r * 0.28), c + a * r, c + b * r]),
			PackedColorArray([inner, outer.lerp(inner, clampf(-a.y, 0, 1) * 0.5), outer.lerp(inner, clampf(-b.y, 0, 1) * 0.5)]), PackedVector2Array())

## راجل بيجري أو بيتزحلق
func _man(p: Callable, w: float, col: Color, sliding: bool) -> void:
	var limbs: Array = [[Vector2(0.12, -0.2), Vector2(-0.06, 0.08)], [Vector2(-0.06, 0.08), Vector2(0.2, 0.18), Vector2(0.14, 0.42)], [Vector2(-0.06, 0.08), Vector2(-0.22, 0.28), Vector2(-0.44, 0.24)], [Vector2(0.08, -0.14), Vector2(0.28, -0.04), Vector2(0.4, -0.16)], [Vector2(0.08, -0.14), Vector2(-0.18, -0.14), Vector2(-0.28, 0.02)]]
	var head := Vector2(0.18, -0.37)
	if sliding:
		limbs = [[Vector2(-0.22, -0.14), Vector2(-0.02, 0.14)], [Vector2(-0.02, 0.14), Vector2(0.22, 0.2), Vector2(0.48, 0.22)], [Vector2(-0.02, 0.14), Vector2(0.16, -0.06), Vector2(0.28, 0.14)], [Vector2(-0.18, -0.08), Vector2(-0.36, 0.08), Vector2(-0.42, 0.26)], [Vector2(-0.18, -0.08), Vector2(0.02, -0.22), Vector2(0.2, -0.26)]]
		head = Vector2(-0.34, -0.3)
	for limb in limbs:
		var pts := PackedVector2Array()
		for v in limb:
			pts.append(p.call(v.x, v.y))
			draw_circle(pts[-1], w * 0.5, col, true, -1.0, true)
		draw_polyline(pts, col, w, true)
	_ellipse(p.call(head.x, head.y), w * 1.15, col)

func _ellipse(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c, r, col, true, -1.0, true)

## كتابة صغيرة توضح السحب
func _hints() -> void:
	var all := buttons()
	var held_now := touches.values()
	var tag := func(at: Vector2, t: String, lit: bool) -> void:
		draw_string_outline(font, at + Vector2(-60, 0), t, HORIZONTAL_ALIGNMENT_CENTER, 120, 17, 6, Color(0, 0, 0, 0.6))
		draw_string(font, at + Vector2(-60, 0), t, HORIZONTAL_ALIGNMENT_CENTER, 120, 17, Color("#ffe14d") if lit else Color(1, 1, 1, 0.85))
	if all.has("shoot") and "shoot" in held_now and not defending and not keeping:
		var c: Vector2 = all.shoot[0]
		var r: float = all.shoot[1]
		tag.call(c + Vector2(0, -r - 24), "▲ ساقطة", shot_kind == "chip")
		tag.call(c + Vector2(0, r + 34), "▼ أرضية", shot_kind == "low")
		tag.call(c + Vector2(-r - 52, 6), "◀▶ مقوسة", shot_kind == "curve")

func _icon(k: String, c: Vector2, r: float, col: Color) -> void:
	var w := maxf(3.0, r * 0.1)
	var p := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * r
	if k == "sprint" or (k == "shoot" and defending):
		_man(p, w * 1.25, col, k == "shoot")
		return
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
	_glass(c, 104, Color(1, 1, 1, 0.14), Color(0.05, 0.07, 0.12, 0.42))
	draw_arc(c, 104, 0, TAU, 72, Color(1, 1, 1, 0.42), 2.5, true)
	for i in 4: # أسهم الاتجاهات
		var d := Vector2.from_angle(i * PI / 2)
		var side := d.orthogonal() * 10.0
		var lit := _knob.length() > 0.3 and _knob.normalized().dot(d) > 0.7
		draw_colored_polygon(PackedVector2Array([c + d * 94, c + d * 80 + side, c + d * 80 - side]), Color(1, 1, 1, 0.95 if lit else 0.45))
	var k := c + _knob * 66
	_ellipse(k + Vector2(0, 6), 46, Color(0, 0, 0, 0.28))
	_glass(k, 46, Color(1, 1, 1, 0.98), Color(0.72, 0.76, 0.84, 0.95))
	draw_arc(k, 45, 0, TAU, 56, Color(1, 1, 1, 0.9), 2.0, true)
	var all := buttons()
	for key in all:
		var b: Array = all[key]
		var press: float = _down.get(key, 0.0)
		var r: float = b[1] * (1.0 - 0.09 * press)
		var o: Vector2 = b[0] + Vector2(0, 3.0 * press)
		# رمادي شفاف زي الزجاج
		for i in 3: # ظل ناعم بيدي عمق
			_ellipse(b[0] + Vector2(0, 5.0 + i * 3.0), b[1] * (1.02 + i * 0.04), Color(0, 0, 0, 0.12))
		_ellipse(o, r + 5.0, Color(0.04, 0.05, 0.09, 0.5)) # إطار غامق يفصل الزرار عن النجيلة
		if press > 0.01:
			draw_arc(o, r + 10.0, 0, TAU, 72, Color(1, 1, 1, 0.45 * press), 9.0, true)
		_glass(o, r, Color(0.96, 0.98, 1.0, 0.44 + 0.34 * press), Color(0.2, 0.23, 0.3, 0.5).lerp(Color(0.75, 0.8, 0.88, 0.7), press))
		draw_arc(o, r - 1.5, 0, TAU, 72, Color(1, 1, 1, 0.75 + 0.25 * press), 2.5 + 1.5 * press, true)
		draw_arc(o, r - 8.0, PI * 1.12, PI * 1.88, 36, Color(1, 1, 1, 0.65), 4.0, true)
		draw_arc(o, r - 8.0, PI * 0.2, PI * 0.8, 24, Color(1, 1, 1, 0.18), 2.0, true)
		draw_arc(o, r - 14.0, 0, TAU, 60, Color(1, 1, 1, 0.16), 1.5, true)
		var since: float = (Time.get_ticks_msec() - int(taps.get(key, -1000))) / 260.0
		if since < 1.0: # الموجة
			draw_arc(o, r + 26.0 * since, 0, TAU, 72, Color(1, 1, 1, 0.7 * (1.0 - since)), 5.0 * (1.0 - since) + 1.0, true)
		_icon(key, o - Vector2(0, r * 0.2), r * 0.9, Color.WHITE)
		var at := o + Vector2(-r, r * 0.58)
		draw_string_outline(font, at, b[2], HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(r * 0.34), 6, Color(0, 0, 0, 0.45))
		draw_string(font, at, b[2], HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(r * 0.34), Color.WHITE)
	_hints()
	if shot_start >= 0:
		var p := clampf((Time.get_ticks_msec() - shot_start) / 800.0, 0.0, 1.0)
		var sb: Array = buttons().shoot
		draw_arc(sb[0], sb[1] + 12, -PI / 2, -PI / 2 + TAU * p, 48, Color.YELLOW.lerp(Color.RED, p), 9.0, true)
