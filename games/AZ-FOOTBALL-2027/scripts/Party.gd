class_name Party
extends Control
## فيديو قصير لاحتفال الفريق بالبطولة

signal done

var kind := "league"
var club := {}
var hero := ""
var cam: Camera3D
var people: Array[Footballer] = []
var cup: Node3D
var t := 0.0
var ended := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	StadiumSet.sky(env)
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 22, 0)
	sun.light_energy = 0.82
	sun.light_color = Color("#fff1da")
	sun.shadow_enabled = Game.quality() > 0
	sun.directional_shadow_max_distance = 30.0
	root.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, -130, 0)
	fill.light_energy = 0.2
	fill.light_color = Color("#bcd2ff")
	root.add_child(fill)
	var col := Color(club.color)
	var other := Color("#f2f2f2") if col.get_luminance() < 0.5 else Color("#17181c")
	StadiumSet.build(root, col, other, club.name, 0.0, 19.0)
	_stage(root, col)
	StadiumSet.beams(root, -9.0, 0.5, [col.lightened(0.4), Color("#ffe6a0"), Color.WHITE])
	StadiumSet.fireworks(root, -13.0, 6.0, [Color("#ffd36a"), col.lightened(0.35), Color("#7fe8ff"), Color.WHITE])
	for s in [-1.0, 1.0]:
		StadiumSet.sparks(root, Vector3(s * 5.3, 0.62, 1.5))
		StadiumSet.sparks(root, Vector3(s * 4.3, 0.62, -1.6))
	# [المكان، الحركة]: الكابتن في النص، وصف قدام راكع، وصف ورا على درجة أعلى
	var spots := [[Vector3(0, 0.6, 0.75), ""],
		[Vector3(-1.15, 0.6, 1.3), "kneel"], [Vector3(1.15, 0.6, 1.3), "kneel"], [Vector3(-2.35, 0.6, 1.2), "kneel"], [Vector3(2.35, 0.6, 1.2), "kneel"],
		[Vector3(-1.45, 0.6, 0.1), "victory"], [Vector3(1.45, 0.6, 0.1), "clap"], [Vector3(-2.75, 0.6, 0.0), "fist"], [Vector3(2.75, 0.6, 0.0), "victory"],
		[Vector3(-3.6, 0.6, 0.8), "clap"], [Vector3(3.6, 0.6, 0.8), "fist"],
		[Vector3(-0.6, 0.95, -1.1), "jump"], [Vector3(0.6, 0.95, -1.1), "victory"], [Vector3(-1.9, 0.95, -1.1), "clap"], [Vector3(1.9, 0.95, -1.1), "jump"],
		[Vector3(-3.2, 0.95, -1.1), "victory"], [Vector3(3.2, 0.95, -1.1), "clap"]]
	for i in spots.size():
		var p := Footballer.new()
		p.data = {"name": ""}
		p.hero = true
		p.lite = i > 0
		p.build(col, other)
		p.medal()
		p.position = spots[i][0]
		p.facing = Vector3(0, 0, 1)
		p.rotation.y = -PI / 2
		root.add_child(p)
		if spots[i][1] != "":
			p.act(spots[i][1], 99.0)
		p._t = randf() * 6.0
		people.append(p)
	cup = Gala._trophy(kind)
	cup.scale = Vector3.ONE * 1.3
	root.add_child(cup)
	for c in [col, Color("#ffcb3d"), Color.WHITE]:
		var fx := CPUParticles3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.1, 0.16)
		var m := _mat(c, false)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		q.material = m
		fx.mesh = q
		fx.amount = 140
		fx.lifetime = 4.0
		fx.preprocess = 2.0
		fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		fx.emission_box_extents = Vector3(9, 0.2, 4)
		fx.position = Vector3(0, 7, 0)
		fx.direction = Vector3(0, -1, 0)
		fx.gravity = Vector3(0, -0.8, 0)
		fx.initial_velocity_min = 0.5
		fx.initial_velocity_max = 1.6
		fx.angular_velocity_min = -200.0
		fx.angular_velocity_max = 200.0
		root.add_child(fx)
	cam = Camera3D.new()
	cam.fov = 42
	root.add_child(cam)
	cam.current = true
	var title := Label.new()
	title.text = "%s\n%s — %s" % ["أبطال!", Game.comp_name(kind), club.name]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", load("res://fonts/bold.tres"))
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color("#ffe27a"))
	title.add_theme_color_override("font_outline_color", Color("#0b0a20"))
	title.add_theme_constant_override("outline_size", 14)
	add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 20
	var skip := Button.new()
	skip.text = "متابعة  ⏩"
	skip.custom_minimum_size = Vector2(240, 60)
	add_child(skip)
	skip.position = get_viewport_rect().size - Vector2(270, 90)
	skip.pressed.connect(_end)
	var a := AudioStreamPlayer.new()
	a.stream = load("res://audio/goal.wav")
	add_child(a)
	a.play()

