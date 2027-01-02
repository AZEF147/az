class_name Intro
extends Control
## فتحة اللعبة: ملعب حقيقي بأطقم ناديين، تمريرة وتسديدة وتصدي وبعدها جول

signal start

var cam: Camera3D
var ball: MeshInstance3D
var striker: Footballer
var passer: Footballer
var winger: Footballer
var keeper: Footballer
var chasers: Array[Footballer] = []
var teams: Array = []
var word: Label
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
	grad.set_color(1, Color(0.02, 0.02, 0.08, 0.6))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0.65)
	tex.fill_to = Vector2(0, 1)
	shade.texture = tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var view := get_viewport_rect().size
	var lw := minf(430.0, view.x * 0.34)
	var logo := TextureRect.new()
	logo.texture = load("res://art/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.size = Vector2(lw, lw * 0.39)
	logo.position = Vector2(18, 10)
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
	word = _text("", 74, Color("#ffd23f"), view.y * 0.68)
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
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#aab6d8")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.tonemap_exposure = 0.9
	Fx.sky(env, 1)
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	for d in [[Vector3(-48, 30, 0), 0.85, true], [Vector3(-24, 180, 0), 0.4, false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = d[0]
		sun.light_energy = d[1]
		sun.shadow_enabled = d[2] and Game.quality() > 1
		sun.directional_shadow_max_distance = 60.0
		root.add_child(sun)
	# ناديين حقيقيين كل مرة، بألوان أطقمهم
	var pool: Array = []
	for l in Game.world.leagues.slice(0, 5):
		pool.append_array(l.clubs.slice(0, 5))
	var first: Dictionary = pool.pick_random()
	var second: Dictionary = pool.pick_random()
	while second.name == first.name or Color(second.color).is_equal_approx(Color(first.color)):
		second = pool.pick_random()
	teams = [first, second]
	var a := Signing.colours(first)
	var b := Signing.colours(second)
	Stadium.grass(root, false)
	var box := func(size_v: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
		return _box(root, size_v, pos, c)
	# المدرجات ورا المرمى: نفس استاد الماتش بعد ما نلفه ربع لفة
	var stands := Node3D.new()
	stands.rotation.y = -PI / 2
	root.add_child(stands)
	var turned := func(size_v: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
		return _box(stands, size_v, pos, c)
	Stadium.crowd(stands, [a[0], b[0]], 52.5, 34.0, turned, Sponsors.for_club(str(first.name)), str(first.name), true, -1)
	var white := Color("#eef2ee")
	for z in [-34.0, 34.0]:
		box.call(Vector3(105, 0.02, 0.15), Vector3(0, 0.006, z), white)
	for x in [-52.5, 52.5, 0.0]:
		box.call(Vector3(0.15, 0.02, 68), Vector3(x, 0.006, 0), white)
	for m in [[16.5, 20.16], [5.5, 9.16]]:
		box.call(Vector3(0.15, 0.02, m[1] * 2), Vector3(52.5 - m[0], 0.007, 0), white)
		for z in [-1.0, 1.0]:
			box.call(Vector3(m[0], 0.02, 0.15), Vector3(52.5 - m[0] / 2.0, 0.007, m[1] * z), white)
	Stadium.goal(root, 52.5, 1.0, 3.66, 2.44)
	passer = _player(root, a, 10, Vector3.ZERO)
	striker = _player(root, a, 9, Vector3.ZERO)
	winger = _player(root, a, 7, Vector3.ZERO)
	chasers = [_player(root, b, 4, Vector3.ZERO), _player(root, b, 5, Vector3.ZERO)]
	var gk_kit := [Color("#d4e021"), Color("#15171d"), 0]
	keeper = _player(root, gk_kit, 1, Vector3.ZERO)
	keeper.keeper = true
	ball = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.15
	sm.height = 0.3
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color.WHITE
	bm.emission_enabled = true
	bm.emission = Color(0.25, 0.25, 0.25)
	sm.material = bm
	ball.mesh = sm
	root.add_child(ball)
	cam = Camera3D.new()
	cam.fov = 46
	root.add_child(cam)
	_reset()
	_aim_camera(1.0)

func _player(root: Node3D, kit: Array, n: int, pos: Vector3) -> Footballer:
	var p := Footballer.new()
	p.data = {"name": ""}
	p.hero = true
	p.build(kit[0], kit[1], false, kit[1], kit[2])
	p.number(n, Color.BLACK if kit[0].get_luminance() > 0.5 else Color.WHITE)
	p.position = pos
	root.add_child(p)
	return p

func _box(root: Node3D, size_v: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size_v
	mi.mesh = bm
	mi.material_override = Footballer.mat(c)
	mi.position = pos
	root.add_child(mi)
	return mi

const CYCLE := 9.0
## الكرة بتمشي في مراحل: [من وقت، لوقت، من، لـ، ارتفاع القوس]
const PATH := [
	[1.3, 2.3, Vector3(31.4, 0.15, 7.6), Vector3(39.0, 0.15, -2.0), 0.2], # تمريرة
	[2.9, 3.55, Vector3(39.6, 0.15, -2.1), Vector3(51.4, 1.25, -2.4), 0.9], # تسديدة
	[3.55, 4.6, Vector3(51.4, 1.25, -2.4), Vector3(43.6, 0.15, 4.6), 2.1], # الحارس طلعها
	[5.1, 5.65, Vector3(43.9, 0.15, 4.5), Vector3(53.6, 0.55, -2.6), 0.5], # المتابعة: جول
]
var step := 0

func _reset() -> void:
	step = 0
	if word:
		word.text = ""
	ball.position = Vector3(25.6, 0.15, 8.2)
	var put := func(p: Footballer, at: Vector3, face: Vector3):
		p.position = at
		p.facing = face.normalized()
		p.rotation.y = atan2(-p.facing.z, p.facing.x)
		p.vel = Vector3.ZERO
		p.cheer = 0.0
	put.call(passer, Vector3(25.0, 0, 8.4), Vector3(1, 0, -0.1))
	put.call(striker, Vector3(33.0, 0, -4.0), Vector3(1, 0, 0.2))
	put.call(winger, Vector3(36.0, 0, 11.0), Vector3(1, 0, -0.4))
	put.call(keeper, Vector3(51.6, 0, 0.0), Vector3(-1, 0, 0))
	put.call(chasers[0], Vector3(35.5, 0, 1.0), Vector3(1, 0, -0.3))
	put.call(chasers[1], Vector3(40.0, 0, 7.0), Vector3(-1, 0, 0))

func _run(p: Footballer, to: Vector3, speed: float, delta: float, face := Vector3.ZERO) -> void:
	var gap := to - p.position
	gap.y = 0.0
	var want := gap.normalized() * minf(speed, gap.length() * 4.0) if gap.length() > 0.15 else Vector3.ZERO
	p.vel = p.vel.move_toward(want, 22.0 * delta)
	p.position += p.vel * delta
	if p.vel.length() > 0.8:
		p.facing = p.vel.normalized()
	elif face != Vector3.ZERO:
		p.facing = (face - p.position).normalized()

func _aim_camera(mix: float) -> void:
	var b := ball.position
	var at := Vector3(clampf(b.x - 8.0, 22.0, 40.0), 2.9, 12.5)
	var look := Vector3(clampf(b.x + 1.5, 30.0, 48.0), 1.0, b.z * 0.35)
	cam.position = cam.position.lerp(at, mix)
	cam.look_at(look)

## تمريرة، استلام، تسديدة، الحارس يطير يطلعها، والمتابعة جول — وبيتعاد
func _process(delta: float) -> void:
	delta = minf(delta, 0.05) # أول كام فريم تقيلين: منعديش جزء من الحركة
	var before := fmod(t, CYCLE)
	t += delta
	var c := fmod(t, CYCLE)
	if c < before:
		_reset()
	var hit := func(at: float) -> bool: return before < at and c >= at
	if c < 1.3:
		_run(passer, Vector3(31.0, 0, 7.8), 5.2, delta)
		ball.position = passer.position + Vector3(0.6 + 0.12 * sin(t * 11.0), 0.15, -0.1)
	else:
		_run(passer, Vector3(37.0, 0, 7.0), 3.0, delta, ball.position)
	if hit.call(1.15):
		passer.kick()
	_run(striker, Vector3(38.8, 0, -2.0) if c < 5.6 else Vector3(41.0, 0, 2.0), 5.6, delta, ball.position)
	if hit.call(2.75):
		striker.kick()
	if hit.call(3.05): # الحارس بيقرا الزاوية ويطير ليها
		keeper.dive(1.0, 1.25, -2.4 - keeper.position.z)
	if hit.call(5.25): # اتأخر على المتابعة
		keeper.dive(1.0, 0.5, -1.4)
	if c < 3.0:
		_run(keeper, Vector3(51.6, 0, clampf(ball.position.z * 0.25, -1.5, 1.5)), 2.0, delta, ball.position)
	elif c > 4.4 and c < 5.25:
		_run(keeper, Vector3(51.4, 0, 0.6), 4.0, delta, ball.position)
	else:
		keeper.vel = Vector3.ZERO
	_run(winger, Vector3(44.0, 0, 4.5) if c < 5.1 else winger.position, 5.0, delta, ball.position)
	if hit.call(4.95):
		winger.kick()
	_run(chasers[0], striker.position + Vector3(-1.6, 0, 0.9) if c < 5.6 else chasers[0].position, 4.6, delta, ball.position)
	_run(chasers[1], winger.position + Vector3(1.4, 0, -0.8) if c > 4.0 and c < 5.6 else chasers[1].position, 3.6, delta, ball.position)
	for s in PATH:
		if c >= s[0] and c < s[1]:
			var u: float = (c - s[0]) / (s[1] - s[0])
			ball.position = s[2].lerp(s[3], u) + Vector3(0, sin(u * PI) * s[4], 0)
			ball.rotate_z(-delta * 14.0)
	if c >= 5.65: # في الشبكة
		ball.position = ball.position.lerp(Vector3(53.5, 0.15, -2.5), 1.0 - exp(-delta * 7.0))
		winger.cheer = 0.2
		winger.facing = Vector3(-0.3, 0, 1).normalized()
	if hit.call(3.6):
		word.text = "تصدي عالمي!"
	if hit.call(4.9):
		word.text = ""
	if hit.call(5.7):
		word.text = "جـــووول!"
		flash.color.a = 0.5
	flash.color.a = maxf(0.0, flash.color.a - delta * 1.6)
	keeper.watch = ball.position
	for p in [passer, striker, winger, keeper, chasers[0], chasers[1]]:
		p.animate(delta)
	_aim_camera(1.0 - exp(-delta * 3.0))
