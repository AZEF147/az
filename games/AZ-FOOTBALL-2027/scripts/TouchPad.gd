extends Control
## أزرار لمس بأسلوب ألعاب الكرة + R1 و R2 (ولوحة مفاتيح للتجربة)

var stick_id := -1
var stick_origin := Vector2.ZERO
var stick_vec := Vector2.ZERO
var touches := {}
var tapped := {}
var shot_start := -1.0
var shot_power := -1.0
var font: Font = load("res://fonts/DejaVuSans-Bold.ttf")

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## المفتاح: [المركز، نصف القطر، النص، اللون، رمز]
func buttons() -> Dictionary:
	var s := size
	return {"shoot": [s + Vector2(-105, -185), 64.0, "تسديد", Color("#ff4d5a"), "○"],
		"pass": [s + Vector2(-205, -85), 64.0, "تمرير", Color("#3fa9ff"), "✕"],
		"through": [s + Vector2(-225, -275), 52.0, "بينية", Color("#35d07f"), "△"],
		"lob": [s + Vector2(-325, -180), 52.0, "عرضية", Color("#ff7ad9"), "□"],
		"sprint": [s + Vector2(-70, -325), 50.0, "جري", Color("#ffc233"), "R1"],
		"r2": [s + Vector2(-75, -65), 56.0, "مهارة", Color("#c084fc"), "R2"]}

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

func _draw() -> void:
	var c := stick_origin if stick_id >= 0 else Vector2(170, size.y - 160)
	draw_circle(c, 95, Color(0, 0, 0, 0.25))
	draw_arc(c, 95, 0, TAU, 48, Color(1, 1, 1, 0.55), 3.0, true)
	for i in 4:
		var d := Vector2.RIGHT.rotated(i * PI / 2)
		draw_colored_polygon(PackedVector2Array([c + d * 86, c + d.rotated(0.16) * 70, c + d.rotated(-0.16) * 70]), Color(1, 1, 1, 0.6))
	draw_circle(c + stick_vec * 70, 40, Color(0.95, 0.97, 1, 0.75))
	draw_arc(c + stick_vec * 70, 28, 0, TAU, 32, Color(0.2, 0.3, 0.45, 0.8), 3.0, true)
	for k in buttons():
		var b: Array = buttons()[k]
		var col: Color = b[3]
		var on := held(k)
		var r: float = b[1] * (0.93 if on else 1.0)
		draw_circle(b[0], r, Color(col, 0.75) if on else Color(0.03, 0.06, 0.12, 0.6))
		draw_arc(b[0], r, 0, TAU, 48, col, 5.0, true)
		draw_string(font, b[0] + Vector2(-r, -4), b[4], HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(r * 0.5), Color.WHITE if on else col)
		draw_string(font, b[0] + Vector2(-r, r * 0.55), b[2], HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(r * 0.32))
	if shot_start >= 0:
		var p := clampf((Time.get_ticks_msec() - shot_start) / 800.0, 0.0, 1.0)
		draw_rect(Rect2(size.x - 300, size.y - 370, 180, 16), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(size.x - 298, size.y - 368, 176 * p, 12), Color.YELLOW.lerp(Color.RED, p))
