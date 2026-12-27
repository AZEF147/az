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
	var lw := minf(760.0, view.x * 0.62)
	var logo := TextureRect.new()
	logo.texture = load("res://art/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.size = Vector2(lw, lw * 0.39)
	logo.position = Vector2((view.x - lw) / 2.0, view.y - lw * 0.39 - 64)
	logo.pivot_offset = logo.size / 2.0
	logo.scale = Vector2.ONE * 2.4
	logo.modulate.a = 0.0
	add_child(logo)
	var studio := _text("AZ FUTURE STUDIO تقدّم", 28, Color("#57d7ff"), view.y * 0.42)
	var tap := _text("اضغط للبدء", 26, Color("#c8ff2e"), view.y - 54)
	for l in [studio, tap]:
		l.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(studio, "modulate:a", 1.0, 0.5)
	tw.tween_interval(0.5)
	tw.tween_property(studio, "modulate:a", 0.0, 0.3)
	tw.tween_property(logo, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(logo, "modulate:a", 1.0, 0.25)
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
	_goal(root)
	striker = _player(root, Color("#d81f45"), Vector3(-4.6, 0, 1.1), 0.0, 10)
	others.append(_player(root, Color("#d81f45"), Vector3(-4.2, 0, -3.2), -PI / 2, 7))
	others.append(_player(root, Color("#d81f45"), Vector3(2.0, 0, -5.4), -PI / 2, 9))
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
	var from := Vector3(-5.6, 1.4, 4.6)
	var to := Vector3(0.4 + drift, 2.0, 7.0)
	cam.position = from.lerp(to, k)
	cam.look_at(Vector3(-0.7, 0.7, 0.0).lerp(Vector3(1.2, 1.0, -1.6), k))

const CYCLE := 6.5
var bvel := Vector3.ZERO
var scored := false

## لاعب بيجري على الكرة ويشوطها في الشبكة ويحتفل، والمشهد بيتعاد
func _process(delta: float) -> void:
	delta = minf(delta, 0.05) # أول كام فريم تقيلين: منعديش جزء من الحركة
	t += delta
	_aim_camera()
	for i in others.size():
		others[i].idle(t + i * 2.0, false)
	var c := fmod(t, CYCLE)
	if c < delta: # بداية لفة جديدة
		kicked = false
		scored = false
		striker.cheer = 0.0
		striker.position = Vector3(-4.6, 0, 1.1)
		ball.position = Vector3(-0.55, 0.17, 0.05)
		bvel = Vector3.ZERO
	var spot := Vector3(-1.05, 0, 0.1)
	var to := spot - striker.position
	if not kicked:
		striker.vel = to.normalized() * minf(4.2, to.length() * 6.0 + 0.6) if c > 0.5 and to.length() > 0.12 else Vector3.ZERO
		striker.position += striker.vel * delta
		striker.facing = to.normalized() if striker.vel.length() > 1.0 else Vector3(1, 0, -0.35).normalized()
		if c > 0.7 and to.length() < 0.55:
			kicked = true
			striker.kick()
			bvel = Vector3(9.0, 4.3, -3.6)
	else:
		striker.vel = striker.vel.move_toward(Vector3.ZERO, 14.0 * delta)
		striker.position += striker.vel * delta
		if c > 2.6:
			striker.cheer = 0.2
			striker.facing = Vector3(0.1, 0, 1).normalized()
		bvel.y -= 9.8 * delta
		ball.position += bvel * delta
		if ball.position.y < 0.17:
			ball.position.y = 0.17
			bvel.y = absf(bvel.y) * 0.45
			bvel.x *= 0.8
			bvel.z *= 0.8
		if not scored and ball.position.x > 6.3: # الشبكة مسكت الكرة
			scored = true
			ball.position.x = 6.3
			bvel = Vector3(-0.8, 0.0, 0.0)
		ball.rotate_z(-delta * bvel.length() * 2.0)
	striker.animate(delta)

func _goal(root: Node3D) -> void:
	var white := Color("#f4f6ff")
	for z in [-4.2, -0.6]:
		_box(root, Vector3(0.12, 2.44, 0.12), Vector3(5.4, 1.22, z), white)
	_box(root, Vector3(0.12, 0.12, 3.72), Vector3(5.4, 2.44, -2.4), white)
	for i in 13: # خيوط الشبكة
		_box(root, Vector3(0.015, 2.4, 0.015), Vector3(6.55, 1.2, -4.2 + i * 0.3), Color("#aeb6d8"))
	for i in 9:
		_box(root, Vector3(0.015, 0.015, 3.6), Vector3(6.55, 0.15 + i * 0.28, -2.4), Color("#aeb6d8"))
