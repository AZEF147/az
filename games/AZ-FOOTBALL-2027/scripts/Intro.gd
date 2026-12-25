class_name Intro
extends Control
## فتحة اللعبة: ستاد ليلي 3D، لاعب بيسدد، الكاميرا بتلف، وبعدها الشعار

signal start

var cam: Camera3D
var ball: MeshInstance3D
var striker: Footballer
var others: Array[Footballer] = []
var t := 0.0
var kicked := false
var ready_to_go := false
var flash: ColorRect

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stadium()
	var shade := TextureRect.new() # تعتيم من تحت عشان الكلام يبان
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.02, 0.08, 0.0))
	grad.set_color(1, Color(0.02, 0.02, 0.08, 0.93))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0.4)
	tex.fill_to = Vector2(0, 1)
	shade.texture = tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var view := get_viewport_rect().size
	var emblem := TextureRect.new()
	emblem.texture = load("res://icon.png")
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.size = Vector2(170, 170)
	emblem.position = Vector2(36, -200)
	emblem.pivot_offset = emblem.size / 2
	add_child(emblem)
	var title := _text("AZ FOOTBALL", 92, Color.WHITE, view.y - 250)
	var year := _text("2027", 70, Color("#2ff0a8"), view.y - 148)
	var studio := _text("AZ FUTURE STUDIO", 24, Color("#57d7ff"), 24)
	var tap := _text("اضغط للبدء", 28, Color("#ffcb3d"), view.y - 58)
	for l in [title, year, studio, tap]:
		l.modulate.a = 0.0
	title.position.x = -view.x
	year.position.x = view.x
	var tw := create_tween()
	tw.tween_property(studio, "modulate:a", 1.0, 0.6)
	tw.tween_interval(0.9)
	tw.tween_property(emblem, "position:y", 28.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(title, "position:x", 0.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(title, "modulate:a", 1.0, 0.3)
	tw.parallel().tween_property(year, "position:x", 0.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(year, "modulate:a", 1.0, 0.3)
	tw.tween_callback(func():
		ready_to_go = true
		var blink := tap.create_tween().set_loops()
		blink.tween_property(tap, "modulate:a", 1.0, 0.6)
		blink.tween_property(tap, "modulate:a", 0.25, 0.6))
	flash = ColorRect.new()
	flash.color = Color(1, 1, 1, 0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(flash)
	var all := Button.new()
	all.flat = true
	all.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed"]:
		all.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.pressed.connect(func(): start.emit())
	add_child(all)

func _text(s: String, size_px: int, c: Color, y: float) -> Label:
	var l := Label.new()
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", load("res://fonts/bold.tres"))
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color("#190d3a"))
	l.add_theme_constant_override("outline_size", size_px / 7)
	l.position = Vector2(0, y)
	l.size.x = get_viewport_rect().size.x
	add_child(l)
	return l

func _stadium() -> void:
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(holder)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	holder.add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#080a22")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9fa8e0")
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	for i in 16: # نجيلة مقلمة
		_box(root, Vector3(3, 0.2, 40), Vector3(-22.5 + i * 3, -0.1, -4), Color("#1f7d3d") if i % 2 == 0 else Color("#269349"))
	_box(root, Vector3(48, 0.02, 0.14), Vector3(0, 0.01, -5), Color.WHITE)
	var colors := [Color("#ff4f7b"), Color("#2f8cff"), Color("#2ff0a8"), Color("#ffcb3d"), Color("#e9ecff")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for row in 7: # المدرجات
		_box(root, Vector3(48, 0.7, 1.0), Vector3(0, 0.35 + row * 0.7, -13.0 - row), Color("#1b1d44"))
		for i in 70:
			_box(root, Vector3(0.36, 0.55, 0.3), Vector3((i - 35) * 0.62 + rng.randf_range(-0.1, 0.1), 1.0 + row * 0.7, -12.8 - row), colors[rng.randi() % colors.size()].darkened(rng.randf_range(0.25, 0.65)))
	for i in 12:
		_box(root, Vector3(3.8, 0.8, 0.2), Vector3((i - 5.5) * 4.0, 0.4, -11.8), Color("#3a1d8c") if i % 2 == 0 else Color("#0f8f66"))
	for x in [-14.0, 0.0, 14.0]: # كشافات
		for k in 8:
			var lamp := _box(root, Vector3(0.5, 0.35, 0.2), Vector3(x + (k % 4) * 0.65 - 1.0, 9.0 + int(k / 4) * 0.5, -20.0), Color("#fdfcff"))
			var mat: StandardMaterial3D = lamp.mesh.material
			mat.emission_enabled = true
			mat.emission = Color("#fff8e0")
			mat.emission_energy_multiplier = 2.0
	striker = _player(root, Color("#d81f45"), Vector3(-1.2, 0, 0), 0.0, 10)
	others.append(_player(root, Color("#d81f45"), Vector3(-4.2, 0, -3.2), -PI / 2, 7))
	others.append(_player(root, Color("#d81f45"), Vector3(3.8, 0, -3.8), -PI / 2, 9))
	ball = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.17
	sm.height = 0.34
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color.WHITE
	sm.material = bm
	ball.mesh = sm
	ball.position = Vector3(-0.55, 0.17, 0.05)
	root.add_child(ball)
	cam = Camera3D.new()
	cam.fov = 52
	root.add_child(cam)
	_aim_camera()

func _player(root: Node3D, c: Color, pos: Vector3, yaw: float, n: int) -> Footballer:
	var p := Footballer.new()
	p.data = {"name": ""}
	p.build(c, Color("#f2f2f2"), false)
	p.number(n, Color.WHITE)
	p.position = pos
	p.rotation.y = yaw
	root.add_child(p)
	return p

func _box(root: Node3D, size_v: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size_v
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	root.add_child(mi)
	return mi

func _aim_camera() -> void:
	var k := smoothstep(0.0, 3.2, t)
	var drift := sin(t * 0.25) * 1.2
	var from := Vector3(-4.0, 0.7, 2.4)
	var to := Vector3(0.6 + drift, 1.8, 5.8)
	cam.position = from.lerp(to, k)
	cam.look_at(Vector3(-0.7, 0.7, 0.0).lerp(Vector3(0.0, 1.0, -2.0), k))

func _process(delta: float) -> void:
	t += delta
	_aim_camera()
	for i in others.size():
		others[i].idle(t + i * 2.0, false)
	striker.animate(delta)
	if not kicked and t > 1.3:
		kicked = true
		striker.kick()
		create_tween().tween_property(flash, "color:a", 0.0, 0.5).from(0.5).set_delay(0.12)
	if kicked and t > 1.42: # الكرة طايرة ناحية المدرج
		var s := t - 1.42
		if s < 1.4:
			ball.position = Vector3(-0.55 + s * 6.0, 0.17 + s * 5.0 - s * s * 2.2, 0.05 - s * 7.0)
			ball.rotate_z(-delta * 14.0)
