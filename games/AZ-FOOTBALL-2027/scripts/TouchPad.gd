extends Control
## عصا تحكم + أزرار لمس (ولوحة مفاتيح للتجربة)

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

func buttons() -> Dictionary:
	var s := size
	return {"shoot": [s + Vector2(-130, -210), 70.0, "تسديد", Color("#e4572e")],
		"pass": [s + Vector2(-280, -120), 70.0, "تمرير", Color("#2e86de")],
		"sprint": [s + Vector2(-100, -70), 55.0, "جري", Color("#f2b134")],
		"through": [s + Vector2(-300, -285), 55.0, "بينية", Color("#27ae60")]}

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			for k in buttons():
				var b: Array = buttons()[k]
				if e.position.distance_to(b[0]) < b[1] * 1.15:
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
		var k: String = {KEY_X: "pass", KEY_C: "shoot", KEY_Z: "through"}.get(e.keycode, "")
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
	return k in touches.values() or (k == "sprint" and Input.is_key_pressed(KEY_SHIFT))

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
	draw_circle(c, 90, Color(1, 1, 1, 0.14))
	draw_circle(c + stick_vec * 70, 40, Color(1, 1, 1, 0.45))
	for k in buttons():
		var b: Array = buttons()[k]
		var col: Color = b[3]
		col.a = 0.85 if held(k) else 0.55
		draw_circle(b[0], b[1], col)
		draw_string(font, b[0] + Vector2(-b[1], 8), b[2], HORIZONTAL_ALIGNMENT_CENTER, b[1] * 2, 24)
	if shot_start >= 0:
		var p := clampf((Time.get_ticks_msec() - shot_start) / 800.0, 0.0, 1.0)
		draw_rect(Rect2(size.x - 230, size.y - 310, 200, 14), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(size.x - 230, size.y - 310, 200 * p, 14), Color.YELLOW.lerp(Color.RED, p))