## منصة التتويج: دورين بحرف دهبي وشريط ليد وشاشة وقوس
func _stage(root: Node3D, col: Color) -> void:
	var gold := Color("#e8b73c")
	var navy := Color("#121a3f")
	StadiumSet.box(root, Vector3(11.6, 0.56, 4.4), Vector3(0, 0.28, 0), navy)
	StadiumSet.box(root, Vector3(11.3, 0.04, 4.1), Vector3(0, 0.58, 0), Color("#1d2a63"))
	StadiumSet.box(root, Vector3(8.2, 0.36, 1.2), Vector3(0, 0.77, -1.1), navy)
	StadiumSet.lit(root, Vector3(8.24, 0.05, 1.24), Vector3(0, 0.93, -1.1), gold)
	for y in [0.57, 0.04]:
		StadiumSet.lit(root, Vector3(11.66, 0.05, 4.46), Vector3(0, y, 0), gold)
	StadiumSet.lit(root, Vector3(11.68, 0.07, 4.48), Vector3(0, 0.45, 0), col.lightened(0.25))
	var front := Label3D.new()
	front.text = "★  AZ FOOTBALL 2027  •  Az future studio  ★"
	front.font = load("res://fonts/bold.tres")
	front.font_size = 64
	front.pixel_size = 0.0042
	front.modulate = Color("#ffe9a8")
	front.position = Vector3(0, 0.24, 2.26)
	root.add_child(front)
	# الشاشة والقوس ورا الفريق
	StadiumSet.lit(root, Vector3(7.6, 2.5, 0.1), Vector3(0, 2.25, -2.15), gold)
	StadiumSet.lit(root, Vector3(7.46, 2.36, 0.12), Vector3(0, 2.25, -2.14), col.darkened(0.62))
	var word := Label3D.new()
	word.text = "CHAMPIONS"
	word.font = load("res://fonts/bold.tres")
	word.font_size = 160
	word.pixel_size = 0.0056
	word.modulate = Color("#ffe27a")
	word.outline_size = 0
	word.position = Vector3(0, 3.0, -2.05)
	root.add_child(word)
	for s in [-1.0, 1.0]:
		var logo := Sprite3D.new()
		logo.texture = load("res://art/logo.png")
		logo.pixel_size = 0.8 / logo.texture.get_height()
		logo.position = Vector3(s * 2.5, 2.15, -2.05)
		root.add_child(logo)
		StadiumSet.box(root, Vector3(0.34, 4.2, 0.34), Vector3(s * 4.35, 2.1, -2.0), navy)
		StadiumSet.lit(root, Vector3(0.07, 4.0, 0.36), Vector3(s * 4.35, 2.1, -1.99), gold)
		for i in 5:
			Gala._ball(root, 0.13, Gala._mat(Color("#fff3c8"), 0.0, 2.0), Vector3(s * 4.35, 0.9 + i * 0.75, -1.78))
	StadiumSet.box(root, Vector3(9.04, 0.3, 0.3), Vector3(0, 4.3, -2.0), navy)
	StadiumSet.lit(root, Vector3(9.0, 0.06, 0.32), Vector3(0, 4.3, -1.99), gold)

func _mat(c: Color, metal: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if metal:
		m.metallic = 0.7
		m.roughness = 0.25
		m.emission_enabled = true
		m.emission = c.darkened(0.6)
	else:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _process(delta: float) -> void:
	t += delta
	var lift := smoothstep(2.0, 3.0, t)
	var captain := people[0]
	captain.cup_t = 0.3
	captain.cup_up = lift
	captain.position.y = 0.6 + maxf(0.0, sin(t * 5.0)) * 0.1 * smoothstep(3.4, 4.0, t)
	for p in people:
		p.animate(delta)
	cup.position = captain.grip() + Vector3(0, -0.02, 0.03)
	# الكاميرا: من الاستاد كله لحد الكاس
	var a := sin(t * 0.34) * 0.3
	var near := smoothstep(0.0, 7.0, t)
	var dist := lerpf(15.0, 7.6, near)
	cam.position = Vector3(sin(a) * dist, lerpf(5.0, 2.45, near), cos(a) * dist)
	cam.look_at(Vector3(0, lerpf(1.8, 2.28, near), 0))
	if t > 13.0:
		_end()

func _end() -> void:
	if not ended:
		ended = true
		done.emit()
